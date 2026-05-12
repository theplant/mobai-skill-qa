---
name: mobai-skill-qa
description: |
  QA 团队 mobai MCP iOS/Android 自动化 verify 协议 — 单模式 (跑完整流程 / smoke / regression)，
  4 Hard Rules + 反幻觉 3 条 + selector fallback L1→L5。
  Use when QA tests a flow on iOS Simulator / Android emulator with mobai MCP. 关键词：
  跑流程 / smoke / regression / e2e / 验证 / 走通 / .mob script。
  Do NOT use for: bug hunt 主动找 / 单元测试 (use 项目测试框架) / 静态 UI 截图。
  Prerequisites: MobAI desktop app 运行于 127.0.0.1:8686, 至少 1 个 simulator/device 的 bridgeRunning=true。
  完整 DSL 名清单见 references/01-dsl-cheatsheet.md。
allowed-tools:
  - mcp__mobai__list_devices
  - mcp__mobai__execute_dsl
  - mcp__mobai__get_screenshot
  - mcp__mobai__save_screenshot
  - mcp__mobai__list_apps
verified_against_docs: 2026-05-12
sources:
  - https://github.com/MobAI-App/mobai-mcp
  - https://mobai.run/docs/
---

# mobai-skill-qa (verify-only)

## Step 0: 不读 docs 不开始

mobai 是 **DSL-first** 设计。约 50% 的"踩坑"实际是命名错（`key_press` 应是 `press_key`、
`wait` 应是 `delay`/`wait_for`、`clear` 应是 `type` 的 `clear_first` 选项、`navigate`
action 不存在等）。

写任何 DSL 前的 ground truth 优先级：

1. **首选（离线，零延迟）**: `references/01-dsl-cheatsheet.md`
2. **次选**: WebFetch `https://mobai.run/docs/`
3. **三选**: `gh api repos/MobAI-App/mobai-mcp/readme --jq '.content' | base64 -d`

⚠️ 不要用 `ReadMcpResourceTool` 读 `mobai://reference/*` — mobai MCP server 未实装
resources，每次返回 `-32601`。

## Step 1: Verify Protocol

1. `mcp__mobai__list_devices` → 确认目标设备 `bridgeRunning=true`
2. 写 inline binary criteria（≤5 条，散文段，**不写文件**）— 例：
   > C1 登录后能看到"我的账户"按钮  / C2 错误消息区域不出现"Error"  / ...
3. observe（**必须** 带 `filter.text_regex` 压缩 token） → tap → 关键 tap 后挂 1 个
   `assert_exists`（NOT 每步都挂）
4. 流程末挂 ≥1 条 `assert_not_exists`，防意外（如 `"エラー"` / `"Error"` / `"NaN"`）
5. （条件）用户 prompt 含"动画 / 性能 / lag / jank / 卡顿" → 才上 `record_start/stop`
6. 写 1 页报告：表格 + 一句话总结 + first-try success rate。模板见
   `references/03-report-template.md`

**禁用**（属 hunt mode）：phase decomposition、L3 视觉缺陷扫描、`metrics_start/stop`、
criteria-first spec 文件。

## Step 2: 4 Hard Rules

这 4 条是协议的"防摔"，4 条都必须遵守。

R1. **ONE OBSERVE per screen state.**
    进入新页面 observe 1 次。屏幕没变不再 observe；后续动作用 `assert_*` 替代 observe 验证。
    **Why**: observe 是最大 token 消耗。同页多次 observe → 60% session token 是冗余。

R2. **TIME-BOX 5 min per stuck step.**
    单步骤被卡 5 分钟无进展 → 切换路径或承认阻塞，不再 swipe-spelunk 盲调。
    **Why**: 卡步通常意味假设错（选择器命名 / 控件类型 / 容器可滚动性），盲调无价值。

R3. **SELECTOR fallback L1→L5.**
    遇 `AMBIGUOUS_MATCH` / `NO_MATCH` warning 必按级降级，**不要**反复试 5 个等效选择器：

| Level | Selector shape | 何时用 |
|---|---|---|
| L1 | `{text, type}` 精确 | 默认起点 |
| L2 | `{text}` 放宽 type | type 名不确定时 |
| L3 | `{text} + bounds_hint / parent_of / index` | 重复文本 |
| L4 | `{text_contains}` 或 `{role, parent_of}` | 文本局部匹配 |
| L5 | `coords` (`{x,y}`) | 最后一档，谨慎用 |

每降级 1 级，在 conversation 中留 1 行 `L<n>→L<n+1>: <reason>` trace。
**Why (R3)**: 不按 ladder 降级，QA 会在 AMBIGUOUS 反复试错，浪费 token + 时间。

R4. **DON'T mark task completed until completed + 产 2 类 artifact.**
    "中途因配额耗尽 / 阻塞" ≠ "completed"。session 末尾必产出：

    (a) `~/.claude/mobai-reports/<date>-<task>.md` — 用 `references/03-report-template.md`
    (b) `~/.claude/mobai-reports/screenshots/<date>/<NN>_<purpose>.png` — 关键 step 后截图

    **Why**: 无 artifact 的 session 下次复现要从头摸。

## Step 3: 反幻觉 3 条

verify mode 常见的"看起来 PASS 实际未验"幻觉 — 入场即默念：

1. **看截图 → 看起来对 → PASS**
   主观判定无 binary criteria，不接受。每步必须对照 §Step 1 第 2 步写的 criteria 逐条核对。

2. **流程跑通 = 没问题**
   流程到末页 ≠ 中间字段都正确。注册流程结束看到主页，但姓名字段可能 truncate 或缺失。
   每个关键 form / 列表必须 `observe` 含 `[content=]` 反查实际值。

3. **用户说 X 在 / 你看不到 X — 不要 push back**
   立即物理交互（`swipe` / `scroll` / `dismiss_keyboard` / tap "View More"）→ 重新
   `observe` → 仍找不到才报缺失。绝不让用户挑替代或自证。

## References 索引（3 个）

| File | 何时读 |
|---|---|
| `references/01-dsl-cheatsheet.md` | 写任何 DSL 前查 action / predicate / assertion / REST 名 |
| `references/02-form-patterns.md` | 表单含密码确认 / 多 TextField / OTP / 错误状态 verification |
| `references/03-report-template.md` | session 末尾写报告 |

**默认不读这些文件**。仅在上面具体场景出现时才 Read。

## 触发关键词

mobai · MobAI · Mobai · .mob · .mob script · iOS simulator E2E · UI automation ·
device automation · mobai-mcp · mcp__mobai__list_devices · mcp__mobai__execute_dsl ·
mcp__mobai__get_screenshot · mcp__mobai__save_screenshot · mcp__mobai__list_apps ·
smoke · regression · 跑流程 · 验证流程 · 走通
