#!/usr/bin/env bash
# 让 kit 在任何目录都能用：在 ~/.local/bin 里放一个链接。
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bin="${HOME}/.local/bin"
mkdir -p "$bin"
if [[ -e "${bin}/kit" && ! -L "${bin}/kit" ]]; then
  echo "错误：${bin}/kit 已经是别的程序。" >&2
  exit 1
fi
ln -sfn "${root}/kit" "${bin}/kit"
echo "✓ 已安装：${bin}/kit"
case ":${PATH}:" in
  *":${bin}:"*) ;;
  *) echo "再运行这一行，然后重新打开终端：echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.zshrc" ;;
esac
