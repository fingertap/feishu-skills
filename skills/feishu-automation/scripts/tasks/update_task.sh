#!/usr/bin/env bash

# 更新任务
# Usage: ./update_task.sh <task_guid> <json_payload>
#
# Example payload: '{"summary": "new title", "description": "new desc"}'
#
# Supported fields:
#   - summary: 任务标题
#   - description: 任务描述
#   - due: 截止时间对象 {"timestamp": "1699012800", "is_all_day": false}
#   - start: 开始时间对象 {"timestamp": "1699012800", "is_all_day": false}
#   - mode: 任务完成模式 (1: 会签模式, 2: 或签模式)
#   - is_milestone: 是否为里程碑
#   - custom_complete: 自定义完成配置

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] task_guid and json_payload are required" >&2
	echo "Usage: $(basename "$0") <task_guid> '<json_payload>'" >&2
	echo "Example: $(basename "$0") abc123 '{\"summary\": \"new title\"}'" >&2
	exit 1
fi

task_guid="$1"
payload="$2"

# Validate JSON
if ! jq -e . <<<"$payload" >/dev/null 2>&1; then
	echo "[ERROR] Invalid JSON payload" >&2
	exit 1
fi

# Extract field names from payload for update_fields array
update_fields=$(jq -c 'keys' <<<"$payload")

# Build request body with task object and update_fields array
request_body=$(jq -cn \
	--argjson task "$payload" \
	--argjson update_fields "$update_fields" \
	'{task: $task, update_fields: $update_fields}'
)

# 使用代理模式（user_access_token）更新任务
resp=$(feishu_api_proxy PATCH "/task/v2/tasks/${task_guid}" '{}' "$request_body")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to update task: $resp" >&2
	exit 1
fi

echo "$resp"
