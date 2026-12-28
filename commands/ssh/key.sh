# shellcheck shell=bash
# summary: 生成临时密钥，并把服务器上要粘贴的命令放进剪贴板
# where: mac
# usage: kit ssh key [--name 名字] [--hours 24]
# usage: kit ssh key --name 名字 --permanent    不过期

run() {
  local name="" hours="24" key public expiry=""
  while (($#)); do
    case "$1" in
      --name) name="$(option_value "$@")"; shift 2 ;;
      --hours) hours="$(option_value "$@")"; shift 2 ;;
      --permanent) hours=""; shift ;;
      *) die "不认识的选项：$1" ;;
    esac
  done
  [[ -n "$name" ]] || name="$(ask "给这把密钥起个名字，例如 church" "temp")"
  [[ "$name" =~ ^[a-z0-9_]+$ ]] || die "名字只用小写字母、数字和下划线。"
  [[ -z "$hours" || "$hours" =~ ^[1-9][0-9]{0,4}$ ]] || die "--hours 要是数字。"

  key="${HOME}/.ssh/kit_${name}"
  if [[ -f "$key" ]]; then
    note "用已有的密钥：${key}"
  else
    mkdir -p "${HOME}/.ssh"
    chmod 700 "${HOME}/.ssh"
    ssh-keygen -q -t ed25519 -f "$key" -N "" -C "kit-${name}"
    ok "已生成：${key}"
  fi
  # 注释由这里写，删除时靠它找到这一行。
  public="$(awk '{ print $1, $2 }' "${key}.pub") kit-${name}"
  # 过期时间由服务器自己算，按它的时区。
  [[ -z "$hours" ]] || expiry="expiry-time=\\\"\$(date -d '+${hours} hours' +%Y%m%d%H%M)\\\" "

  to_clipboard "mkdir -p ~/.ssh && chmod 700 ~/.ssh && touch ~/.ssh/authorized_keys && sed -i '/ kit-${name}\$/d' ~/.ssh/authorized_keys && printf '\\n%s\\n' \"${expiry}${public}\" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys && echo 密钥已设置"
  ok "已复制。用 SSH 软件登录服务器，粘贴，按回车。"
  [[ -z "$hours" ]] || note "${hours} 小时后自动失效。"
  note "之后这样连接：ssh -i ${key} 登录名@服务器IP"
  note "私钥 ${key} 不要发给任何人。"
}
