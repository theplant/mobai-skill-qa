# 01 — mobai DSL / Predicate / REST Cheatsheet

> verified_against_docs: 2026-05-12
> Source of truth:
> - https://mobai.run/docs/ — full DSL + REST reference
> - https://github.com/MobAI-App/mobai-mcp — README, MCP tool list
>
> Offline snapshot. Authoritative source is the upstream docs.

---

## Top 10 DSL syntax mistakes

新手 first-day 撞墙清单。先记这 10 条，能省 50% 调试时间。

| # | ❌ 错误 | ✅ 正确 |
|---|---|---|
| 1 | `{"action":"delay","ms":1000}` | `{"action":"delay","duration_ms":1000}` |
| 2 | `{"action":"swipe","start_x":0,"end_x":300}` | `{"action":"swipe","from_coords":{"x":0,"y":300},"to_coords":{"x":300,"y":300}}` 或 `{"direction":"left"}` |
| 3 | `{"action":"terminate_app"}` / `close_app` / `kill_app` | DSL 无此 action；用 `Bash: xcrun simctl terminate <udid> <bundle_id>` |
| 4 | `{"predicate":{"type":"static_text"}}` | `{"predicate":{"type":"button"}}` 或省 type（mobai static_text 不一定接受）|
| 5 | `{"action":"key_press"}` | `{"action":"press_key"}` |
| 6 | `{"action":"wait"}` | `{"action":"delay","duration_ms":N}`（fixed）或 `{"action":"wait_for","predicate":...,"timeout_ms":N}`（conditional）|
| 7 | `{"action":"clear"}` / `clear_text` | `{"action":"type","text":"...","clear_first":true}` |
| 8 | `{"action":"navigate","screen":"home"}` | DSL 无此 action；用 `{"action":"press_key","key":"home"}`（或 `key:"back"`）|
| 9 | `{"action":"type_text","text":"..."}` | `{"action":"type","text":"..."}` |
| 10 | `{"action":"press_key","key":"5"}`（数字字母）| `press_key` 仅支持 home/back/enter/tab/delete/volume_*；数字字母用 `type` |

---

## MCP Tools 全集

mobai-mcp 设计哲学是 **DSL-first**：所有交互通过单个 `execute_dsl` tool 批处理；其他 tool 是 companion（设备发现、截图、app 管理、test 文件运行）。

### Device management
| Tool | Description |
|---|---|
| `list_devices` | 列出所有连接的 Android/iOS 设备 |
| `get_device` | 获取特定设备详情 |
| `start_bridge` | 启动设备 automation bridge（交互前必需）|
| `stop_bridge` | 停止 bridge |

### Screenshots
| Tool | Description |
|---|---|
| `get_screenshot` | 快速低质量截图（LLM 视觉分析用，可能 downscale，response 含 scale factor）|
| `save_screenshot` | 全质量 PNG 落盘（报告/调试/分享）|

### Apps
| Tool | Description |
|---|---|
| `list_apps` | 列设备已装 app |
| `install_app` | 安装本地 .apk / .ipa |
| `uninstall_app` | 按 bundle id / package name 卸载 |
| `debug_app` | debug 模式启动 app + 写 stdout/stderr 到 log |

### Automation
| Tool | Description |
|---|---|
| `execute_dsl` | **Primary tool.** 批量执行 DSL steps（详见下方 DSL 章节）|

### Test management
.mob 测试脚本是磁盘文件，AI 直接用 filesystem tool 读写编辑；MobAI desktop 监听文件变化实时刷新 UI。

| Tool | Description |
|---|---|
| `test_get_active` | 获取活动测试项目目录 + .mob cases |
| `test_list_projects` | 列所有已知测试项目 + 各自 cases |
| `test_run` | 在设备上跑 .mob test（参数：`project_dir` + `case_path` + `device_id`）|

### MCP Resources（权威参考源）
| URI | 用途 |
|---|---|
| `mobai://reference/device-automation` | DSL schema、所有 actions、predicates、failure strategies |
| `mobai://reference/testing` | Testing 工作流、规则、错误处理、.mob 语法 |

---

## DSL Actions Reference

### DSL Script Format

```json
{
  "version": "0.2",
  "steps": [
    { "action": "open_app", "bundle_id": "com.example.app" },
    { "action": "tap", "predicate": { "text_contains": "Wi-Fi" } },
    { "action": "wait_for", "predicate": { "type": "switch" }, "timeout_ms": 3000 }
  ],
  "on_fail": { "strategy": "abort" }
}
```

通过 `mcp__mobai__execute_dsl` 调用，或直接 `POST http://127.0.0.1:8686/api/v1/devices/<device_id>/dsl/execute`。

### `tap`
```json
// By predicate
{ "action": "tap", "predicate": { "text_contains": "Settings" } }

// By coordinates
{ "action": "tap", "coords": { "x": 100, "y": 200 } }
```

### `type`
```json
// Basic
{ "action": "type", "text": "Hello World" }

// With clear_first + predicate（注意是 clear_first 不是 clear）
{ "action": "type", "text": "Hello", "predicate": { "type": "input" }, "clear_first": true }
```

### `delay`
固定时延（等价于其他 DSL 的 wait/sleep）。
```json
{ "action": "delay", "duration_ms": 2000 }
```

### `wait_for`
```json
// Wait for element
{ "action": "wait_for", "predicate": { "text": "Welcome" }, "timeout_ms": 5000 }

// Wait for UI stability (animations to finish)
{ "action": "wait_for", "stable": true, "timeout_ms": 5000 }
```

### `swipe`
```json
// By direction（distance: small / medium / large）
{ "action": "swipe", "direction": "up", "distance": "medium" }

// By coordinates
{ "action": "swipe", "from_coords": { "x": 200, "y": 400 }, "to_coords": { "x": 200, "y": 100 } }
```

### `press_key`
```json
{ "action": "press_key", "key": "enter" }
```

**Android 支持**: enter, tab, delete, escape, volume_up, volume_down, home, back, recent_apps, mute, power  
**iOS 支持**: enter, tab, delete, home, volume_up, volume_down

⚠️ **iOS 不支持 backspace / escape / recent_apps / power / mute**。  
⚠️ **press_key 不能输入数字键 0-9 或字母**！数字字符必须用 `type` action。

### `observe`
```json
// 标准用法
{ "action": "observe", "context": "native", "include": ["ui_tree", "screenshot"] }

// OCR for system dialogs (iOS only)
{ "action": "observe", "include": ["ocr"] }

// Filter UI tree by text regex and/or bounds region（server-side 过滤）
{ "action": "observe", "include": ["ui_tree"], "filter": {
    "text_regex": "Settings|Wi-Fi",
    "bounds": { "x": 0, "y": 0, "width": 200, "height": 400 }
  } }
```

### `record_start` / `record_stop`
```json
{ "action": "record_start" }
// ... interaction steps ...
{ "action": "record_stop" }
```

record_start～record_stop 之间持续抓帧；stop 后落盘 + CV 分析，response 含 `transition_hints` 数组（flag 视觉异常类型：jump / flash / stutter / structural_change / incoherent_motion）。

### Assertions（4 个）

```json
// 1. Assert element exists
{ "action": "assert_exists", "predicate": { "text": "Success" }, "timeout_ms": 3000 }

// 2. Assert element doesn't exist
{ "action": "assert_not_exists", "predicate": { "text": "Error" } }

// 3. Assert element count
{ "action": "assert_count", "predicate": { "type": "cell" }, "count": 5 }

// 4. Assert screen changed after action
{ "action": "assert_screen_changed", "threshold_percent": 15 }
```

### Other actions

| Action | 用途 | 典型用法 |
|---|---|---|
| `open_app` | 启动 app | `{ "action": "open_app", "bundle_id": "com.example.app" }` |
| `scroll` | 滚动到目标元素 | `{ "action": "scroll", "predicate": { "text": "Item" }, "max_scrolls": 30 }` |
| `if_exists` | 条件分支 | `{ "action": "if_exists", "predicate": {...}, "then": [...], "else": [] }` |
| `toggle` | 开关控件（注意是 `state:"on"/"off"` 不是 bool）| `{ "action": "toggle", "predicate": { "type": "switch" }, "state": "on" }` |
| `select_web_context` | 切换到 web context | `{ "action": "select_web_context", "url_contains": "google" }` |

### Non-existent actions（⚠️ 常见误用）

| ❌ 不存在 | ✅ 替代 |
|---|---|
| `navigate` | `press_key { key: "home" / "back" }` |
| `kill_app` / `terminate_app` / `close_app` | REST `/kill-app` 或 `xcrun simctl terminate` |
| `key_press` | `press_key` |
| `wait` | `delay`（固定）/ `wait_for`（条件）|
| `type_text` | `type` |
| `clear` / `clear_text` | `type` 的 `clear_first: true` 选项 |
| `set_value` / `paste` / `send_keys` | `type` with `clear_first` |

---

## Predicates Reference

Predicates 用于匹配 UI 元素。可组合多个字段精确定位。

| Field | 类型 | 说明 |
|---|---|---|
| `text` | string | **精确**匹配 element text 属性（placeholder，非用户输入 content）|
| `text_contains` | string | 子串（不分大小写）|
| `text_starts_with` | string | 前缀 |
| `text_regex` | string | 正则表达式 |
| `type` | enum | `button` / `input` / `switch` / `text` / `image` / `cell` / `scrollview` — **简化小写名**，非 XCUIElementType 全名 |
| `label` | string | a11y label 精确 |
| `label_contains` | string | a11y label 部分 |
| `enabled` | bool | 启用状态 |
| `visible` | bool | 可见状态 |
| `selected` | bool | 选中状态 |
| `near` | object | 空间关系：`{ predicate: {...}, direction: "above/below/left/right" }` |
| `bounds_hint` | enum | **5 枚举**：`top_half` / `bottom_half` / `left_half` / `right_half` / `center` — **不是任意字符串** |
| `parent_of` | predicate | 子谓词反查父 |
| `index` | int | **第 N 个匹配（0-based）** — 不是 UI tree node index |
| `coords` | object | 直接坐标定位（predicate 失效时兜底）|

### ⚠️ TextField content 验证陷阱

`text` / `text_contains` 查的是 element 的 **`text` 属性**（placeholder），**不查 `content` 属性**（用户输入值）。

```json
// ❌ 错：查 placeholder 不查 content
{ "action": "assert_exists", "predicate": { "text_contains": "qa+test@example.com" } }

// ✅ 对：unfiltered observe 后在响应字符串里 grep [content="<expected>"]
{ "action": "observe", "include": ["ui_tree"] }
// agent post-process: 在 ui_tree response 中搜 [content="<expected>"]
```

SecureTextField content 是 `••••••••` 模糊化，只能验证非空。

### Disambiguation 示例

```json
// 多个相同 type：用 index
{ "action": "type", "predicate": { "type": "input", "index": 0 }, "text": "value1" }
{ "action": "type", "predicate": { "type": "input", "index": 1 }, "text": "value2" }

// 指定屏幕区域
{ "predicate": { "text": "Next", "bounds_hint": "bottom_half" } }

// 通过相对位置
{ "predicate": { "type": "input", "near": { "predicate": { "text": "Password" }, "direction": "below" } } }

// 通过父子关系
{ "predicate": { "type": "cell", "parent_of": { "text_contains": "Apple Pay" } } }
```

### `observe` filter（token 节省）

长任务中 full ui_tree 每次 2-5KB，挂 `filter.text_regex` 做 server-side 过滤，实测压缩 60-80%：

```json
{ "action": "observe", "include": ["ui_tree"],
  "filter": { "text_regex": "value=|item|合計|TEST\\d+" } }
```

**使用边界**：首次进入新页面 → full observe；已知目标 → 挂 filter；filter 漏匹配 → 再做 unfiltered observe 获取 ground truth。

### DSL Failure Strategies（5 个）

每个 step 可挂 `on_fail`，整个 script 也可挂顶层 `on_fail`：

```json
{ "action": "tap", "predicate": { "text": "Continue" },
  "on_fail": {
    "strategy": "retry",
    "max_retries": 3,
    "retry_delay_ms": 1000,
    "fallback_strategy": { "strategy": "skip" }
  } }
```

| Strategy | 行为 |
|---|---|
| `abort` | 立即停止（默认）|
| `skip` | 跳过此步继续 |
| `retry` | 按 `max_retries` + `retry_delay_ms` 重试 |
| `replan` | 返回让 LLM 重规划 |
| `require_user` | 请求用户介入 |

注意：retry 的备用策略字段是 `fallback_strategy`，不是 `fallback`。

---

## REST API Endpoints

Base: `http://127.0.0.1:8686`

| Endpoint | Method | 用途 |
|---|---|---|
| `/api/v1/devices` | GET | 列出所有设备 |
| `/api/v1/devices/<device_id>/ui-tree` | GET | 获取 UI tree（支持 `?textRegex=&boundsX=&boundsY=&boundsW=&boundsH=` 过滤）|
| `/api/v1/devices/<device_id>/tap` | POST | 按 index 直接 tap（body: `{ "index": N }`，免 predicate）|
| `/api/v1/devices/<device_id>/dsl/execute` | POST | 执行 DSL script（JSON body）|

REST 用途：server-side UI tree 过滤（比 observe filter 更底层）；`/tap {index}` 用于 AMBIGUOUS_MATCH 兜底。

```bash
# 获取 UI tree（server-side 过滤）
curl "http://127.0.0.1:8686/api/v1/devices/<device_id>/ui-tree?textRegex=Settings"

# 按 index tap（AMBIGUOUS_MATCH 兜底）
curl -X POST "http://127.0.0.1:8686/api/v1/devices/<device_id>/tap" \
  -H "Content-Type: application/json" -d '{"index": 3}'
```

---

## Free vs Paid Tier

Free tier 限制 **1 connected device** at a time。触发 `HTTP 402: Device limit reached` 时，需在 desktop app 手动切换设备，或升级 Plus（$4.99/mo）/ Pro（$9.99/mo）plan。Plus/Pro 不受 1-device 限制，也无每日 points 上限。

---

## Troubleshooting

| 错误 | 原因与解 |
|---|---|
| `Connection refused` | MobAI 桌面 app 未运行 → 启动 desktop app（API on 127.0.0.1:8686）|
| `Bridge not running` | 先 `start_bridge`；iOS bridge 启动可能需 1 分钟 |
| 截图 path 不可见 | `get_screenshot` 落盘到 `/tmp/mobai/screenshots/`（用 Read 工具看）|
| `INVALID_ACTION: unknown action: X` | 检查名是否在 Actions 列表内（命名错最常见，参考 Non-existent actions 表）|
| `AMBIGUOUS_MATCH` | 用 `index` / `bounds_hint` / `near` / `parent_of` 缩窄；或用 REST `/ui-tree?textRegex=` 过滤；或用 REST `/tap {index}` |
| `NO_MATCH` | UI tree 实际文本与屏幕渲染常不同 → 用 `observe` 看 ui_tree 真实文本 |
| `HTTP 402` | Free tier 1-device 限制。在 desktop app 手动切换，或升级 plan |
