# shellcheck shell=bash
# summary: 安装 MBC WalkWith 的后端、网站和管理后台
# where: server
# usage: kit copy mbc install [--domain example.org] [--email you@example.org]
# usage: 先运行 kit copy mbc settings 填好存储信息

run() {
  local domain="" email="" file="${HOME}/settings" script
  while (($#)); do
    case "$1" in
      --domain) domain="$(option_value "$@")"; shift 2 ;;
      --email) email="$(option_value "$@")"; shift 2 ;;
      *) die "不认识的选项：$1" ;;
    esac
  done
  [[ -f "$file" ]] || die "没有 ${file}。先运行 kit copy mbc settings。"
  [[ -n "$domain" ]] || domain="$(ask "网站域名，例如 example.org")"
  [[ -n "$email" ]] || email="$(ask "管理员邮箱")"
  confirm "在这台服务器上安装 ${domain}？"
  # 先下载完再运行，断线时不会只跑一半。
  script="$(mktemp)"
  curl -fsSL -o "$script" \
    https://github.com/pennyMorant/mbc_walkwith/releases/latest/download/install.sh \
    || die "没有下载到安装脚本。"
  as_root bash "$script" --domain "$domain" --email "$email" --settings "$file" < /dev/null
  rm -f "$script"
}
