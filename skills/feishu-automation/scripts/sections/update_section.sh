#!/usr/bin/env bash

# 更新分区
# Usage: ./update_section.sh <section_guid> '<json_payload>'
#
# 支持的 JSON 字段：
#   name          - 分区名称
#   insert_before - 移动到指定分区之前
#   insert_after  - 移动到指定分区之后
#
# 示例：
#   ./update_section.sh abc123 '{"name": "新名称"}'
#
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] section_guid and json_payload are required" >&2
	echo "Usage: $(basename "$0") <section_guid> '<json_payload>'" >&2
	echo "Example: $(basename "$0") abc123 '{\"name\": \"新名称\"}'" >&2
	exit 1
fi

section_guid="$1"
json_payload="$2"

user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

params=$(jq -cn --arg user_id_type "$user_id_type" '{user_id_type: $user_id_type}')

resp=$(feishu_api_proxy PATCH "/task/v2/sections/${section_guid}" "$params" "$json_payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to update section: $resp" >&2
	exit 1
fi

echo "$resp"
