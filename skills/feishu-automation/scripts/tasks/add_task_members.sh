#!/usr/bin/env bash

# 添加任务成员（执行者或关注者）
# Usage: ./add_task_members.sh <task_guid> <member_id> <role>
#
# Arguments:
#   task_guid  - 任务GUID
#   member_id  - 成员ID (open_id 或 user_id，取决于 user_id_type)
#   role       - 成员角色: assignee (执行者) 或 follower (关注者)
#
# Environment variables:
#   FEISHU_TASK_USER_ID_TYPE - ID类型: open_id | user_id | union_id (默认: open_id)
#
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 3 ]]; then
	echo "[ERROR] task_guid, member_id and role are required" >&2
	echo "Usage: $(basename "$0") <task_guid> <member_id> <role>" >&2
	echo "  role: assignee (执行者) or follower (关注者)" >&2
	exit 1
fi

task_guid="$1"
member_id="$2"
role="$3"

user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

# Validate role
if [[ "$role" != "assignee" && "$role" != "follower" ]]; then
	echo "[ERROR] role must be 'assignee' or 'follower'" >&2
	exit 1
fi

params=$(jq -cn --arg user_id_type "$user_id_type" '{user_id_type: $user_id_type}')

body=$(jq -cn \
	--arg member_id "$member_id" \
	--arg role "$role" \
	'{
		members: [{
			id: $member_id,
			type: "user",
			role: $role
		}]
	}'
)

# 需要 user_access_token，通过代理调用
resp=$(feishu_api_proxy POST "/task/v2/tasks/${task_guid}/add_members" "$params" "$body")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to add member to task: $resp" >&2
	exit 1
fi

echo "Member ${member_id} added to task ${task_guid} as ${role}"
echo "$resp"
