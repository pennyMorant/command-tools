# shellcheck shell=bash
# summary: 收回一把密钥：删掉本机的，并复制服务器上要粘贴的删除命令
# where: mac
# usage: kit ssh revoke [--name 名字]

run() {
  local name="" key
  while (($#)); do
    case "$1" in
      --name) name="$(option_value "$@")"; shift 2 ;;
      *) die "不认识的选项：$1" ;;
    esac
  done
  [[ -n "$name" ]] || name="$(ask "密钥的名字" "temp")"
  [[ "$name" =~ ^[a-z0-9_]+$ ]] || die "名字只用小写字母、数字和下划线。"
  key="${HOME}/.ssh/kit_${name}"
  if [[ -f "$key" ]]; then
    confirm "删除 ${key}？"
    rm -f "$key" "${key}.pub"
    ok "本机的密钥已删除。"
  fi
  to_clipboard "sed -i '/ kit-${name}\$/d' ~/.ssh/authorized_keys && echo 密钥已收回"
  ok "已复制。到服务器上粘贴，按回车。"
}
