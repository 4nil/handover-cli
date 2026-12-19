# 事件模型

## 真源与视图

```
<project>/.handover/
├── events.jsonl      # 唯一真源，append-only，一行一个事件
├── pending.jsonl     # 候选（seed 抽出来的，未经人工确认）
└── config.json       # {"project": "...", "created": "...", "schema": 1}
<project>/STATE.md    # 派生视图，勿手改
<project>/AGENTS.md   # 里面的 <!-- handover:begin --> 块是同一份视图
```

`handover render` 会同时重写 `STATE.md` 和 `AGENTS.md` 里的标记块。两者内容一致——**不要两处手写状态**。

## 一条事件的字段

```json
{
  "id": "d-20261219-03",
  "ts": "2026-12-19T15:45:48",
  "kind": "decision",
  "text": "一句话说清定了什么",
  "why": "为什么这么定 / 为什么不能反过来（最重要）",
  "actor": "agent:claude-code",
  "ref": {"file": "docs/迁移方案.md", "line": 1, "quote": "可选原文"},
  "pin": true,
  "area": "game-a",
  "supersedes": "q-20261218-05"
}
```

| 字段 | 必填 | 说明 |
|---|---|---|
| `id` | 是 | `<前缀>-<YYYYMMDD>-<NN>`，同日递增，人可读、可引用 |
| `ts` | 是 | 带时刻。早期版本只有日期，读取时兼容 |
| `kind` | 是 | 见下表 |
| `text` | 是 | 一句话。写在"能被下一轮直接执行/否决"的粒度上 |
| `why` | 强烈建议 | 判据、被否掉的替代方案、踩过的坑。**这是 handover 与"待办列表"的区别** |
| `ref` | 建议 | `file` (+ `line`)，指向原话出处。`also` 可挂第二出处 |
| `pin` | 可选 | 定盘星：渲染时永不裁剪、排段首 |
| `area` | 可选 | 子项目名，多工程仓库用 |
| `supersedes` | 可选 | 本条替代哪条旧事件 |

## 七种 kind

| kind | 前缀 | 用途 | 写法要求 |
|---|---|---|---|
| `goal` | `g` | 项目要什么、边界在哪 | 一段话，写清"不做什么" |
| `stage` | `s` | 当前阶段与进度 | 一句话带完成度 |
| `decision` | `d` | 定了做法 | **必须写 why**，否则下轮无法判断能否推翻 |
| `rejection` | `x` | 明确不做 / 否掉某方案 | **最重要**，必须写清为什么不行 |
| `open` | `q` | 悬而未决 | 写清"卡在谁/卡在什么信息" |
| `next` | `n` | 下一步动作 | 可执行粒度，不是里程碑口号 |
| `fact` | `f` | 影响判断的背景事实 | 不是待办，不是操作技巧 |

`fact` 最容易滥用：一次性操作知识（某个工具装在哪）、环境噪音（今天网络不好）不属于项目状态，不要记——它们会稀释状态、并在渲染时被优先裁掉。

## 三种流转

**改主意（supersede）**

```bash
handover add decision "新结论" --target d-20261001-02
handover supersede q-20261001-07 --why "已被 decision 覆盖"
```

旧事件不删，只在渲染时剔除。历史里 `superseded_ids()` 会把它算作死条目。

任何时候改主意，**先找有没有对应的旧条目**。留下两条互相矛盾的 `open` 是 handover 最常见的失效方式：新会话读到"X 还没做"和"X 已完成"，只能猜。

**候选（pending）**

`handover seed` 从存量 markdown 抽出来的条目进 `pending.jsonl`，先人工过一遍：

```bash
handover pending
handover confirm q-20261219-01 q-20261219-02   # 转正
handover drop q-20261219-03                    # 丢掉
```

`.handover/pending.jsonl` 建议加进 `.gitignore`——它是本地草稿。

**定盘星（pin）**

```bash
handover add decision "Python=会话运行时，Java=业务数据面；判据是缺了它下一帧会不会晚" --pin
```

判据很窄：**这条被裁掉会不会让下一个人做错事？** 会，才 pin。每段三到五条为限，pin 多了等于没有 pin。

## 一致性规则

- `STATE.md` 只由 `handover render` 生成；手改会在下次渲染时被覆盖。
- `events.jsonl` 不手工编辑。需要改内容就追加一条并 `--target` 旧的（唯一例外：修 `ref` 之类的元数据错误）。
- `AGENTS.md` 的标记块之外的内容归项目自己，handover 不碰。
- `handover doctor` 会检查：`.handover/` 是否存在、事件数、`STATE.md` 是否比 events 旧、标记块是否存在、`pin`/`ref` 缺失情况。
