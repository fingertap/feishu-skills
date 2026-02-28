#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
CONTACTS_FILE="$SCRIPT_DIR/contacts.conf"

source "$SCRIPT_DIR/../common/api.sh"
source "$SCRIPT_DIR/../common/message_helpers.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
  echo "Usage: $(basename "$0") <chat_id或群名>" >&2
  echo "" >&2
  echo "Examples:" >&2
  echo "  $(basename "$0") oc_xxx" >&2
  echo "  $(basename "$0") 见闻分享" >&2
  exit 1
fi

CHAT_INPUT="$1"

CHAT_ID=$(resolve_alias "$CHAT_INPUT" "$CONTACTS_FILE")

if [[ ! "$CHAT_ID" == oc_* ]]; then
  echo "[ERROR] 无法解析群聊ID: $CHAT_INPUT" >&2
  exit 1
fi

params=$(jq -cn '{page_size: "100"}')

resp=$(feishu_api GET "/im/v1/chats/${CHAT_ID}/members" "$params")

code=$(jq -r '.code' <<<"$resp")
if [[ "$code" != "0" ]]; then
  echo "获取群成员失败: $resp" >&2
  exit 1
fi

echo "=== 群成员列表 ==="
echo ""
echo "$resp" | jq -r '
  .data.items[] |
  "\(.name) = \(.member_id)"
'

echo ""
echo "# 可以将以上内容添加到 contacts.conf"
