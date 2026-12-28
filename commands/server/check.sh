# shellcheck shell=bash
# summary: 查看服务器的系统、资源和端口，不做改动
# where: server
# usage: kit server check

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
  local port program
  (($# == 0)) || die "不认识的选项：$1"
  note "系统：$(. /etc/os-release && printf '%s' "$PRETTY_NAME")，$(uname -m)"
  note "登录名：$(id -un)"
  note "内存：$(free -h | awk '/^Mem:/ { print $2 "，可用 " $7 }')"
  note "硬盘：$(df -h / | awk 'NR == 2 { print $2 "，可用 " $4 }')"
  note "正在使用的端口："
  used_ports | while read -r port program; do
    printf '  %-6s %s\n' "$port" "$program"
  done
}
