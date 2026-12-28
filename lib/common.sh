# shellcheck shell=bash
# 每个命令都能用的小工具。kit copy 会把这个文件一起带到服务器上，所以只放
# 不依赖其他文件的函数。

ok() { printf '✓ %s\n' "$*"; }
note() { printf '%s\n' "$*"; }
warn() { printf '注意：%s\n' "$*" >&2; }
die() {
  printf '错误：%s\n' "$*" >&2
  exit 1
}

has_terminal() { { : < /dev/tty; } 2> /dev/null; }
has() { command -v "$1" > /dev/null 2>&1; }

# ask 问题 [默认值]：打印回答。没有默认值时会一直问到有内容。
ask() {
  local answer=""
  has_terminal || {
    [[ -n "${2:-}" ]] || die "缺少：$1"
    printf '%s' "$2"
    return
  }
  while [[ -z "$answer" ]]; do
    read -r -p "$1${2:+ [$2]}: " answer < /dev/tty 2> /dev/tty || die "已取消。"
    answer="${answer:-${2:-}}"
  done
  printf '%s' "$answer"
}

# ask_secret 问题：输入时不显示。
ask_secret() {
  local answer=""
  has_terminal || die "缺少：$1"
  while [[ -z "$answer" ]]; do
    read -r -s -p "$1（输入时不显示）: " answer < /dev/tty 2> /dev/tty || die "已取消。"
    printf '\n' > /dev/tty
  done
  printf '%s' "$answer"
}

# confirm 问题：回答 y 才继续。
confirm() { [[ "$(ask "$1 (y/n)" "n")" == [yY]* ]] || die "已取消，没有改动。"; }

# option_value "$@"：选项后面的值，例如 name="$(option_value "$@")"; shift 2
option_value() {
  (($# >= 2)) && [[ -n "$2" ]] || die "$1 后面要有内容。"
  printf '%s' "$2"
}

# as_root 命令...：不是 root 时用 sudo。
as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then "$@"; else sudo "$@"; fi
}

to_clipboard() {
  if has pbcopy; then
    printf '%s' "$1" | pbcopy
  elif has wl-copy; then
    printf '%s' "$1" | wl-copy
  elif has xclip; then
    printf '%s' "$1" | xclip -selection clipboard
  else
    printf '%s\n' "$1"
    warn "没有找到剪贴板，请复制上面这一行。"
  fi
}
