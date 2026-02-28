#!/usr/bin/env bash

# 获取子任务列表
# Usage: ./list_subtasks.sh <parent_task_guid> [page_size] [page_token]

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] parent_task_guid is required" >&2
	echo "Usage: $(basename "$0") <parent_task_guid> [page_size] [page_token]" >&2
	exit 1
fi

parent_task_guid="$1"
page_size="${2:-50}"
page_token="${3:-}"

params=$(jq -cn \
	--arg page_size "$page_size" \
	--arg page_token "$page_token" \
	'{page_size: $page_size} + (if $page_token != "" then {page_token: $page_token} else {} end)'
)

resp=$(feishu_api GET "/task/v2/tasks/${parent_task_guid}/subtasks" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to list subtasks: $resp" >&2
	exit 1
fi

echo "$resp"
