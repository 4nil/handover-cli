# Changelog

## 0.4.3

- 对外措辞去掉"编程"限定：README 首句改为「给 AI 会话用的项目任务状态层」；技能描述补「项目进展」「交接」「这个项目到哪了」触发词；非目标里明确「不绑定代码仓」——任何有目标、有阶段、有取舍的项目都能用。
- 能力没变：`.handover/` 只是一个目录，从来不需要 git。改的是首屏：之前「编程」两个字直接劝退了非软件场景的读者。

## 0.4.2

- `handover init` 不再给刚新建的 `AGENTS.md` 留 `.bak`：干净目录首次接入会留一个内容相同的备份文件（自用时当场踩到）。已有 `AGENTS.md` 时照旧备份。
- 本仓自用（dogfooding）：`.handover/events.jsonl`、`STATE.md`、`AGENTS.md` 一起进仓，作为活的样例；业务仓（2610 等）仍只提交视图。

## 0.4.1

- `where` / `brief` 等任何取不到项目的命令：cwd 是 git 仓库但没接入时，先提示 `handover init`（`--dry-run` 可先看），不再只列本机别的项目。之前那个顺序会让 agent 顺着候选去读错项目——在 A 里问"下一步"，答的却是 B 的状态。
- `doctor` 新增一条：AGENTS.md 状态块与 events 的渲染结果逐字比对，落后就 ✗。块是 render 时的快照，只读 AGENTS.md 的 harness（Codex / WorkBuddy / 豆包工作）不会自己跑 brief，块落后等于给他们发旧状态；修法是 `handover render`。
- 新参数 `handover init --scan [root] [--yes]`：扫两层，按 `.git` / `README.md` / `package.json` / `pyproject.toml` 等认项目，批量接入。跳过已接入、跳过 `node_modules`/`dist` 一类目录、跳过被上级 `.handover` 遮住的子目录（那是 `--area` 的事）。
- 新参数 `handover init --dry-run`：只打印会创建什么，不写盘。
- `skill print` 不再多打一个空行，输出与 `skill/SKILL.md` 逐字节一致；内嵌 `SKILL_BODY` 同步（此前落后一版，单独下载 `handover` 单文件的用户会装到旧契约）。

## 0.4.0

- 新命令 `handover harness`：支持表（技能目录 / 项目锚点 / 本机是否已装）。
- 新命令 `handover link [id…] --auto`：给 Cursor、Copilot、Gemini、Aider、Windsurf、Cline、Roo、Continue、Trae、CodeBuddy 写一句锚点，幂等（标记块替换）。
- `handover skill install --auto`：装到本机检测到的所有 harness（实测覆盖 agents / claude / workbuddy / codex / gemini / continue / opencode / trae / codebuddy 九处）。
- 技能契约：描述里补「下一步做什么 / 接着做什么 / 继续」触发词（之前问"下一步"不触发，是漏读状态的另一半原因）。
- `doctor` 追加两行：技能装了几处、本仓锚点写了几个。

## 0.3.0

- 新命令 `handover where`：打印当前解析到的项目根、事件数与 `--area` 列表；解析不到时枚举本机已有项目并退出码 2。
- 新命令 `handover overview`：全部项目总览，每项目一行（阶段 → 下一步），用于用户明确要"所有项目"时。
- 全局参数 `-C <路径>`（可放在命令任意位置）：等价于先 `cd`，解决 harness 的 cwd 不在项目里的问题。
- 环境变量 `HANDOVER_ROOT`（固定项目根）、`HANDOVER_PROJECTS`（候选扫描根，默认 `~/Projects`）。
- 报错改进：cwd 没有 `.handover` 时不再只说"先 init"，而是列出本机候选项目并提示用 `-C`——这正是"在任一项目里问下一步却拿到所有项目"的根因。
- 技能契约：开工新增第 0 步「先确认是哪个项目」，明确禁止为回答"下一步"而遍历所有项目。

## 0.2.0 — 2026-12-19

**改名：`memo` → `handover`。** 名字要说的是"交接"，不是"备忘录"。

- 目录 `.memo/` → `.handover/`，标记 `<!-- handover:begin -->`，环境变量 `HANDOVER_ACTOR` / `HANDOVER_SKILL_DIRS`。
- 新增 `handover migrate [dir]`：把旧 `.memo/` 搬过来、重写 `AGENTS.md` 标记、重渲染；有旧名残留会提示。
- 干净切割，不保留旧目录的只读兼容（否则每处读写都要多一个回退分支）。
- README（中/英）补一节「让 agent 自己装」：可直接粘贴给能执行命令的 harness 的安装指令块。

## 0.1.0 — 2026-12-19

首个公开版本。单文件 CLI，覆盖 init / add / render / brief / list / show /
supersede / pending / confirm / drop / seed / doctor / skill。

设计取舍（都来自在真实项目上的失败）：

- **事件真源 + 派生视图**：`events.jsonl` append-only，`STATE.md` 每次重渲染；
  改主意用 `--target` 打标，不删历史。
- **七种 kind，`rejection` 是一等公民**：新会话最贵的错误是把已否掉的方案重新提。
- **六段固定结构**：目标 / 阶段 / 已定 / 已否决 / 待定 / 下一步。
- **两层预算**：`STATE.md` ≤3800 字，`brief` ≤1800 字；超预算按
  背景 → 下一步 → 已否决 → 已定 → 待定 的顺序裁，先保每段 2 条广度。
- **整条裁剪**：不在行中间截断（半句话比没有更糟）。
- **`--pin` 定盘星**：永不裁剪、排段首；brief 里只打结论不打 why，避免 pin 自己吃光预算。
- **`--area` 多工程**：一个仓十几个子工程时顶层一份 handover，不逐个建。
- **`brief --chain`**：沿父目录串起上级 handover。
- **`doctor` 空壳检测**：`init` 过但零事件时明确报错——空壳 STATE.md 比没有更危险。
- **`ts` 带时刻**：同日因果顺序不再依赖 id 后缀。
- **skill 安装泛化**：`handover skill print|install --dir <skills 根>`，
  默认装到本机已存在的 agent 技能根，不再硬编码某两个平台。

已知限制见 `docs/known-issues.md`。
