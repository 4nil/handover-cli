# 多项目仓库：一个 handover 还是一片 handover

## 判断阈值

不是按"目录里有很多文件夹"分，是按**决策是否会互相污染**分：

| 情况 | 做法 |
|---|---|
| 一堆并列子工程，共享选品/技术/流程决策 | **顶层一份 `.handover`**，子工程加 `--area` |
| 子工程有自己的接收方、自己的上线节奏、自己的否决项 | **子工程单独 `handover init`** |
| 子工程已有成熟的状态体系（如自己的 `STATUS.md`、`MEMORY.md`） | 顶层 handover 只记"当前态 + 未决"，不复制口径 |

第二条的例子：一个仓里 11 个小游戏，但它们共用选品口径、分发梯度、埋点方案——这些决策写 11 遍就是 11 份会漂移的副本。所以顶层一份，每个游戏一个 area。

反过来，如果某个子工程独立交付、独立验收、有外部对接方，它的否决项和顶层没关系，才值得单独建。

## area 的写法

```bash
# 工厂级（不加 --area）：选品口径、分发策略、技术方案
handover add decision "选品三项口径：上线 ≤48 个月 + 票数 ≥10 万 + 月均 ≥3000 票"

# 子项目级
handover add stage "P2 通过、未接美术" --area game-a
handover add open "音效是否外包" --area game-a
```

`area` 就是事件的普通字段，不校验、不改名。名字请用稳定短名（目录名或 slug），因为它是渲染分组的键。

## 读法

```bash
handover brief                  # 工厂级状态 + 在产索引（一行一个 area）
handover brief --area game-a # 工厂级状态 + 这一款的所有段
handover list --area game-a  # 只列这一款的原始事件
handover list                   # 全列（默认不含 area 条目）
```

`STATE.md` 里每个 area 会展开成 `## 在产：<名>` 一小块，取最新一条目标/阶段/下一步/待定/已否决——够看懂"这一款现在什么情况"，不够看懂"为什么"，那要 `handover show`。

## `--chain`：子工程自己建了 handover 之后

```bash
cd studio/game-a && handover brief --chain
```

沿父目录向上，把每个 `.handover` 都打印一遍：先工厂级，再本仓。用于"子工程独立建了 handover，但仍要继承工厂级决策"的情况。

## 和已有 `STATUS.md` / `MEMORY.md` 的分工

子工程已经有自己的状态文件时，**不要让 handover 复制一遍**。分工是：

- `STATUS.md` / `MEMORY.md`：真源，写细节、写口径、写规范。
- `.handover`：只写"当前态 + 未决 + 否决"，每条带 `ref` 指回真源。

判定标准：如果一条内容在 `MEMORY.md` 里已经写清楚，handover 里就不该有它的完整版本；最多一条 `decision` 声明"本仓口径的真源在 `MEMORY.md`，handover 不复制"，然后只记差异和未决。

反例（踩过）：把 `MEMORY.md` 里 8 条交付口径全部复述进 handover，结果两份开始漂移，且没人知道该信哪份。
