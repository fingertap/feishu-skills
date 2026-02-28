#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/auth.sh"

if [[ -z "${FEISHU_APP_TOKEN:-}" ]]; then
  echo "[ERROR] FEISHU_APP_TOKEN is not set; token fetch may have failed" >&2
  exit 1
fi

# 需要用户授权的 access_token 才能获取用户信息
if [[ -z "${FEISHU_USER_ACCESS_TOKEN:-}" ]]; then
  echo "[INFO] 需要用户授权才能获取当前用户信息" >&2
  echo "" >&2
  echo "请先运行: bash ./scripts/common/get_user_token.sh" >&2
  echo "完成 OAuth 授权后再运行此脚本" >&2
  exit 1
fi

resp=$(curl -sS "https://open.feishu.cn/open-apis/authen/v1/user_info" \
  -H "Authorization: Bearer ${FEISHU_USER_ACCESS_TOKEN}"
)

code=$(jq -r '.code' <<<"$resp")
if [[ "$code" != "0" ]]; then
  echo "Fail to get user info: $resp" >&2
  exit 1
fi

# 输出用户信息
echo "=== 当前用户信息 ==="
echo "$resp" | jq -r '
  .data |
  "姓名: \(.name)",
  "open_id: \(.open_id)",
  "user_id: \(.user_id // "N/A")",
  "union_id: \(.union_id // "N/A")",
  "邮箱: \(.email // "N/A")",
  "手机: \(.mobile // "N/A")"
'

echo ""
echo "# 可以将以下内容添加到 contacts.conf:"
name=$(jq -r '.data.name' <<<"$resp")
open_id=$(jq -r '.data.open_id' <<<"$resp")
echo "${name}=${open_id}"
