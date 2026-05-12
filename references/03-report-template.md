# 03 — QA Verify Report Template

> Use after every verify session. Fill the template, save to
> `~/.claude/mobai-reports/<date>-<task>.md`.
>
> Verify mode = 单一 linear flow + criteria PASS/FAIL only. **不要写 phase 切分 / findings
> severity / hard rule echo** — 那些是 hunt mode 用的，会让报告冗长无重点。

---

## When to use which section

| Section | 必填 | 内容 |
|---|---|---|
| Header | ✅ | 1 page metadata |
| Executive Summary | ✅ | 5 行表格 |
| Criteria Results | ✅ | 每条 binary PASS/FAIL |
| Screenshots | ✅ | 编号 + 用途 |
| What was NOT covered | ✅ | 排除项 |
| Notes / Friction | 可选 | DSL 命令问题、环境怪事、recovery 步骤 |

---

## Template — 复制即用

下面整段拷到 `<date>-<task>.md`，替换 `<...>` 占位即可。

```markdown
# <project> Verify Report — <一句话主题>

**Date**: YYYY-MM-DD HH:MM–HH:MM (~Nmin)
**Tester**: <name> + Claude Code + mobai MCP
**Device**: <model> <OS version> simulator/device (UDID `...`)
**App**: <name> v<version> (`<bundle_id>`)
**Branch / Build**: <git branch or build number>

---

## Executive Summary

| Indicator | Result |
|---|---|
| Criteria planned / passed | N / M |
| **Headline outcome** | ✅ / ⚠️ / ❌ <one sentence describing pass/blocker> |
| Crashes | 0 / N |
| First-try DSL success rate | ~Z% |
| Screenshots | `~/.claude/mobai-reports/screenshots/<date>/` |

---

## Criteria Results

| ID | Criterion | Result | Notes |
|---|---|---|---|
| C1 | Login screen rendered with email + password fields | ✅ | screenshot p_01 |
| C2 | Submit with valid creds lands on My Account screen | ✅ | screenshot p_03 |
| C3 | Submit with empty email shows inline error | ✅ | screenshot p_04 |
| C4 | No "Error" / "エラー" text in final state | ✅ | assert_not_exists pass |
| C5 | <criterion> | ❌ | <observed behavior + screenshot> |

> 写 criterion 的规则：每条必须 binary（PASS 或 FAIL，无 partial）+ 可观察（不写
> "看起来 OK"）。

---

## Screenshots

按时间顺序：

- `p_01_login_screen.png` — entry state
- `p_02_form_filled.png` — pre-submit
- `p_03_my_account.png` — post-submit success
- `p_04_inline_error.png` — empty email negative branch
- ...

---

## What was NOT covered

明确写下没跑的范围，避免后续误以为已覆盖：

- <SSO 路径（Apple / Google / Facebook）— 本 session 只跑 email/password>
- <网络异常注入（airplane mode）— 需 device 级 toggle>
- <Push notification 权限弹窗— 系统层，不属于本流程>

---

## Notes / Friction (optional)

如有以下情况，写一段简短记录（不写报告体里）：

- DSL 命令试错：哪个 selector 第一次失败、降级到 L<n> 才命中
- 环境怪事：simulator 假死 / mobai bridge 重启 / sim 系统 locale 影响 OS chrome 语言
- Recovery 步骤：手动介入了什么、之后能不能自动化

例：

> Email 字段 type 后 `[content=...]` 显示注入了 "TV" 后缀（iOS autocorrect）。改用
> `xcrun simctl pbcopy` + osascript Cmd+V 绕过，稳定通过。考虑加入下次 verify 默认
> 步骤。
```

---

## 反模式

❌ **没 binary criteria 就写报告** → 变记叙文，无法做 PASS/FAIL 判断
❌ **Criterion 写"看起来登录成功"** → 不可观察，无法自动 verify
❌ **遗漏 What was NOT covered** → 下次会误以为 SSO 也跑过了
❌ **Screenshot 不编号** → 复盘时找不到对应步骤
❌ **把 findings list 塞进 Criteria Results** → 那是 hunt mode 的，verify 只产
   PASS/FAIL，不分 severity

---

## Tip：用 mobai DSL 计算 first-try success rate

session 末统计：

```
first-try success rate = (一次命中的 DSL step 数) / (总 DSL step 数) × 100%
```

低于 60% 说明 selector 写法有问题，复盘看 `R3 L1→L5 trace` 找根因。
