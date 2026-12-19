#!/usr/bin/env sh
# SPDX-License-Identifier: MIT
# 把 handover 软链到 PATH 里的目录。用法：./install.sh [目标目录]
set -eu
here=$(cd "$(dirname "$0")" && pwd)
target=${1:-"$HOME/.local/bin"}
mkdir -p "$target"
ln -sf "$here/handover" "$target/handover"
echo "已链接 $target/handover -> $here/handover"
case ":$PATH:" in
  *":$target:"*) ;;
  *) echo "注意：$target 不在 PATH 里，需要自己加一下" ;;
esac
echo "试试：handover --version"
