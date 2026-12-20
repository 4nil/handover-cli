#!/usr/bin/env sh
# SPDX-License-Identifier: MIT
# 冒烟测试：不联网、不依赖第三方库，只在临时目录里跑一遍主路径。
set -eu
M="$(cd "$(dirname "$0")/.." && pwd)/handover"
T=$(mktemp -d)
trap 'cd /; rm -rf "$T"' EXIT
cd "$T"

fail() { echo "✗ $1"; exit 1; }
ok() { echo "✓ $1"; }

"$M" init >/dev/null
[ -f .handover/events.jsonl ] || fail "init 没建 events.jsonl"
[ ! -f AGENTS.md.bak ] || fail "刚新建的 AGENTS.md 不该生成 .bak"
ok "init"

"$M" add goal "样例目标" --no-render >/dev/null
"$M" add decision "定盘星决策" --why "被裁掉会让下一个人做错事" --pin --no-render >/dev/null
"$M" add open "悬着的事" --no-render >/dev/null
"$M" add open "过期的事" --no-render >/dev/null
"$M" add next "下一步" --no-render >/dev/null
[ "$(wc -l < .handover/events.jsonl)" -eq 5 ] || fail "add 条数不对"
ok "add ×5"

# 时间戳带时刻
grep -q '"ts": "[0-9]\{4\}-[0-9][0-9]-[0-9][0-9]T' .handover/events.jsonl || fail "ts 没带时刻"
ok "ts 带时刻"

"$M" render >/dev/null
grep -q "定盘星决策" STATE.md || fail "STATE.md 里没有 pin 决策"
grep -q "不参与" STATE.md && fail "不该出现的内容出现了"
ok "render"

"$M" brief | grep -q "样例目标" || fail "brief 缺目标"
ok "brief"

"$M" supersede q-$(date +%Y%m%d)-02 --why "测试作废" >/dev/null
"$M" brief | grep -q "过期的事" && fail "被作废的条目还出现在 brief"
ok "supersede"

"$M" add stage "阶段一" --area alpha --no-render >/dev/null
"$M" render >/dev/null
grep -q "在产：alpha" STATE.md || fail "area 没渲染"
ok "area"

"$M" doctor | grep -q "自检通过" || fail "doctor 没通过"
ok "doctor"

# doctor：AGENTS.md 块是 render 时的快照，落后必须报出来（只读 AGENTS.md 的 harness 会读旧状态）
"$M" add next "又加一条不 render" --no-render >/dev/null
"$M" doctor | grep -q "落后于 events" || fail "doctor 没报 AGENTS.md 块落后"
"$M" render >/dev/null
"$M" doctor | grep -q "自检通过" || fail "render 后 doctor 仍未通过"
ok "doctor 查快照落后"

# 未接入的 git 仓库：提示 init 当前目录，而不是只列别的项目
# （必须放在任何 .handover 之外，否则 find_project 会向上解析到父级）
L=$(mktemp -d)
trap 'cd /; rm -rf "$T" "$L"' EXIT
mkdir -p "$L/lone/.git"
(cd "$L/lone" && "$M" where 2>&1 | grep -q "handover init") || fail "git 仓库未接入时没提示 init"
(cd "$L/lone" && "$M" where 2>&1 | grep -q "这是个 git 仓库") || fail "git 仓库未接入时识别不出是 git 仓库"
[ ! -d "$L/lone/.handover" ] || fail "只提示不该真的建"
ok "未接入 git 仓库提示 init"

# init --dry-run：不写盘
(cd "$L/lone" && "$M" init --dry-run >/dev/null)
[ ! -d "$L/lone/.handover" ] || fail "init --dry-run 写盘了"
ok "init --dry-run"

# 已有 AGENTS.md（用户自己的内容）：首次插块要留备份，且不能丢原文
mkdir -p "$L/hasagents" && printf '# 我自己的约定\n\n- 别覆盖这行\n' > "$L/hasagents/AGENTS.md"
(cd "$L/hasagents" && "$M" init >/dev/null)
[ -f "$L/hasagents/AGENTS.md.bak" ] || fail "已有 AGENTS.md 时没留 .bak"
grep -q "别覆盖这行" "$L/hasagents/AGENTS.md" || fail "init 把 AGENTS.md 原有内容弄丢了"
ok "已有 AGENTS.md 备份"

# init --scan：先列候选，--yes 才建，重跑要跳过已接入，跳过 node_modules
mkdir -p adopt/alpha/.git adopt/beta adopt/gamma/sub adopt/junk/node_modules/pkg
touch adopt/beta/README.md adopt/gamma/sub/README.md adopt/junk/node_modules/pkg/README.md
"$M" init --scan adopt | grep -q "alpha" || fail "scan 没列出 alpha"
[ ! -d adopt/alpha/.handover ] || fail "scan 没 --yes 就建了目录"
"$M" init --scan adopt --yes --dry-run >/dev/null
[ ! -d adopt/alpha/.handover ] || fail "--dry-run 配 --yes 也写盘了"
"$M" init --scan adopt --yes >/dev/null
[ -d adopt/alpha/.handover ] || fail "scan --yes 没接入 alpha"
[ -d adopt/gamma/sub/.handover ] || fail "scan 没认到第二层的项目"
[ ! -d adopt/junk/node_modules/.handover ] || fail "scan 进了 node_modules"
"$M" init --scan adopt | grep -q "候选 0 个" || fail "scan 重跑没跳过已接入"
ok "init --scan"

# init --scan：base 自己已接入时，子目录不自动建（该用 --area，要独立得显式 init）
mkdir -p covered/kid && touch covered/kid/README.md
"$M" init covered >/dev/null
"$M" init --scan covered | grep -q "被上级遮住" || fail "scan 没报被上级遮住"
[ ! -d covered/kid/.handover ] || fail "被上级遮住的子目录不该建"
ok "init --scan 遮挡"

"$M" skill print | grep -q "^name: handover" || fail "skill print 不对"
ok "skill print"

# migrate：旧 .memo/ 迁到 .handover/
mkdir -p legacy && cd legacy
"$M" init >/dev/null
mv .handover .memo
printf '# AGENTS.md\n\n<!-- memo:begin -->\n旧内容\n<!-- memo:end -->\n' > AGENTS.md
"$M" migrate >/dev/null
[ -d .handover ] && [ ! -d .memo ] || fail "migrate 没搬目录"
grep -q "handover:begin" AGENTS.md || fail "migrate 没重写标记"
ok "migrate"

# where：解析当前项目
"$M" where | grep -q "项目根" || fail "where 没解析到项目"
ok "where"

# -C：从别处指定项目
(cd / && "$M" brief -C "$T" | grep -q "样例目标") || fail "-C 指定项目失败"
ok "-C 指定项目"

# overview：只列一行/项目，不拼全文
export HANDOVER_PROJECTS="$T/scan"
mkdir -p "$T/scan/p-one" "$T/scan/p-two"
(cd "$T/scan/p-one" && "$M" init >/dev/null && "$M" add stage "一阶段" --no-render >/dev/null)
(cd "$T/scan/p-two" && "$M" init >/dev/null && "$M" add next "二下一步" --no-render >/dev/null)
"$M" overview | grep -q "p-one" || fail "overview 没列 p-one"
"$M" overview | grep -q "p-two" || fail "overview 没列 p-two"
[ "$("$M" overview | wc -l)" -le 4 ] || fail "overview 行数过多（拼了全文）"
ok "overview"

# harness 支持表
"$M" harness | grep -q "claude" || fail "harness 表里没有 claude"
ok "harness"

# link：写锚点且幂等
"$M" link claude gemini cursor >/dev/null
grep -q "handover:pointer:begin" CLAUDE.md || fail "link 没写 CLAUDE.md"
grep -q "alwaysApply: true" .cursor/rules/handover.mdc || fail "cursor mdc 缺 frontmatter"
"$M" link claude gemini cursor >/dev/null
[ "$(grep -c 'handover:pointer:begin' CLAUDE.md)" -eq 1 ] || fail "link 不幂等"
ok "link 幂等"

echo "全部通过"
