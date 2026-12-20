#!/usr/bin/env sh
# SPDX-License-Identifier: MIT
# 冒烟测试：不联网、不依赖第三方库，只在临时目录里跑一遍主路径。
set -eu
M="$(cd "$(dirname "$0")/.." && pwd)/handover"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
cd "$T"

fail() { echo "✗ $1"; exit 1; }
ok() { echo "✓ $1"; }

"$M" init >/dev/null
[ -f .handover/events.jsonl ] || fail "init 没建 events.jsonl"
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
