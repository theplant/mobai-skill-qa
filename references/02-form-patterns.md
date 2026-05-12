# 02 — Form Patterns

> mobai 表单输入实战模板。先尝试 `references/01-dsl-cheatsheet.md` 中官方 predicate
> (`index` / `bounds_hint` / `near` / `parent_of` / REST `/ui-tree`)，失败后用本文 fallback。

3 个高频 verify-mode 表单模式：

1. 多个相同 type 字段 disambiguate（最常见：登录 / 注册的多 SecureTextField）
2. OTP 多框输入
3. Error-state 验证（用 `[content=]` 反查 TextField 实际值）

---

## Pattern 1 — Multi-TextField disambiguate

### 场景

表单含 2 个 SecureTextField（密码 + 确认密码）。Predicate `type: "input"` 必然
`AMBIGUOUS_MATCH` —— 两个字段都匹配。

> 失败 echo 识别：`error.code = "AMBIGUOUS_MATCH"` 且 `candidates: [...]` 数组 ≥ 2 项。

按 L1 → L5 ladder 顺序降级（SKILL.md R3）。

### L1 → L3：首选 `index` predicate（0-based 匹配次序）

```json
{ "action": "type",
  "predicate": { "type": "input", "index": 0 },
  "text": "Test1234abc",
  "clear_first": true }

{ "action": "type",
  "predicate": { "type": "input", "index": 1 },
  "text": "Test1234abc",
  "clear_first": true }
```

⚠️ `index` 是 **第 N 个匹配（0-based）**，**不是** UI tree 中 `[81]` 这种 node 编号。

### L3 次选：`near` 锚定相对位置

```json
{ "action": "type",
  "predicate": {
    "type": "input",
    "near": { "predicate": { "text": "Password (confirm)" }, "direction": "below" }
  },
  "text": "Test1234abc" }
```

### L3 三选：`bounds_hint` 屏幕区域

```json
{ "predicate": { "type": "input", "bounds_hint": "bottom_half" } }
```

枚举值：`top_half` / `bottom_half` / `left_half` / `right_half` / `center`。

### L4：REST `/ui-tree` server-side 过滤

```bash
# 看 y=400-800 区域的所有 input
curl "http://127.0.0.1:8686/api/v1/devices/{id}/ui-tree?boundsY=400&boundsH=400" | jq '.'

# 拿到目标 element index 后直接 tap
curl -X POST http://127.0.0.1:8686/api/v1/devices/{id}/tap \
  -H "Content-Type: application/json" \
  -d '{"index": 5}'
```

### L5：切换"显示密码"复选框使一个 SecureField → TextField

点其中一个的「显示密码」(checkbox) → 该 SecureTextField 变 TextField → 剩下唯一
SecureTextField 可被 `type:"input"` 唯一匹配。**仅在前面四档都失败时考虑**。

---

## Pattern 2 — OTP 多框输入

### 场景

6 位 OTP，6 个独立 TextField。输入第 1 个后系统自动跳焦下一个。

### ⚠️ 首选不能用 `press_key`

```json
// ❌ 错：press_key 不接受 0-9 数字键
{ "action": "press_key", "key": "0" }   // ← 报错 / 无效
```

`press_key` 仅支持控制键（enter / tab / delete / home / volume_*）。**数字必须用 `type`**。

### 首选：一次性 `type` 整串到第一个框

```json
{ "action": "type",
  "predicate": { "type": "input", "index": 0 },
  "text": "086109",
  "clear_first": true }
```

iOS OTP 控件通常支持 paste 整串自动分发到 6 个框。

### 次选：`type` 逐位（每位间用 `delay`）

```json
{ "action": "type", "predicate": { "type": "input", "index": 0 }, "text": "0" }
{ "action": "delay", "duration_ms": 200 }
{ "action": "type", "predicate": { "type": "input", "index": 1 }, "text": "8" }
{ "action": "delay", "duration_ms": 200 }
// ...
```

⚠️ 每位间至少 `200 ms` delay，避免字符丢失。

### Fallback：`type` 报 `keyboard is not open` 错时

iOS 模拟器开了硬键盘模式（macOS Simulator → I/O → Connect Hardware Keyboard）会
让软键盘不弹，从而 `type` 找不到键盘 → 取消勾选硬键盘后再 type。

---

## Pattern 3 — Error-state verification

### 场景

用户已 `type` 完表单内容，想 assert 该字段值正确：

```json
// ❌ 反模式：text_contains 查 placeholder 而非用户输入
{ "action": "assert_exists",
  "predicate": { "text_contains": "qa+test@example.com" } }
// → 返回 NO_MATCH，但同时 observe 显示该字段已有 [content="qa+test@example.com"]
```

### 根因

`predicate` 的 `text` / `text_contains` / `text_starts_with` / `text_regex` 字段查的是
element 的 **`text` 属性**（即 placeholder，如 `"Enter email"`），**不查 `content` 属性**
（用户输入值）。

### 正确做法：observe + 在 ui_tree response 中 grep `[content="..."]`

```json
// 1. unfiltered observe 该区域
{ "action": "observe", "include": ["ui_tree"],
  "filter": { "text_regex": "Enter email|Email|@" } }
```

返回示例：

```
[27] TextField "Enter email" [content="qa+test@example.com", editable]
```

→ agent post-process: 在 response 字符串里 grep `[content="<expected>"]` 完成 verify。

### SecureTextField 特别注意

SecureTextField 的 `content` 是 `•••••••••` 模糊化字符，无法验证字面值，只能验证：

- **长度匹配**：`content="•+"` 数量 = expected 字符串长度
- **非空**：grep `[content="•+`

### Combine with `assert_not_exists` 防回归

流程末尾必挂 ≥ 1 条防意外：

```json
{ "action": "assert_not_exists", "predicate": { "text": "Error" } }
{ "action": "assert_not_exists", "predicate": { "text": "エラー" } }
{ "action": "assert_not_exists", "predicate": { "text_contains": "問題が発生" } }
```

---

## 综合：典型登录 verify 模板

```json
{ "version": "0.2",
  "steps": [
    { "action": "open_app", "bundle_id": "com.example.app" },
    { "action": "wait_for", "predicate": { "text": "Sign In" }, "timeout_ms": 5000 },
    { "action": "type",
      "predicate": { "text": "Enter email" },
      "text": "qa+test@example.com",
      "clear_first": true },
    { "action": "type",
      "predicate": { "type": "input", "index": 0 },
      "text": "Test1234abc",
      "clear_first": true },
    { "action": "tap", "predicate": { "text": "Sign In", "type": "button" } },
    { "action": "wait_for",
      "predicate": { "text": "My Account" },
      "timeout_ms": 5000 },
    { "action": "assert_exists", "predicate": { "text": "My Account" } },
    { "action": "assert_not_exists", "predicate": { "text": "Error" } }
  ],
  "on_fail": { "strategy": "abort" } }
```

---

## 反模式速查

| ❌ 反模式 | ✅ 正确 |
|---|---|
| 先 `tap` 字段再 `type` | 直接 `type` 带 predicate（iOS Edit menu 不弹） |
| `assert_exists` 用 `text_contains: "<user value>"` 验输入 | observe + grep `[content="..."]` |
| 同 type 多字段不加 disambiguator | 加 `index` / `near` / `bounds_hint` 至少一个 |
| OTP 用 `press_key { key: "0" }` | `type` 整串或逐位 |
| 流程末不挂 `assert_not_exists` | 流程末 ≥ 1 条防 Error / エラー 出现 |
