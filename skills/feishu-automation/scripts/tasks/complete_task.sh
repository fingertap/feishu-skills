#!/usr/bin/env bash

# 完成任务
# Usage: ./complete_task.sh <task_guid>
#
# Note: Task v2 API 通过设置 completed_at 来完成任务

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] task_guid is required" >&2
	echo "Usage: $(basename "$0") <task_guid>" >&2
	exit 1
fi

task_guid="$1"

# Get current timestamp in milliseconds
completed_at=$(date +%s)000

payload=$(jq -cn \
	--arg completed_at "$completed_at" \
	'{task: {completed_at: $completed_at}, update_fields: ["completed_at"]}'
)

resp=$(feishu_api PATCH "/task/v2/tasks/${task_guid}" '{}' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to complete task: $resp" >&2
	exit 1
fi

echo "Task ${task_guid} marked as completed"
echo "$resp"
