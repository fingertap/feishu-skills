#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

# Optional: filter by user_id_type (default: open_id)
USER_ID_TYPE="${FEISHU_USER_ID_TYPE:-open_id}"

# Optional: page_size (default: 20, max: 100)
PAGE_SIZE="${FEISHU_PAGE_SIZE:-100}"

params=$(jq -cn \
  --arg user_id_type "$USER_ID_TYPE" \
  --arg page_size "$PAGE_SIZE" \
  --arg page_token "${FEISHU_PAGE_TOKEN:-}" \
  '{user_id_type: $user_id_type, page_size: $page_size}
  + (if ($page_token | length) > 0 then {page_token: $page_token} else {} end)'
)

resp=$(feishu_api GET "/im/v1/chats" "$params")

code=$(jq -r '.code' <<<"$resp")
if [[ "$code" != "0" ]]; then
  echo "Fail to list chats: $resp" >&2
  exit 1
fi

# Output formatted chat list
echo "$resp" | jq -r '
  .data.items[] |
  "[\(.chat_mode // "group")] \(.name) | chat_id: \(.chat_id)" +
  (if .chat_tag then " | tag: \(.chat_tag)" else "" end)
'

# Show pagination info if there's more
has_more=$(jq -r '.data.has_more' <<<"$resp")
if [[ "$has_more" == "true" ]]; then
  page_token=$(jq -r '.data.page_token' <<<"$resp")
  echo ""
  echo "[INFO] More chats available. Set FEISHU_PAGE_TOKEN=\"$page_token\" to get next page"
fi
