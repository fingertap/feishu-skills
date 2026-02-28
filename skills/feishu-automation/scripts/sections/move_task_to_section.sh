#!/usr/bin/env bash

# 将任务移动到指定分区
# Usage: ./move_task_to_section.sh <task_guid> <section_guid>
#
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] task_guid and section_guid are required" >&2
	echo "Usage: $(basename "$0") <task_guid> <section_guid>" >&2
	exit 1
fi

task_guid="$1"
section_guid="$2"

user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

params=$(jq -cn --arg user_id_type "$user_id_type" '{user_id_type: $user_id_type}')

body=$(jq -cn --arg section_guid "$section_guid" '{section_guid: $section_guid}')

# 使用任务的 add_tasklist API 并指定 section_guid
resp=$(feishu_api_proxy POST "/task/v2/tasks/${task_guid}/add_tasklist" "$params" "$body")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to move task to section: $resp" >&2
	exit 1
fi

echo "Task ${task_guid} moved to section ${section_guid}"
echo "$resp"
