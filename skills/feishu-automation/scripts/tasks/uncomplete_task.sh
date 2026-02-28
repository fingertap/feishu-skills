#!/usr/bin/env bash

# 取消完成任务（将已完成的任务重新设为未完成）
# Usage: ./uncomplete_task.sh <task_guid>
#
# Note: Task v2 API 通过设置 completed_at 为 "0" 来取消完成

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] task_guid is required" >&2
	echo "Usage: $(basename "$0") <task_guid>" >&2
	exit 1
fi

task_guid="$1"

payload='{"task": {"completed_at": "0"}, "update_fields": ["completed_at"]}'

resp=$(feishu_api PATCH "/task/v2/tasks/${task_guid}" '{}' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to uncomplete task: $resp" >&2
	exit 1
fi

echo "Task ${task_guid} marked as uncompleted"
echo "$resp"
