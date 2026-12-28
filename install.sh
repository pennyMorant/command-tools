#!/usr/bin/env bash
# 让 kit 在任何目录都能用：放一个链接，root 放在 /usr/local/bin，其他人放在
# ~/.local/bin。
# 在仓库里运行时用这个仓库；用 curl 运行时先把仓库下载到 ~/.command-tools。
set -euo pipefail

repository="https://github.com/pennyMorant/command-tools.git"
bin="${HOME}/.local/bin"
[[ "$(id -u)" -ne 0 ]] || bin="/usr/local/bin"

die() {
  echo "错误：$*" >&2
  exit 1
}

install_git() {
  [[ "$(id -u)" -eq 0 ]] && command -v apt-get > /dev/null \
    || die "需要先安装 git，例如：sudo apt-get install -y git"
  echo "正在安装 git……"
  apt-get update -qq < /dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git ca-certificates < /dev/null > /dev/null
}

# 放在函数里，下载中断时不会只运行一半。
main() {
  local source="${BASH_SOURCE[0]:-}" root="" profile
  [[ -z "$source" ]] || root="$(cd "$(dirname "$source")" && pwd)"
  if [[ -z "$root" || ! -f "${root}/kit" ]]; then
    root="${HOME}/.command-tools"
    command -v git > /dev/null || install_git
    if [[ -d "${root}/.git" ]]; then
      git -C "$root" pull -q --ff-only
    else
      [[ ! -e "$root" ]] || die "${root} 已经有别的内容。"
      git clone -q "$repository" "$root"
    fi
  fi

  mkdir -p "$bin"
  [[ ! -e "${bin}/kit" || -L "${bin}/kit" ]] || die "${bin}/kit 已经是别的程序。"
  ln -sfn "${root}/kit" "${bin}/kit"
  echo "✓ 已安装：${root}"
  case ":${PATH}:" in
    *":${bin}:"*) echo "运行 kit 打开菜单。" ;;
    *)
      profile=".bashrc"
      [[ "${SHELL:-}" != */zsh ]] || profile=".zshrc"
      echo "再运行这一行，然后重新打开终端："
      echo "echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/${profile}"
      ;;
  esac
}

main
