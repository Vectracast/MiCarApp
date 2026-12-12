#!/bin/zsh
set -e
LAB_ROOT="$(cd -- "$(dirname -- "$0")" && pwd)"
if ! command -v node >/dev/null 2>&1; then
  if [[ -f "$HOME/.nvm/nvm.sh" ]]; then
    source "$HOME/.nvm/nvm.sh"
  fi
fi
if ! command -v node >/dev/null 2>&1; then
  print "请先安装 Node.js 22 或以上版本，然后重新打开。"
  read -r "?按回车退出…"
  exit 1
fi
cd -- "$LAB_ROOT/nodejs"
if [[ ! -d node_modules/protobufjs ]]; then
  print "正在安装运行依赖；首次运行需要互联网，安装完成后可离线使用。"
  npm ci
fi
node lab/server.js --open
