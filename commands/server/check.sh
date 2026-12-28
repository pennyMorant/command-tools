# shellcheck shell=bash
# summary: 查看服务器的系统、资源、端口和域名指向，不做改动
# where: server
# usage: kit copy server check [--domain example.org]

port_user() {
  local found
  found="$(as_root ss -Hltnp "sport = :$1" | sed -n 's/.*users:(("\([^"]*\)".*/\1/p' | sort -u | paste -sd ' ' -)"
  printf '%s' "${found:-空闲}"
}

run() {
  local domain="" port address
  while (($#)); do
    case "$1" in
      --domain) domain="$(option_value "$@")"; shift 2 ;;
      *) die "不认识的选项：$1" ;;
    esac
  done
  note "系统：$(. /etc/os-release && printf '%s' "$PRETTY_NAME")，$(uname -m)"
  note "登录名：$(id -un)"
  note "内存：$(free -h | awk '/^Mem:/ { print $2 "，可用 " $7 }')"
  note "硬盘：$(df -h / | awk 'NR == 2 { print $2 "，可用 " $4 }')"
  for port in 80 443 3020; do
    note "端口 ${port}：$(port_user "$port")"
  done
  for port in nginx apache2 caddy docker postgresql; do
    ! systemctl is-active --quiet "$port" 2> /dev/null || note "正在运行：${port}"
  done
  [[ ! -d /opt/mbc_walkwith ]] || note "已经装有 MBC WalkWith"
  if [[ -n "$domain" ]]; then
    address="$(getent ahostsv4 "$domain" | awk 'NR == 1 { print $1 }' || true)"
    note "${domain} 指向：${address:-没有设置}"
    note "这台服务器：$(curl -4 -fsS --max-time 10 https://api.ipify.org || printf '没有查到')"
  fi
}
