#!/usr/bin/env bash
# 在临时文件夹里试每个部分，不动真正的 ~/.ssh 和剪贴板。用法：tests/run.sh
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp -R "${root}/kit" "${root}/lib" "${root}/commands" "$work/"
mkdir -p "${work}/home" "${work}/bin"
printf '#!/bin/sh\ncat > "%s/clipboard"\n' "$work" > "${work}/bin/pbcopy"
chmod +x "${work}/bin/pbcopy"
export HOME="${work}/home" PATH="${work}/bin:${PATH}"
kit="${work}/kit"

fail() { echo "没有通过：$*" >&2; exit 1; }
refused() { if "$@" > "${work}/output" 2>&1; then fail "应该拒绝：$*"; fi; }

# 每个命令文件都写全了，语法也对。
for file in "$root"/kit "$root"/lib/*.sh "$root"/commands/*/*.sh; do bash -n "$file"; done
for file in "$root"/commands/*/*.sh; do
  for key in summary where usage; do
    grep -q "^# ${key}: ." <<< "$(sed -n '1,/^[^#]/p' "$file")" || fail "${file} 缺少 # ${key}:"
  done
  grep -qxE 'server|mac|any' <<< "$(sed -n 's/^# where: *//p' "$file")" || fail "${file} 的 where 不对"
  grep -q '^run() {' "$file" || fail "${file} 没有 run"
  name="$(basename "$(dirname "$file")") $(basename "$file" .sh)"
  grep -qE "^\\| \`kit ${name}\`" "${root}/README.md" || fail "README 的命令目录里没有 ${name}"
done

[[ "$("$kit" help)" == *revoke* ]] || fail "帮助里没有列出命令"
refused "$kit" ssh nothing
refused "$kit" ../lib common

# 新命令不用登记就能用，打包后也能带着选项运行。
"$kit" new demo hello > /dev/null
refused "$kit" new demo hello
[[ "$("$kit" help)" == *demo* ]] || fail "新命令没有列出来"
[[ "$("$kit" demo hello --name "小 明")" == *"你好，小 明"* ]] || fail "新命令不能运行"
"$kit" copy demo hello --name "it's \$HOME" > /dev/null
[[ "$(wc -l < "${work}/clipboard")" -eq 0 ]] || fail "打包后不是一行"
[[ "$(bash "${work}/clipboard")" == *"你好，it's \$HOME"* ]] || fail "打包后运行不对"
ln -s "$kit" "${work}/bin/kit"
[[ "$(kit demo hello --name 链接)" == *链接* ]] || fail "通过链接不能运行"

if [[ "$(uname -s)" == "Darwin" ]]; then
  "$kit" ssh key --name test --hours 3 > /dev/null
  [[ "$(cat "${work}/clipboard")" == *"+3 hours"*" kit-test\""* ]] || fail "密钥命令不对"
  [[ "$(stat -f '%Lp' "${HOME}/.ssh/kit_test")" == 600 ]] || fail "私钥的权限不对"
  refused grep -q "PRIVATE KEY" "${work}/clipboard"
  before="$(cat "${HOME}/.ssh/kit_test")"
  "$kit" ssh key --name test --permanent > /dev/null
  [[ "$(cat "${HOME}/.ssh/kit_test")" == "$before" ]] || fail "覆盖了已有的密钥"
  refused grep -q expiry-time "${work}/clipboard"
  refused "$kit" ssh key --name "a;b"
  refused "$kit" ssh key --name
  refused "$kit" server check
else
  # 服务器上生成的密钥：给 Mac 的那一行存下来的，就是允许登录的那一把。
  "$kit" ssh key --name test --hours 3 > "${work}/said"
  list="${HOME}/.ssh/authorized_keys"
  grep -q '^expiry-time="[0-9]*" ssh-ed25519 .* kit-test$' "$list" || fail "没有允许登录"
  [[ ! -e "${HOME}/.ssh/kit_test" ]] || fail "私钥留在了服务器上"
  bash -c "$(grep 'base64 -d' "${work}/said")" > /dev/null
  [[ "$(cat "$list")" == *"$(ssh-keygen -y -f "${HOME}/.ssh/kit_test" | awk '{ print $2 }')"* ]] \
    || fail "两边不是同一把密钥"
  "$kit" ssh key --name test > /dev/null
  [[ "$(grep -c kit-test "$list")" -eq 1 ]] || fail "旧的同名密钥还在"
  "$kit" ssh revoke --name test > /dev/null
  refused grep -q kit-test "$list"
  refused "$kit" ssh revoke --name test
fi

# 在仓库里安装，用的就是这个仓库；不盖掉别的程序。root 会装到真正的
# /usr/local/bin，所以不试。
if [[ "$(id -u)" -ne 0 ]]; then
  cp "${root}/install.sh" "$work/"
  "${work}/install.sh" > /dev/null
  [[ "$(readlink "${HOME}/.local/bin/kit")" == */kit ]] || fail "没有装好"
  rm "${HOME}/.local/bin/kit" && touch "${HOME}/.local/bin/kit"
  refused "${work}/install.sh"
fi
echo "全部通过"
