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

Originally built for our internal QA team distribution. Shared publicly as a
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

## Install (5 minutes)

---

## 1. 先决条件

| 项 | 安装 | 检查 |
|---|---|---|
| macOS | 系统自带 | `uname -s` → `Darwin` |
| Xcode + iOS Simulator runtime | App Store + Settings → Components | `xcrun simctl list runtimes \| grep iOS` |
| Node.js 18+ | `brew install node` | `node -v` |
| Claude Code | https://claude.com/claude-code | `claude --version` |
| Anthropic API key 或 Claude Pro | console.anthropic.com 或订阅 Pro | claude 启动能正常对话 |

---

## 2. 下载 MobAI desktop

👉 https://mobai.run/download

安装后必须启动一次（注册 license + bridge auto-start）。

Free tier 1 device + 100 API calls/day；测试量大建议升级 Plus / Pro。

---

## 3. 跑 install.sh

将整个 `mobai-skill-qa/` 目录复制到本地，然后：

```bash
bash mobai-skill-qa/install/install.sh
```

脚本自动：

1. 检查依赖
2. 提示启动 MobAI desktop（若未启动）
3. 注册 `mobai-mcp` 到 claude-code
4. 复制 skill 到 `~/.claude/skills/mobai-skill-qa/`
5. 跑 `scripts/verify.sh` 自检

---

## 4. 连接设备

iOS Simulator（最快）:

```bash
xcrun simctl list devices available | grep iPhone
xcrun simctl boot "iPhone 17 Pro"
open -a Simulator
```

Android emulator / 物理 iOS / 物理 Android 详见 mobai docs。

---

## 5. 跑首测

在 Claude Code 终端输入：

```
用 mobai 看一下我的设备
```

预期 Claude 行为：

1. 自动加载 mobai-skill-qa skill
2. 调 `mcp__mobai__list_devices`
3. 返回设备列表（含 bridgeRunning 状态）

---

## 测试场景模板（复制即用）

### 场景 1：启动 smoke

```
用 mobai 启动 com.example.app 并验证主页加载，
看到底部 tab bar 和 "首页" 标题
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

## FAQ

### Q1: claude 没自动加载 skill

手动调用：`/mobai-skill-qa` 或 "用 mobai-skill-qa 帮我跑 X 流程"。

### Q2: mobai 报 `Connection refused`

MobAI desktop 未运行或端口被占：

```bash
lsof -i :8686
```

重启 MobAI desktop 即可。

### Q3: `HTTP 402: Device limit reached`

Free tier 1 device 限制。在 desktop 手动断开旧设备，或升级 Plus / Pro。

### Q4: tap 命中但 screen 不变

hit area 仅限于 icon 而非整个 cell。Skill 按 R3 ladder 降级到 `parent_of`
或 coords（详见 SKILL.md R3）。

### Q5: 我的 app 还在开发中

两种方式：

- **本地**: 在 Xcode build & run 到 Simulator → 关 Xcode → 用 mobai 接管
- **CI**: 用 mobai 平台的远程编译 + 部署 pipeline

---

## 反馈

| 类型 | 渠道 |
|---|---|
| Skill 内容错误 | issue / 直接编辑 references |
| mobai 平台 bug | https://github.com/MobAI-App/mobai-mcp/issues |
| Discord | https://discord.gg/AuzbFJGm |
