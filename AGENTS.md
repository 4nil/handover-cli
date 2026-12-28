# AGENTS.md - handover-cli

## 协作约定

- 开工前先读 `STATE.md`；涉及取舍时再看 `.handover/events.jsonl` 的对应条目
- 收工时把本轮的决策 / 否决 / 待定各写一条：`handover add decision "…" --why "…"`

## 项目状态（handover 自动生成，勿手改）

<!-- handover:begin -->
# 状态（handover-cli）
> 由 `handover render` 于 2026-12-28 22:38 生成，勿手改。真源 `.handover/events.jsonl`（23 条有效 / 27 条历史），改动用 `handover add`。
> 目标：给 AI 编程会话一个「项目任务状态层」：一个项目一份 append-only 事件流，派生出 STATE.md；换会话、换 harness 都能接着干，且不会把已否掉的方案重提一遍
> 阶段：0.4.2 发布线：init / add / brief / render / doctor / skill / harness / link / scan 全通，冒烟 21 项；对外 0 star，分发还没开始

## 已定
- 真源是 append-only 事件流，STATE.md 是派生视图：改主意不删旧条目，用 --target 标 superseded（改主意要能看见历史，不能被覆盖；视图每次从事件流重渲染，才能保证"当前状态"不会与事实漂移） `README.zh.md:32`
- 「已否决」是一等公民：六段结构里必须有这一段，且否决项不写 why 不算记完（新会话最贵的错误不是不知道做过什么，是把已经被否掉的方案重新提一遍） `README.zh.md:37`
- 对外措辞去掉「编程」限定：卖点是项目状态，不是写代码（能力从来没绑定 git（.handover 只是一个目录），但 README 首句和技能描述都写着编程会话，非软件项目的人在第一句就走了） `README.zh.md:3`
- 英文版做默认 README，中文版挪到 README.zh.md（GitHub 展示的永远是 README.md；搜索与转发进来的访客以英文为主，先看到中文会走。两份首行互相链接，中文读者一次点击就到）
- 注入走文件、不走平台 API：AGENTS.md 的标记块 + STATE.md，不调任何平台的记忆接口（任何 harness 都能读文件，谁也不必先支持你；多一个服务就多一个装不上的理由） `README.zh.md:45`
- 单文件 Python、仅标准库、无数据库无向量无云（装得上才有人用：release 里一个 handover 文件 chmod +x 就能跑，不需要先说服别人配环境）
- 首次接入必须一条命令：init --scan 扫两层、按证据文件认项目、跳过被上级 .handover 遮住的子目录（逐个 init 是留存分水岭——装完技能跑不起来，前面所有推广都白做） `handover:426`
- doctor 逐字比对 AGENTS.md 状态块与 events 的渲染结果，落后就 ✗（块是 render 时的快照；只读 AGENTS.md 的 harness 不会自己跑 brief，块落后等于给他们发旧状态） `handover:818`
- 本仓把自己的 .handover/events.jsonl 也提交（这个仓最好的文档就是一个活的样例：贡献者能看到真源长什么样、为什么带 why 和出处的写法；与业务仓（2610 只提交视图）有意不同）
- 事件出处里的 README.md 改指 README.zh.md（10 条，机械改名）（ref 是路径+行号，文件改名后必须跟着改，否则所有出处都指向另一份文档；这不是内容修订，是路径迁移）

## 已否决（别重新提）
- 不做对话归档、全文检索、embedding（那是另一个产品：交付的是材料不是状态，材料还得人再读一遍才能做决定） `README.zh.md:233`
- 不做平台记忆 API、不做 MCP server（注入走文件就够了：任何 harness 都能读，多一个常驻服务就多一个装不上的理由）
- README 不拿 raw.githubusercontent.com 写一键安装（本机实测 github.com 与 raw 域名都连不上（curl 000 / SSL 失败），中文读者大概率同样被挡；改指 Releases 单文件，这条别再提）
- 不做「编程工具」定位（限定成 coding agent 的记忆层，等于把自己塞进最拥挤的那条赛道；项目状态的适用面大得多）
- 不做自动摘要、不做启发式抽取当日常写入（seed 只是冷启动提示，正则抽散文必然误判；日常状态只能由 agent 干活时写） `README.zh.md:241`

## 待定
- 国内分发：要不要加 Gitee 镜像（本机访问不了 github.com，release 附件也要绕）
- GitHub topics 与 homepage 都还空着，站内分发入口没开
- README 缺 demo 动图/asciicast：状态层这个概念纯文字讲不清，首屏转化率卡在这
- 2610-voice-agent 的 AGENTS.md 状态块落后于 events，待 handover render

## 下一步
- 补 topics + homepage，录 20 秒 demo，再发 V2EX / 掘金 / HN

## 背景
- 本机已有 4 个接入项目（0000-zhuyaofeng / 2608-ai-landing-consult / 2610-voice-agent / 2612-minigame），本仓是第 5 个
<!-- handover:end -->
