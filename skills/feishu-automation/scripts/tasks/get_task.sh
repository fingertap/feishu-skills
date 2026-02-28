#!/usr/bin/env bash

# 获取任务详情
# Usage: ./get_task.sh <task_guid>

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] task_guid is required" >&2
	echo "Usage: $(basename "$0") <task_guid>" >&2
	exit 1
fi

task_guid="$1"

resp=$(feishu_api GET "/task/v2/tasks/${task_guid}")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get task: $resp" >&2
	exit 1
fi

echo "$resp"
