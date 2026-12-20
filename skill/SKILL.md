---
name: handover
description: 项目任务状态层。当前项目有 .handover/ 或 STATE.md 时，凡是需要"上次做到哪、之前定过什么、为什么没走某个方案"就先读它；收工时把本轮的决定、否决、待定写入。用户问「下一步做什么 / 接着做什么 / 继续 / 上次到哪 / 这个项目到哪了」，或提到项目进展、交接、接手、别重复解释、写状态、记决策时使用。
---

# handover — 项目任务状态层

真源是 `.handover/events.jsonl`（append-only），`STATE.md` 是它派生的视图。**不要手改 STATE.md**，改动用 CLI。

## 开工

0. **先确认是哪个项目**（最容易错的一步）：
   - `handover where`：解析到项目会打印项目根和 `--area` 列表；解析不到会列出本机所有已有 handover 的项目。
   - 解析到 → 本轮**只读这一个项目**，不要顺带汇报别的项目。
   - 解析不到 → 先看它给出的那句话：写着"这是个 git 仓库"就是当前目录还没接入，请用户跑 `handover init`（想先看会生成什么就 `--dry-run`），**不要**顺手拿候选列表里别的项目来答；不是 git 仓库时，才拿候选列表问用户「哪一个」，或用户已说明时用 `-C` 指定：`handover brief -C ~/Projects/<name>`。
   - **禁止**为了回答"下一步做什么"去遍历所有项目。只有用户明说"看下所有项目 / 总览"时才 `handover overview`（每项目一行），不要把几份 brief 拼在一起。

1. 先跑 `handover brief`（≤1800 字，已含目标 / 阶段 / 已定 / 已否决 / 待定 / 下一步；每行末尾有出处 `文件:行号`）；要全量读项目根的 `STATE.md`（≤3800 字，未裁剪版）。
2. 任务涉及取舍、历史原因时，再看 `.handover/events.jsonl` 里对应 `id` 的条目（含出处 `ref.file:line`）。
3. 如果 `STATE.md` 不存在，先问用户是否 `handover init`，不要自己猜项目状态。

## 收工（关键）

本轮只要产生了下列任何一种，就必须写入，一条一句话：

| 情况 | 命令 |
|---|---|
| 定了做法 | `handover add decision "…" --why "为什么"` |
| 明确不做 / 否掉某方案 | `handover add rejection "…" --why "为什么"` |
| 悬而未决 | `handover add open "…"` |
| 下一步要做什么 | `handover add next "…"` |
| 阶段变了 | `handover add stage "…"` |
| 项目目标变了 | `handover add goal "…"` |

- `--ref 相对路径:行号` 指向原话出处（优先加，这是可审计的基础）。
- **否决项比决定项更重要**：用户说"不要 X""这条路走不通""试过了不行"，必须记 `rejection`，并写清为什么。
- **改主意不要新加一条覆盖**：用 `handover add decision "新说法" --target <旧 id>`，旧条目会被标 superseded、不再出现在 STATE.md，但历史留在 events.jsonl。
- **改主意先找旧条目**：新结论如果让某条 open / next 过期，用 `--target` 把它一起作废，不要留下两条互相矛盾的待定。
- **定盘星用 `--pin`**：这条决策若被裁掉会让下一个人做错事（例如服务边界判据、明确不做的方向），加 `--pin`——渲染时永不裁剪、排在本段最前。每段 pin 控制在 3 条以内，pin 多了等于没有 pin。
- **写到对的仓库**：`handover where` 先确认；不在项目目录里就 `-C`：`handover add decision "…" --why "…" -C ~/Projects/<name>`（`-C` 可放在命令任意位置）。
- 事件 `ts` 带时刻（`2026-12-19T15:45:48`），同一天的因果顺序看它，不要靠 id 后缀。
- 拿不准要不要记：先 `handover add open "…"`，比漏掉强。

## 多项目仓库（一个 handover 管多个子工程）

目录下有一堆并列子工程时（例如 `studio/` 下 11 个小游戏），**顶层一份 `.handover`，不逐个建**：

- 写某款的状态要加 `--area`：`handover add stage "P2 通过、未接美术" --area game-b`
- 工厂级决策（选品口径、分发顺序、技术方案、制作流程）**不加** `--area`
- 读：`handover brief`（工厂级 + 在产索引）· `handover brief --area game-b`（工厂级 + 该款）· `handover list --area game-b`
- 子工程**已有自己的 STATUS.md 时**：handover 里只写「一句话阶段 + 指针」，明细留在那份 STATUS.md。同一件事不要两处维护。
- 只有子工程变成**独立运营 / 独立发布节奏**时才给它单独 `handover init`（就近优先会自动用它，遮住父级），那时用 `handover brief --chain` 把顶层一起读。

## 交接

- 需要把状态带到别处（网页版 AI、别人）：`handover brief`，输出 ≈1100 字，直接粘。
- 换 harness / 换天接手：先读 `STATE.md`，不要重新问一遍已经定过的事。

## 首次接入 / 维护（人来做，agent 只在被要求时做）

```bash
handover init                    # 建 .handover/，写第一条 goal，生成 STATE.md，往 AGENTS.md 插状态块（首次备份 .bak）
handover init --scan ~/Projects          # 列出本机还没接入的项目（git 仓 / README / package.json 等认，两层深）
handover init --scan ~/Projects --yes    # 确认后批量接入；已接入的跳过，子目录被上级遮住的不建（那是 --area 的事）
handover seed --limit 20         # 从 AGENTS.md / MEMORY.md 等存量文档抽候选到 pending，人工筛
handover pending / handover confirm d-xxx / handover drop x-xxx
handover render                  # 重算 STATE.md 并同步 AGENTS.md 状态块
handover doctor                  # 自检：目录、状态块、条数；状态块落后于 events 会 ✗（修法是 render）
```

`seed` 只是冷启动的启发式，正则抽散文必然误判；**日常状态只能由 agent 干活时写**。

## 换 harness

同一个项目可能被多个 harness 打开，状态只有一份（`AGENTS.md` 的 handover 块）。
新机器 / 新工具接入：`handover harness` 看支持表 → `handover skill install --auto` 装技能 → 在项目里 `handover link --auto` 写锚点（Cursor / Copilot / Gemini / Aider 等不读 AGENTS.md 的才需要锚点，只是一句指针）。

## 边界

- 项目不必是代码仓：产品、研究、装修、找工作都适用，`.handover/` 只是一个目录，不需要 git。
- 不要把整段对话塞进事件，一句话一条。
- 不要记录可从代码/文档直接读到的事实（版本号、文件名）。
- 用户说"重说一遍"成本低于查状态时，别再查。
