#!/usr/bin/env bash

# 添加任务清单成员
# Usage: ./add_tasklist_members.sh <tasklist_guid> <member_id> <role>
#
# 参数:
#   tasklist_guid - 任务清单GUID
#   member_id     - 成员ID (open_id, user_id 或 union_id)
#   role          - 角色: editor (编辑者), viewer (查看者)
#
# 可选环境变量:
#   FEISHU_TASK_USER_ID_TYPE - ID类型: open_id | user_id | union_id (默认: open_id)

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 3 ]]; then
	echo "[ERROR] tasklist_guid, member_id and role are required" >&2
	echo "Usage: $(basename "$0") <tasklist_guid> <member_id> <role>" >&2
	echo "Roles: owner, editor, viewer" >&2
	exit 1
fi

tasklist_guid="$1"
member_id="$2"
role="$3"

user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

params=$(jq -cn --arg user_id_type "$user_id_type" '{user_id_type: $user_id_type}')

payload=$(jq -cn \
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

resp=$(feishu_api POST "/task/v2/tasklists/${tasklist_guid}/add_members" "$params" "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to add tasklist member: $resp" >&2
	exit 1
fi

echo "Member $member_id added to tasklist $tasklist_guid as $role"
echo "$resp"
