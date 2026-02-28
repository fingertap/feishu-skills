#!/usr/bin/env bash

# 获取任务清单列表
# Usage: ./list_tasklists.sh [page_size] [page_token]
# 注意：此 API 需要 user_access_token，系统会自动通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

page_size="${1:-50}"
page_token="${2:-}"

params=$(jq -cn \
  --arg page_size "$page_size" \
  --arg page_token "$page_token" \
  '{page_size: $page_size} + (if $page_token != "" then {page_token: $page_token} else {} end)'
)

resp=$(feishu_api GET "/task/v2/tasklists" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
  echo "Fail to list tasklists: $resp" >&2
  exit 1
fi

echo "$resp"
