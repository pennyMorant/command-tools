# shellcheck shell=bash
# summary: 生成临时密钥并设置好，用来从自己的电脑登录服务器
# where: any
# usage: kit ssh key [--name 名字] [--hours 24]
# usage: kit ssh key --name 名字 --permanent    不过期
# usage: 在服务器或 Mac 上运行都可以，会给出另一边要粘贴的一行

run() {
  local name="" hours="24"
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
  if [[ "$(uname -s)" == "Linux" ]]; then
    key_on_server "$name" "$hours"
  else
    key_on_mac "$name" "$hours"
  fi
}

# 生成并允许登录；私钥只交给自己的电脑，服务器上不留。
key_on_server() {
  local name="$1" hours="$2" work options="" list="${HOME}/.ssh/authorized_keys" address port
  [[ -z "$hours" ]] || options="expiry-time=\"$(date -d "+${hours} hours" +%Y%m%d%H%M)\" "
  work="$(mktemp -d)"
  ssh-keygen -q -t ed25519 -f "${work}/key" -N "" -C "kit-${name}"
  mkdir -p "${HOME}/.ssh"
  chmod 700 "${HOME}/.ssh"
  touch "$list"
  chmod 600 "$list"
  # 同名的旧密钥换成新的。
  sed -i "/ kit-${name}\$/d" "$list"
  printf '\n%s%s\n' "$options" "$(cat "${work}/key.pub")" >> "$list"
  ok "已生成并设置好${hours:+，${hours} 小时后自动失效}。"

  address="$(curl -4 -fsS --max-time 10 https://api.ipify.org || awk '{ print $3 }' <<< "${SSH_CONNECTION:-}")"
  port="$(awk '{ print $4 }' <<< "${SSH_CONNECTION:-}")"
  note ""
  note "在 Mac 的终端里粘贴下面这一行，把密钥存到 Mac："
  note ""
  note "mkdir -p ~/.ssh && (umask 077; echo $(base64 -w 0 "${work}/key") | base64 -d > ~/.ssh/kit_${name}) && chmod 600 ~/.ssh/kit_${name} && echo 密钥已保存"
  note ""
  note "然后这样登录："
  note "ssh -i ~/.ssh/kit_${name} -p ${port:-22} $(id -un)@${address:-服务器IP}"
  note ""
  warn "上面那一长行里有私钥，等于密码：不要发给别人，不要贴到聊天里，也不要拍照。"
  rm -rf "$work"
}

key_on_mac() {
  local name="$1" hours="$2" key="${HOME}/.ssh/kit_$1" public expiry=""
  if [[ -f "$key" ]]; then
    note "用已有的密钥：${key}"
  else
    mkdir -p "${HOME}/.ssh"
    chmod 700 "${HOME}/.ssh"
    ssh-keygen -q -t ed25519 -f "$key" -N "" -C "kit-${name}"
    ok "已生成：${key}"
  fi
  # 注释由这里写，删除时靠它找到这一行。从私钥取公钥：在服务器上生成的
  # 密钥没有 .pub 文件。
  public="$(ssh-keygen -y -f "$key" | awk '{ print $1, $2 }') kit-${name}"
  # 过期时间由服务器自己算，按它的时区。
  [[ -z "$hours" ]] || expiry="expiry-time=\\\"\$(date -d '+${hours} hours' +%Y%m%d%H%M)\\\" "

  to_clipboard "mkdir -p ~/.ssh && chmod 700 ~/.ssh && touch ~/.ssh/authorized_keys && sed -i '/ kit-${name}\$/d' ~/.ssh/authorized_keys && printf '\\n%s\\n' \"${expiry}${public}\" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys && echo 密钥已设置"
  ok "已复制。用 SSH 软件登录服务器，粘贴，按回车。"
  [[ -z "$hours" ]] || note "${hours} 小时后自动失效。"
  note "之后这样连接：ssh -i ${key} 登录名@服务器IP"
  note "私钥 ${key} 不要发给任何人。"
}
