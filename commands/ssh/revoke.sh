# shellcheck shell=bash
# summary: 收回一把密钥，让它不能再登录
# where: any
# usage: kit ssh revoke [--name 名字]
# usage: 在服务器上运行会直接收回；在 Mac 上运行会删掉 Mac 上的，并复制服务器要粘贴的一行

run() {
  local name="" key list="${HOME}/.ssh/authorized_keys"
  while (($#)); do
    case "$1" in
      --name) name="$(option_value "$@")"; shift 2 ;;
      *) die "不认识的选项：$1" ;;
    esac
  done
  [[ -n "$name" ]] || name="$(ask "密钥的名字" "temp")"
  [[ "$name" =~ ^[a-z0-9_]+$ ]] || die "名字只用小写字母、数字和下划线。"
  if [[ "$(uname -s)" == "Linux" ]]; then
    grep -qs " kit-${name}\$" "$list" || die "这台服务器上没有叫 ${name} 的密钥。"
    sed -i "/ kit-${name}\$/d" "$list"
    ok "已收回，${name} 不能再登录。"
    return
  fi
  key="${HOME}/.ssh/kit_${name}"
  if [[ -f "$key" ]]; then
    confirm "删除 ${key}？"
    rm -f "$key" "${key}.pub"
    ok "本机的密钥已删除。"
  fi
  to_clipboard "sed -i '/ kit-${name}\$/d' ~/.ssh/authorized_keys && echo 密钥已收回"
  ok "已复制。到服务器上粘贴，按回车。"
}
