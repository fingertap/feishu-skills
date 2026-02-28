#!/usr/bin/env bash

# 创建任务清单
# Usage: ./create_tasklist.sh "name"

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] tasklist name is required" >&2
	echo "Usage: $(basename "$0") \"name\"" >&2
	exit 1
fi

name="$1"

payload=$(jq -cn \
	--arg name "$name" \
	'{name: $name}'
)

resp=$(feishu_api POST "/task/v2/tasklists" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to create tasklist: $resp" >&2
	exit 1
fi

# 如果设置了 FEISHU_TASK_ASSIGNEE_ID，自动添加用户为清单编辑者
tasklist_guid=$(jq -r '.data.tasklist.guid // empty' <<<"$resp")
assignee_id="${FEISHU_TASK_ASSIGNEE_ID:-}"
if [[ -n "$assignee_id" && -n "$tasklist_guid" ]]; then
	"$SCRIPT_DIR/add_tasklist_members.sh" "$tasklist_guid" "$assignee_id" "editor" >/dev/null 2>&1 || true
fi

echo "$resp"
