#!/usr/bin/env bash

# 创建子任务
# Usage: ./create_subtask.sh <parent_task_guid> "summary" ["description"]
#
# Arguments:
#   parent_task_guid - 父任务GUID
#   summary          - 子任务标题
#   description      - (可选) 子任务描述

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] parent_task_guid and summary are required" >&2
	echo "Usage: $(basename "$0") <parent_task_guid> \"summary\" [\"description\"]" >&2
	exit 1
fi

parent_task_guid="$1"
summary="$2"
description="${3:-}"

payload=$(jq -cn \
	--arg summary "$summary" \
	--arg description "$description" \
	'{summary: $summary}
	+ (if ($description | length) > 0 then {description: $description} else {} end)'
)

resp=$(feishu_api POST "/task/v2/tasks/${parent_task_guid}/subtasks" '{}' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to create subtask: $resp" >&2
	exit 1
fi

# 如果设置了 FEISHU_TASK_ASSIGNEE_ID，自动添加用户为执行者
assignee_id="${FEISHU_TASK_ASSIGNEE_ID:-}"
task_guid=$(jq -r '.data.subtask.guid // empty' <<<"$resp")
if [[ -n "$assignee_id" && -n "$task_guid" ]]; then
	"$SCRIPT_DIR/add_task_members.sh" "$task_guid" "$assignee_id" "assignee" >/dev/null 2>&1 || true
fi

echo "$resp"
