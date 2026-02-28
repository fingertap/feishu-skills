#!/usr/bin/env bash

# 列出分区中的任务
# Usage: ./list_section_tasks.sh <section_guid> [page_size] [page_token]
#
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] section_guid is required" >&2
	echo "Usage: $(basename "$0") <section_guid> [page_size] [page_token]" >&2
	exit 1
fi

section_guid="$1"
page_size="${2:-50}"
page_token="${3:-}"

user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

params=$(jq -cn \
	--arg user_id_type "$user_id_type" \
	--arg page_size "$page_size" \
	--arg page_token "$page_token" \
	'{user_id_type: $user_id_type, page_size: $page_size}
	+ (if $page_token != "" then {page_token: $page_token} else {} end)'
)

resp=$(feishu_api_proxy GET "/task/v2/sections/${section_guid}/tasks" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to list section tasks: $resp" >&2
	exit 1
fi

echo "$resp"
