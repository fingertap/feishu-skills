#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/auth.sh"

echo "Status: OK"
echo "  Token type: ${FEISHU_USER_ACCESS_TOKEN:+user_access_token}${FEISHU_USER_ACCESS_TOKEN:-tenant_access_token}"
echo "  Token acquired: $(date -d @${FEISHU_APP_TOKEN_CREATE_TIME:-0} '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r ${FEISHU_APP_TOKEN_CREATE_TIME:-0} '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo 'unknown')"
if [[ -n "${FEISHU_PROXY_SERVER:-}" ]]; then
  echo "  Proxy: ${FEISHU_PROXY_SERVER}"
else
  echo "  Proxy: not configured"
fi
