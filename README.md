# mobai-skill-qa

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A [Claude Code Skill](https://docs.claude.com/en/docs/claude-code/skills) for QA
teams to run end-to-end mobile verification flows on iOS Simulator / Android
emulator via the [mobai MCP](https://github.com/MobAI-App/mobai-mcp) — and
produce a one-page PASS/FAIL report per run.

## What is this

**Claude Code Skills** are bundles of instructions + references that Claude Code
loads on demand when their trigger conditions match (keywords, tool invocations,
etc.). This skill teaches Claude Code how to drive mobai MCP for **verify-mode**
QA testing only:

- Single linear flow per session (smoke / regression / "走通流程")
- 4 Hard Rules: ONE OBSERVE per state · TIME-BOX 5 min per stuck step ·
  Selector ladder L1→L5 · Don't mark completed without 2 artifacts
- 3 anti-hallucination rules to prevent "looks-ok" false PASS
- 3 reference files: DSL cheatsheet, form patterns, report template

It is intentionally **scoped narrower than `mobai-automation`** (the upstream
hunt-mode skill). Hunt mode is for actively finding bugs with phase
decomposition + multi-layer assertion + L3 visual scan. **This skill is
verify-only** — if you need to hunt for unknown defects, use the heavier skill
or build your own.

## Why distribute this

Originally built for internal QA team distribution. Shared publicly as a
reference implementation:

- Pattern: how to distill a heavy LLM agent protocol into a focused single-mode
  skill without losing the anti-hallucination guarantees
- Pattern: bash-based `scripts/verify.sh` for build-time TDD harness + post-install
  sanity check (same script, both roles)
- Reference content: DSL cheatsheet for mobai is curated to drop hunt-mode-only
  features (`metrics_*`, `record_*` transition hints) so QA agents stay focused

If you fork: feel free to swap the language references to your team's locale,
or replace the sample form patterns with your own app's flows. The
`scripts/verify.sh` invariants will keep your fork honest.

---

## TL;DR

**mobai 同时支持真机和模拟器**（iOS + Android）。**计费按账户 plan** —— Free tier
仅 1 设备 + 100 pts/day，付费 plan 解锁多设备并发。正式使用前请先和团队 admin
确认你的 mobai 账户类型。

---

## Quick Start (5 分钟)

### 1. 先决条件

| 项 | 安装 | 检查 |
|---|---|---|
| macOS | 系统自带 | `uname -s` → `Darwin` |
| Xcode + iOS Simulator runtime | App Store + Settings → Components | `xcrun simctl list runtimes \| grep iOS` |
| Node.js 18+ | `brew install node` | `node -v` |
| Claude Code | https://claude.com/claude-code | `claude --version` |
| Anthropic API key 或 Claude Pro | console.anthropic.com 或订阅 Pro | claude 启动能正常对话 |

### 2. 下载 MobAI desktop

👉 https://mobai.run/download

安装后必须启动一次（注册 license + bridge auto-start）。**先和 team admin
确认账户 plan** —— 决定能并发几台设备 + 日操作量上限。

### 3. 安装 skill

```bash
git clone https://github.com/theplant/mobai-skill-qa.git
cd mobai-skill-qa
bash install/install.sh
```

脚本自动：
1. 检查依赖
2. 提示启动 MobAI desktop（若未启动）
3. 注册 `mobai-mcp` 到 claude-code
4. 复制 skill 到 `~/.claude/skills/mobai-skill-qa/`
5. 跑 `scripts/verify.sh` 自检

### 4. 连接设备

#### iOS Simulator（最快）

```bash
xcrun simctl list devices available | grep iPhone
xcrun simctl boot "iPhone 17 Pro"
open -a Simulator
```

#### iOS 真机

- [ ] iPhone 用 USB 线连电脑
- [ ] iPhone 弹"信任此电脑" → **点信任**
- [ ] **如果 desktop app 检测不到设备**：检查 iOS 系统版本，iOS 16+ 通常需要在
  iPhone → 设置 → 隐私与安全性 → 开发者模式 → 打开 → 重启。具体是否需要以
  mobai desktop app 提示为准
- [ ] desktop app 设备列表里能看到 iPhone + `bridgeRunning=true` 即可
- [ ] 若要装**非 App Store 的 dev IPA**（内部 dev/staging build）：需要 dev
  team 提供 ad-hoc / development 签名的 IPA，**直接拖到 desktop app 安装**。
  无需自己用 Apple ID 重签
- [ ] 只测**已安装的正式版 App Store 应用**：不需要任何签名相关操作

#### Android 真机

- [ ] 手机开发者选项打开 → 启用 **USB Debugging**
- [ ] USB 连电脑 → 手机弹"允许 USB 调试" → 允许
- [ ] desktop app 设备列表能看到 → 完成
- [ ] 注意：GPS 模拟需要 **Android 12+**

#### Android Emulator

Android Studio AVD 启动即可，mobai 自动识别。

### 5. 跑首测

在 Claude Code 终端输入：

```
用 mobai 看一下我的设备
```

预期 Claude 行为：

1. 自动加载 mobai-skill-qa skill
2. 调 `mcp__mobai__list_devices`
3. 返回设备列表（含 `bridgeRunning` 状态）

---

## 真机 vs 模拟器能力对照

| 能力 | 真机 | 模拟器 | 备注 |
|---|---|---|---|
| Tap / swipe / type / 长按 | ✅ | ✅ | |
| UI tree + accessibility | ✅ | ✅ | |
| 截图 + OCR (iOS) | ✅ | ✅ | |
| 录屏（`record_start/stop`）+ CV 动画检测 | ✅（推荐）| ✅ | 真机 fps 接近用户实际体验 |
| **Camera / Face ID / Touch ID** | ✅ **仅真机** | ❌ | 模拟器没有摄像头/生物识别 |
| Web 自动化（WebInspector）| ✅ | ❌（iOS）| iOS 模拟器不支持 |
| GPS / Location 模拟 | ✅（Android 12+）| ✅（无限制） | |
| App 安装（IPA / APK）| ✅（IPA 需 re-sign）| ✅ | |
| 性能指标（fps / CPU）| ✅ | ✅ | 真机更准 |
| 真实网络条件（弱网 / 蜂窝）| ✅ | ❌ | 模拟器只能模拟 Link Conditioner |

**结论**：camera / biometrics / web / 弱网相关 case → **必须真机**。

---

## 账户 Plan 与配额

| Plan | 设备数 | 日操作上限 | 适用场景 |
|---|---|---|---|
| Free | 1 device（simulator + 真机共占）| 100 pts/day | 个人试用 / 偶尔 smoke test |
| Plus / Pro | 多设备 | 提升 | 单人全量回归 / 团队共用 |
| Enterprise | 自定义 | 自定义 | 多 QA 并发 / CI 集成 |

具体定价以 https://mobai.run/ 为准。

### 操作经验（不分 Plan）

- **切换设备前必须先在 desktop app 移除旧设备**，否则新设备连不上
- 每次进入新页面只 `observe` 一次（屏幕没变就不重复 observe）—— 既省 pts 也加快回包
- 用 `assert_*` 替代多次 `observe` 做后续验证
- DSL 写好再跑（不要 trial-and-error）
- 具体 pts 消耗以 desktop app 内的仪表盘为准

### 触发 `HTTP 402: Device limit reached`

- 检查 desktop app 是否还连着旧设备 → 移除
- 检查账户 plan 是否够用 → 找 admin 升级

---

## 测试场景模板（复制即用）

### 场景 1：启动 smoke

```
用 mobai 启动 com.example.app 并验证主页加载，看到底部 tab bar 和 "首页" 标题
```

### 场景 2：登录流程 E2E

```
用 mobai 测 com.example.app 登录流程：
邮箱 qa+test@example.com / 密码 Test1234abc
验证登录成功后能看到 "我的账户" 按钮
```

### 场景 3：注册（含 2 个密码字段）

```
用 mobai 测注册流程，2 个密码字段都填 Test1234abc，
每步要 assert，并核对邮箱字段 [content=...]
```

→ skill 自动用 `index: 0/1` predicate disambiguate（详见
  `references/02-form-patterns.md`）

---

## 常见踩坑（按出现频率排序）

### 1. DSL action 命名错（占 ~50% 的"踩坑"）

| 错的名字 | 正确名字 |
|---|---|
| `key_press` | `press_key` |
| `wait` | `delay`（固定时延）或 `wait_for`（等条件）|
| `clear` | `type` 加 `clear_first: true` |
| `navigate` | 不存在 |

**根本对策**：写 DSL 前 30 秒查官方 spec → https://mobai.run/docs/

### 2. 截图抓不到动画中间帧

- `get_screenshot` 是瞬时帧 → ~300ms 的过渡帧抓不到
- **正确做法**：`record_start` → 操作 → `record_stop` → 用返回的 `transition_hints` 分析

### 3. ui_tree 不显示 ≠ 元素不存在

- iOS UITableView 有 lazy-render，scroll=0% 时底部 cell 不在 tree 里
- **正确做法**：看到 `Vertical scroll bar, N pages` 且 N>1 时，**先 swipe 到底再 observe**

### 4. TextField 输入验证用 `text_contains` 失败

- predicate 的 `text` 字段查 placeholder（如"未入力"），不查 `content`（用户输入值）
- **正确做法**：unfiltered `observe` 后在响应字符串里 grep `[content="<expected>"]`

### 5. 切换设备 / 切换 app context 后 tab 偶发不稳

- 实测 1000ms delay 偶发失败
- **正确做法**：tab 切换用 `delay 1500ms` 兜底

### 6. activeProjectDir 不能指向超大仓库根

- mobai v2.0.1 设置里的 "active project dir" 如果指向**超大代码库根**
  （几万文件以上），后台会监控整棵目录树导致系统资源耗尽 → 表现是
  "UI 命令发出去 desktop app 没反应"
- **正确做法**：desktop app settings 里要么不指 active project dir，要么指向
  **只放 .mob 测试脚本的小目录**（如专门建一个 `~/mobai-tests/` 文件夹）

---

## Time-box 协议（卡住时怎么办）

| 卡住时长 | 应对 |
|---|---|
| ≤ 5 分钟 | 自己 retry + 查 https://mobai.run/docs/ |
| 5-15 分钟 | 看错误信息 / 找已经能跑的类似 DSL 复制改 / desktop app 重启再试 |
| ≥ 15 分钟 | **升级问题**：找 dev team 或联系 mobai support |

**避免**：单步骤被卡超 5 分钟仍然在反复尝试同一个动作（如不断尝试同一种方式找
一个找不到的元素）—— 这是时间黑洞，换一种思路或上报会更高效。

---

## 三种使用方式

mobai 平台支持三种使用方式，QA 可按需选：

### 方式 A：Desktop app GUI 录制 + 回放

- desktop app 直接操作设备 → 录制成 .mob 脚本 → 后续可回放
- 适合不熟 JSON DSL 的 QA
- 适用于：固定 flow 回归、smoke test

### 方式 B：手写 .mob 脚本

- 用 JSON 写 DSL → 通过 desktop app / MCP / HTTP API 运行
- 适合需要精细控制（断言、retry 策略、condition 跳转）的场景
- 写 DSL 前一定先查 https://mobai.run/docs/ 拿 action / predicate 命名

### 方式 C：AI agent 模式（本 skill 走这条路径）

- 用自然语言描述任务给 AI → AI 自动生成并执行 DSL
- 本 skill 优化的就是这条路径：用 Claude Code + mobai MCP 自动跑 verify flow

---

## FAQ

### Q1: claude 没自动加载 skill

手动调用：`/mobai-skill-qa` 或 "用 mobai-skill-qa 帮我跑 X 流程"。

### Q2: mobai 报 `Connection refused`

MobAI desktop 未运行或端口被占：

```bash
lsof -i :8686
```

重启 MobAI desktop 即可。

### Q3: tap 命中但 screen 不变

hit area 仅限于 icon 而非整个 cell。Skill 按 R3 ladder 降级到 `parent_of`
或 coords（详见 SKILL.md R3）。

### Q4: 我的 app 还在开发中

两种方式：

- **本地**: 在 Xcode build & run 到 Simulator → 关 Xcode → 用 mobai 接管
- **CI**: 用 mobai 平台的远程编译 + 部署 pipeline

---

## 反馈

| 类型 | 渠道 |
|---|---|
| Skill 内容错误 | [Open an issue](https://github.com/theplant/mobai-skill-qa/issues) / 或直接编辑 references 提 PR |
| mobai 平台 bug | https://github.com/MobAI-App/mobai-mcp/issues |
| Discord (mobai 社区) | https://discord.gg/AuzbFJGm |

---

## 官方文档

- 主站：https://mobai.run/
- 文档：https://mobai.run/docs/
- 团队博客（含 real device 详解）：https://dev.to/mobai_019d06386873d90ed58/
