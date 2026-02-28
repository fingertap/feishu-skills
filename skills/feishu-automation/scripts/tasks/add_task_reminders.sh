#!/usr/bin/env bash

# 添加任务提醒
# Usage: ./add_task_reminders.sh <task_guid> <relative_fire_minute>
#
# Arguments:
#   task_guid             - 任务GUID
#   relative_fire_minute  - 相对截止时间的提醒时间（分钟）
#                           正数表示截止时间之后，负数表示截止时间之前
#                           例如: -30 表示截止时间前30分钟提醒
#
# Note: 任务必须设置截止时间(due)才能添加提醒

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] task_guid and relative_fire_minute are required" >&2
	echo "Usage: $(basename "$0") <task_guid> <relative_fire_minute>" >&2
	echo "Example: $(basename "$0") abc123 -30  # remind 30 minutes before due" >&2
	exit 1
fi

task_guid="$1"
relative_fire_minute="$2"

payload=$(jq -cn \
	--argjson relative_fire_minute "$relative_fire_minute" \
	'{
		reminders: [{
			relative_fire_minute: $relative_fire_minute
		}]
	}'
)

resp=$(feishu_api POST "/task/v2/tasks/${task_guid}/add_reminders" '{}' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to add reminder to task: $resp" >&2
	exit 1
fi

echo "Reminder added to task ${task_guid}"
echo "$resp"
