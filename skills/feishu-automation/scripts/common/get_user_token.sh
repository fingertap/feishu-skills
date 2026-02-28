#!/usr/bin/env bash

# 获取用户授权 Token
# Usage: ./get_user_token.sh [code]
#
# 步骤：
# 1. 不带参数运行，获取授权链接
# 2. 在浏览器中打开链接并授权
# 3. 复制授权后 URL 中的 code 参数
# 4. 带 code 参数运行此脚本获取 token

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../../.env"

if [[ -z "${FEISHU_APP_ID:-}" ]]; then
  echo "[ERROR] FEISHU_APP_ID is not set" >&2
  exit 1
fi

REDIRECT_URI="${FEISHU_REDIRECT_URI:-https://example.com/callback}"

if [[ $# -lt 1 ]]; then
  # 生成授权链接
  AUTH_URL="https://open.feishu.cn/open-apis/authen/v1/authorize?app_id=${FEISHU_APP_ID}&redirect_uri=${REDIRECT_URI}&scope=task:task:read%20task:task:write&state=feishu_auth"

  echo "=========================================="
  echo "飞书用户授权流程"
  echo "=========================================="
  echo ""
  echo "1. 请在浏览器中打开以下链接："
  echo ""
  echo "$AUTH_URL"
  echo ""
  echo "2. 登录并授权应用"
  echo ""
  echo "3. 授权后会跳转到类似这样的 URL："
  echo "   ${REDIRECT_URI}?code=xxxxx&state=feishu_auth"
  echo ""
  echo "4. 复制 URL 中的 code 参数，运行："
  echo "   bash $0 <code>"
  echo ""
  echo "=========================================="
  exit 0
fi

CODE="$1"

# 先获取 tenant token
TENANT_RESP=$(curl -sS -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
  -H "Content-Type: application/json" \
  -d "$(jq -cn --arg id "$FEISHU_APP_ID" --arg secret "$FEISHU_APP_SECRET" '{app_id: $id, app_secret: $secret}')"
)

TENANT_TOKEN=$(jq -r '.tenant_access_token' <<<"$TENANT_RESP")
if [[ -z "$TENANT_TOKEN" || "$TENANT_TOKEN" == "null" ]]; then
  echo "[ERROR] Failed to get tenant token: $TENANT_RESP" >&2
  exit 1
fi

# 用 code 换取 user access token
USER_RESP=$(curl -sS -X POST "https://open.feishu.cn/open-apis/authen/v1/oidc/access_token" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TENANT_TOKEN}" \
  -d "$(jq -cn --arg code "$CODE" '{grant_type: "authorization_code", code: $code}')"
)

CODE_RESULT=$(jq -r '.code' <<<"$USER_RESP")
if [[ "$CODE_RESULT" != "0" ]]; then
  echo "[ERROR] Failed to get user token: $USER_RESP" >&2
  exit 1
fi

ACCESS_TOKEN=$(jq -r '.data.access_token' <<<"$USER_RESP")
REFRESH_TOKEN=$(jq -r '.data.refresh_token' <<<"$USER_RESP")
EXPIRES_IN=$(jq -r '.data.expires_in' <<<"$USER_RESP")
REFRESH_EXPIRES_IN=$(jq -r '.data.refresh_expires_in' <<<"$USER_RESP")

echo ""
echo "=========================================="
echo "授权成功！"
echo "=========================================="
echo ""
echo "请将以下内容添加到 .env 文件："
echo ""
echo "FEISHU_USER_ACCESS_TOKEN=${ACCESS_TOKEN}"
echo "FEISHU_USER_REFRESH_TOKEN=${REFRESH_TOKEN}"
echo ""
echo "Token 有效期: ${EXPIRES_IN} 秒"
echo "Refresh Token 有效期: ${REFRESH_EXPIRES_IN} 秒"
echo ""
echo "=========================================="
