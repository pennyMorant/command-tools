# shellcheck shell=bash
# summary: 逐项填写 MBC WalkWith 的存储（R2）信息，存成安装用的文件
# where: server
# usage: kit copy mbc settings

run() {
  local file="${HOME}/settings" endpoint public_bucket private_bucket id secret address
  (($# == 0)) || die "不认识的选项：$1"
  [[ ! -f "$file" ]] || confirm "${file} 已经有了，重新填写？"
  endpoint="$(ask "R2 地址，https://账户ID.r2.cloudflarestorage.com")" || exit 1
  public_bucket="$(ask "公开存储桶的名字")" || exit 1
  private_bucket="$(ask "私有存储桶的名字")" || exit 1
  id="$(ask "访问密钥 ID")" || exit 1
  secret="$(ask_secret "机密访问密钥")" || exit 1
  address="$(ask "公开桶的访问地址，https:// 开头")" || exit 1
  [[ "$endpoint" == https://* && "$address" == https://* ]] || die "两个地址都要以 https:// 开头。"
  [[ "$public_bucket" != "$private_bucket" ]] || die "公开和私有要用两个不同的存储桶。"
  (
    umask 077
    cat > "${file}.new" <<TEXT
S3_ENDPOINT=${endpoint}
S3_BUCKET=${public_bucket}
S3_PRIVATE_BUCKET=${private_bucket}
S3_ACCESS_KEY_ID=${id}
S3_SECRET_ACCESS_KEY=${secret}
MEDIA_PUBLIC_BASE_URL=${address}
TEXT
  )
  mv "${file}.new" "$file"
  ok "已保存到 ${file}，只有 $(id -un) 能读。"
}
