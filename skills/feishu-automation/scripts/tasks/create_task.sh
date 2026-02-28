#!/usr/bin/env bash

# 创建任务
# Usage: ./create_task.sh "summary" ["description"]
#
# 环境变量：
#   FEISHU_TASK_ASSIGNEE_ID - 自动添加为执行者的用户ID
#   FEISHU_TASK_USER_ID_TYPE - ID类型（open_id/user_id/union_id）
#   FEISHU_TASKLIST_GUID - 自动添加到的任务清单GUID
#
# 注意：使用 user_access_token 创建任务，确保用户有权限操作

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] task summary is required" >&2
	echo "Usage: $(basename "$0") \"summary\" [\"description\"]" >&2
	exit 1
fi

summary="$1"
description="${2:-}"

# Optional assignee
assignee_id="${FEISHU_TASK_ASSIGNEE_ID:-}"
user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

# 构建请求参数
params='{}'
if [[ -n "$user_id_type" ]]; then
	params=$(jq -cn --arg user_id_type "$user_id_type" '{user_id_type: $user_id_type}')
fi

# 构建请求体
body=$(jq -cn \
	--arg summary "$summary" \
	--arg description "$description" \
	'{summary: $summary}
	+ (if ($description | length) > 0 then {description: $description} else {} end)'
)

# 使用 proxy 创建任务（user_access_token）
resp=$(feishu_api_proxy POST "/task/v2/tasks" "$params" "$body")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to create task: $resp" >&2
	exit 1
fi

task_guid=$(jq -r '.data.task.guid // empty' <<<"$resp")

# 如果设置了 FEISHU_TASK_ASSIGNEE_ID，自动添加用户为执行者
if [[ -n "$assignee_id" && -n "$task_guid" ]]; then
	if ! "$SCRIPT_DIR/add_task_members.sh" "$task_guid" "$assignee_id" "assignee" >/dev/null 2>&1; then
		echo "[WARN] Failed to add assignee $assignee_id to task $task_guid, you may need to add manually" >&2
	fi
fi

# 如果设置了 FEISHU_TASKLIST_GUID，自动将任务添加到指定清单
tasklist_guid="${FEISHU_TASKLIST_GUID:-}"
if [[ -n "$tasklist_guid" && -n "$task_guid" ]]; then
	if ! "$SCRIPT_DIR/../tasklists/add_task_to_tasklist.sh" "$task_guid" "$tasklist_guid" >/dev/null 2>&1; then
		echo "[WARN] Failed to add task $task_guid to tasklist $tasklist_guid" >&2
	fi
fi

echo "$resp"
