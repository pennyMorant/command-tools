# shellcheck shell=bash
# summary: 查看服务器的系统、资源、端口和域名指向，不做改动
# where: server
# usage: kit server check [--domain example.org]

# 每行是“端口 程序”，只列对外或本机正在使用的 TCP 端口。
used_ports() {
  as_root ss -Hltnp | awk '{
    port = $4
    sub(/.*:/, "", port)
    program = "?"
    if (match($0, /\(\("[^"]*"/)) program = substr($0, RSTART + 3, RLENGTH - 4)
    print port, program
  }' | sort -u | sort -n
}

run() {
  local domain="" port program address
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
  note "正在使用的端口："
  used_ports | while read -r port program; do
    printf '  %-6s %s\n' "$port" "$program"
  done
  if [[ -n "$domain" ]]; then
    address="$(getent ahostsv4 "$domain" | awk 'NR == 1 { print $1 }' || true)"
    note "${domain} 指向：${address:-没有设置}"
    note "这台服务器：$(curl -4 -fsS --max-time 10 https://api.ipify.org || printf '没有查到')"
  fi
}
