#!/usr/bin/env bash

# 删除任务
# Usage: ./delete_task.sh <task_guid>
#
# 注意：删除任务需要 user_access_token，必须通过代理服务器

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] task_guid is required" >&2
	echo "Usage: $(basename "$0") <task_guid>" >&2
	exit 1
fi

task_guid="$1"

# 删除任务需要 user_access_token，通过代理调用
resp=$(feishu_api_proxy DELETE "/task/v2/tasks/${task_guid}")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to delete task: $resp" >&2
	exit 1
fi

echo "Task ${task_guid} deleted successfully"
echo "$resp"
