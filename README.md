# handover

**给 AI 会话用的「项目任务状态层」。**  [English](README.en.md)


一个项目一份 `.handover/events.jsonl`（append-only 真源）+ 一份 `STATE.md`（派生视图）。
下次开新会话，agent 读 1800 字就知道：做到哪了、定过什么、**明确否决过什么**、什么还悬着、下一步干什么。

单文件 Python，无依赖，不需要数据库、不需要向量、不需要云。仓库名 `handover-cli`，命令是 `handover`。

```
handover add decision "状态层用 append-only 事件，不用可变的 JSON" --why "改主意要能看见历史，不能被覆盖"
handover brief        # 1800 字，直接粘进新会话
```

---

## 它解决的不是"记忆"，是"接续"

市面上的接续方案基本是三种，都不解决真问题：

| 做法 | 它交付什么 | 为什么不够 |
|---|---|---|
| 对话归档 + 检索（把历史聊天存起来，按关键词召回） | 一堆相关的对话片段 | 交付的是**材料**，不是**状态**。材料还得人再读一遍才能做决定 |
| 记忆层（抽事实条目：用户偏好、项目背景） | 若干条"事实" | 抽象层级错了。压缩必然丢掉**理由**，而"为什么没走那条路"恰恰是否决时最需要的 |
| 自动摘要（让模型总结上文） | 一段流畅的概述 | 只保留发生了什么，丢掉被否掉的方案、悬而未决的问题、以及**为什么** |

它们共同的盲点：**没有一个地方承载"任务状态"这个对象**。

所以 handover 不碰对话，只做一件事：维护一份**可被下一轮直接使用的状态**，且这份状态里有一等公民的「已否决」。

## 三个设计选择

**1. 真源是事件流，视图是派生的。**
`events.jsonl` 只追加不修改，`STATE.md` 每次由它重新渲染。改主意不删旧条目，用 `--target` 把旧的标成 superseded——历史留着，视图干净。

**2. 六段固定结构，其中「已否决」必须存在。**

```
目标 / 阶段 / 已定 / 已否决（别重新提） / 待定 / 下一步
```

新会话最贵的错误不是"不知道做过什么"，是**把已经被否掉的方案重新提一遍**。所以否决项不写"为什么不行"就不算记完。

**3. 注入走文件，不走 API。**
不调任何平台的记忆接口，就是项目根一个 `AGENTS.md` 里的标记块 + 一份 `STATE.md`。任何 harness（Claude Code / Codex / Cursor / WorkBuddy / 自研 agent）都能读文件，谁也不必先支持你。

## 60 秒上手

```bash
# 1. 装
git clone https://github.com/4nil/handover-cli ~/Projects/handover-cli
cd ~/Projects/handover-cli && ./install.sh          # 软链到 ~/.local/bin/handover

# 2. 在一个已有项目里初始化
cd ~/your-project
handover init                                    # 建 .handover/、STATE.md，给 AGENTS.md 加状态块

# 3. 灌基线（可选）：从已有文档抽候选，人工确认
handover seed --limit 40
handover pending
handover confirm q-20261219-01 q-20261219-03     # 确认的转正，其余 drop

# 4. 日常：开工读，收工写
handover brief
handover add decision "……" --why "……" --ref docs/xxx.md:12
handover add rejection "不做 iOS" --why "端侧 API 只有 Android，重写不划算"
```

`install.sh` 只是软链，也可以直接把 `handover` 拷到任意 `PATH` 目录。只想要一个文件：从 [Releases](https://github.com/4nil/handover-cli/releases/latest) 下 `handover`，`chmod +x` 就行了。

机器上的老项目不用一个个手敲：

```bash
handover init --scan ~/Projects           # 先列候选（认 .git / README / package.json 等，两层深）
handover init --scan ~/Projects --yes     # 确认后批量接入
```

跳过 `node_modules`、`dist` 这类目录；已接入的跳过；被上级 `.handover` 遮住的子目录不建——那是 `--area` 的事，要独立得显式 `handover init <路径>`。

## 让 agent 自己装

上面那段是给人看的。如果你习惯把需求直接丢给能执行命令的 agent（Claude Code / Codex / Cursor / WorkBuddy / 自研脚本），复制下面这段给它：

```
帮我把 handover 装好，并在当前项目里初始化：

1. git clone https://github.com/4nil/handover-cli ~/Projects/handover-cli
2. cd ~/Projects/handover-cli && ./install.sh
3. handover --version        # 应输出 handover 0.4.0
4. handover skill install --dir <你所在 harness 的 skills 根目录>
5. handover init && handover doctor

装完把 doctor 的完整输出贴给我。然后按我们这轮对话写基线：
一条 goal、一条 stage、至少一条 rejection（为什么不做某个方案）。
```

三点说明：

- `<skills 根目录>` 必须填成具体值，agent 猜不到你的目录约定（仓库地址已经写好了）。
- 第 4 步是给**下一个**会话用的：装完新开会话才生效。它和当前会话无关，当前会话照第 1–3 步用就行。
- 如果 agent 只能聊天、不能执行命令，让它把 `install.sh` 里那两行（`mkdir -p` + `ln -sf`）展开给你手动跑。

装好之后，agent 读的是 [skill/SKILL.md](skill/SKILL.md)：开工先 `handover brief`，收工按 `decision / rejection / open` 各记一条。

## 支持的 harness

一个项目可能被多个工具打开，状态只有一份。handover 分两层接：

- **技能**（让 agent 知道怎么读写状态）：装到各家 `skills/` 目录，`handover skill install --auto` 一次装到本机检测到的所有 harness。
- **锚点**（让 agent 开工时看得见状态）：只有一句指针，写进不读 `AGENTS.md` 的那些工具；原生读 `AGENTS.md` 的不用写。

| harness | 技能目录 | 项目锚点 |
|---|---|---|
| Claude Code | `~/.claude/skills` | `CLAUDE.md` |
| OpenAI Codex CLI | `~/.codex/skills` | `AGENTS.md`（原生） |
| 豆包工作 / 通用 agents | `~/.agents/skills` | `AGENTS.md`（原生） |
| WorkBuddy | `~/.workbuddy/skills` | `AGENTS.md`（原生） |
| Gemini CLI | `~/.gemini/skills` | `GEMINI.md` |
| Continue | `~/.continue/skills` | `.continue/rules/handover.md` |
| OpenCode | `~/.config/opencode/skills` | `AGENTS.md`（原生） |
| Trae | `~/.trae/skills` | `.trae/rules/project_rules.md` |
| CodeBuddy | `~/.codebuddy/skills` | `.codebuddy/rules/handover.md` |
| Qwen Code / Kilo / Amp | `~/.qwen` `~/.kilo` `~/.config/amp` 下的 `skills/` | `AGENTS.md`（原生） |
| GitHub Copilot | 无 | `.github/copilot-instructions.md` |
| Cursor | 无 | `.cursor/rules/handover.mdc` |
| Windsurf | 无 | `.windsurf/rules/handover.md` |
| Cline / Roo Code | 无 | `.clinerules/handover.md` / `.roo/rules/handover.md` |
| Aider | 无 | `CONVENTIONS.md` |
| Zed | 无 | `.rules` |

```bash
handover harness                 # 支持表 + 本机装没装
handover skill install --auto    # 技能装到本机所有 harness
handover link --auto             # 在项目里写锚点（幂等，重跑只更新标记块）
handover doctor                  # 会顺带报技能装了几处、锚点写了几个
```

锚点里没有状态正文，只有一句"状态在 AGENTS.md 的 handover 块，开工先 `handover brief`"——**不做第二份手写**，这也是它敢往 10 个文件里写的原因。

## 命令

| 命令 | 作用 |
|---|---|
| `handover init [dir]` | 建 `.handover/`、`STATE.md`，往 `AGENTS.md` 插标记块（`--dry-run` 只看不写） |
| `handover init --scan <root> [--yes]` | 批量接入本机还没接的项目：跳过已接入、跳过被上级遮住的子目录 |
| `handover add <kind> <text>` | 追加事件，可选 `--why --ref 文件:行 --area --target --pin` |
| `handover harness` | 支持表：各家技能目录、项目锚点、本机是否已装 |
| `handover link [id…] --auto` | 给 Cursor / Copilot / Gemini / Aider 等写一句锚点 |
| `handover skill install --auto` | 技能装到本机检测到的所有 harness |
| `handover where` | 我现在在哪个项目（解析不到就列出本机所有项目） |
| `handover brief` | 开工读物 ≤1800 字（`--area X` 看子项目，`--chain` 串上级仓） |
| `handover overview` | 全部项目总览，每项目一行（只有用户要"所有项目"时才用） |
| `handover render` | 重写 `STATE.md` + `AGENTS.md` 状态块 |
| `handover list [--kind k] [--all] [--area X]` | 列事件 |
| `handover show <id>` | 一条事件的完整内容与出处 |
| `handover supersede <id> --why "…"` | 作废旧事件（不删历史） |
| `handover pending` / `confirm` / `drop` | 候选事件的三态流转 |
| `handover seed [--days N] [--limit N] [--with-daily]` | 从存量 md 抽候选（启发式，只用于冷启动） |
| `handover migrate [dir]` | 把旧版 `.memo/` 迁到 `.handover/`（重写标记 + 重渲染） |
| `handover doctor` | 自检：目录、空壳、状态是否过期、分布、出处缺失 |
| `handover skill print\|install [--dir]` | 打印/安装给 agent 的契约（SKILL.md） |

任何子命令都能用 `-C <路径>` 指定项目目录（等价于先 `cd` 过去），cwd 不在项目里时特别有用；项目根也可用 `HANDOVER_ROOT` 固定，候选扫描根用 `HANDOVER_PROJECTS`（默认 `~/Projects`）。

## 事件模型

```json
{"id": "d-20261219-03", "ts": "2026-12-19T15:45:48", "kind": "decision",
 "text": "入线四入口已全切 9093 直连桥接并 e2e 验证",
 "why": "实测租户不串、录音名==callId，取代原先的 AMI 桥接方案",
 "ref": {"file": "docs/迁移方案.md", "line": 1},
 "pin": true, "area": "", "supersedes": "q-20261218-05"}
```

7 种 `kind`：

| kind | 前缀 | 回答什么 |
|---|---|---|
| `goal` | `g` | 这个项目到底要什么 |
| `stage` | `s` | 现在在哪个阶段 |
| `decision` | `d` | 定了什么做法 |
| `rejection` | `x` | **明确不做什么**（最重要） |
| `open` | `q` | 什么还悬着 |
| `next` | `n` | 下一步做什么 |
| `fact` | `f` | 影响判断的背景事实（不是待办） |

`pin: true` = 定盘星：渲染时**永不被预算裁掉**，排在本段最前。用于"被裁掉会让下一个人做错事"的决策。

`area` = 子项目名，用于"一个仓里十几个并列子工程"的场景，见 [docs/multi-project.md](docs/multi-project.md)。

## 渲染策略

`STATE.md` 是给人看的全量（≤3800 字），`handover brief` 是开工读物（≤1800 字）。超预算时的裁剪顺序：

```
背景 → 下一步 → 已否决 → 已定 → 待定（待定最后丢，pin 永不丢）
```

先保住每段 2 条（广度），再退到 1 条，被裁的条数在末尾提示。为什么是这个顺序、为什么不把 `STATE.md` 用 `@import` 塞进 `CLAUDE.md`，见 [docs/render-policy.md](docs/render-policy.md)。

## 多项目仓库

```
studio/
├── .handover/            ← 顶层一份，工厂级决策记这里
├── game-a/           ← 子工程，自己的 STATUS.md
├── game-b/
└── ...
```

```bash
handover add stage "P2 通过、未接美术" --area game-a
handover brief                        # 工厂级 + 在产索引（一行一个子项目）
handover brief --area game-a       # 工厂级 + 这一款
```

判断阈值：**子项目有自己的接收方、自己的上线节奏、自己的否决项**时才单独 `handover init`；否则都是 `--area`。

## 让 agent 真的会写

工具只提供写的能力，不提供写的时机。handover 的答案是**收工仪式**：每一轮结束前，agent 自己判断本轮有没有产生决策/否决/待定，有就写一条，人只负责"这条不用记"。

具体契约（读什么、什么时候写、怎么写 why）在 [skill/SKILL.md](skill/SKILL.md)，装给任意 agent：

```bash
handover skill install --dir ~/.claude/skills     # 或 ~/.agents/skills / ~/.workbuddy/skills
handover skill print                              # 直接看内容
```

`skill/SKILL.md` 是这份契约的源文件，`handover skill install` 读它；改完不用重新打包。

## 非目标

- **不做对话归档、不做全文检索、不做 embedding。** 那是另一个产品。
- **不承诺"更懂你"。** 只承诺"换一个 harness 也能接着干"。
- **不自动改代码、不做任务调度。** 它是状态层，不是执行层。
- **不替代项目的 `README` / `MEMORY.md` / 设计文档。** 那些是真源，handover 只记"当前态 + 未决 + 否决"。
- **不绑定代码仓。** 任何有目标、有阶段、有取舍的项目都能用：产品、研究、装修、找工作。不需要 git，也不需要是软件项目。

`seed` 是唯一的启发式组件，定位是**冷启动提示**，永远需要人工确认；正则抽散文必然误判，别指望它。

## 已知限制

- 老事件的 `ts` 可能只有日期（早期版本没有时刻），同日顺序只能靠 id 后缀。
- 没有 `rename-area` / `archive`，改口径要手工编辑 JSONL。
- `handover show` 不按 area 过滤。
- 裁剪按追加顺序当时间顺序；手工批量灌历史时顺序可能不等于真实时间。

## 目录

```
handover                 单文件 CLI（Python 3.10+，仅标准库）
STATE.md             本仓自己的状态（handover 生成，勿手改）
.handover/           本仓自己的事件流（append-only 真源，随仓提交，当一个活的样例看）
skill/SKILL.md       给 agent 的契约，handover skill install 分发
docs/                设计判断与实现细节
examples/demo/       一个跑得起来的样例项目（虚构数据）
test/smoke.sh        冒烟测试，临时目录里跑主路径，无依赖
install.sh           软链到 ~/.local/bin
```

```bash
./test/smoke.sh       # 21 项，全部在 mktemp 目录里跑，不碰你的项目
```

## License

MIT，见 [LICENSE](LICENSE)。
