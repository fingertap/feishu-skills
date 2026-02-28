#!/usr/bin/env bash

# 移除任务提醒
# Usage: ./remove_task_reminders.sh <task_guid> <reminder_id>
#
# Arguments:
#   task_guid    - 任务GUID
#   reminder_id  - 提醒ID (从任务详情中获取)

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] task_guid and reminder_id are required" >&2
	echo "Usage: $(basename "$0") <task_guid> <reminder_id>" >&2
	exit 1
fi

task_guid="$1"
reminder_id="$2"

payload=$(jq -cn \
	--arg reminder_id "$reminder_id" \
	'{reminder_ids: [$reminder_id]}'
)

resp=$(feishu_api POST "/task/v2/tasks/${task_guid}/remove_reminders" '{}' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to remove reminder from task: $resp" >&2
	exit 1
fi

echo "Reminder ${reminder_id} removed from task ${task_guid}"
echo "$resp"
