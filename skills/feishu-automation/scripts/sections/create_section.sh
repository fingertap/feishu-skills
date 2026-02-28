#!/usr/bin/env bash

# 创建分区（自定义分组）
# Usage: ./create_section.sh <name> <resource_type> [resource_id]
#
# Arguments:
#   name          - 分区名称（必填，最多100个UTF8字符）
#   resource_type - 资源类型：tasklist（任务清单）或 my_tasks（我负责的）
#   resource_id   - 当 resource_type 为 tasklist 时，需要指定清单 GUID
#
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] name and resource_type are required" >&2
	echo "Usage: $(basename "$0") <name> <resource_type> [resource_id]" >&2
	echo "  resource_type: tasklist | my_tasks" >&2
	exit 1
fi

name="$1"
resource_type="$2"
resource_id="${3:-}"

user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

# 验证 resource_type
if [[ "$resource_type" != "tasklist" && "$resource_type" != "my_tasks" ]]; then
	echo "[ERROR] resource_type must be 'tasklist' or 'my_tasks'" >&2
	exit 1
fi

# 当 resource_type 为 tasklist 时，resource_id 必填
if [[ "$resource_type" == "tasklist" && -z "$resource_id" ]]; then
	echo "[ERROR] resource_id is required when resource_type is 'tasklist'" >&2
	exit 1
fi

params=$(jq -cn --arg user_id_type "$user_id_type" '{user_id_type: $user_id_type}')

body=$(jq -cn \
	--arg name "$name" \
	--arg resource_type "$resource_type" \
	--arg resource_id "$resource_id" \
	'{name: $name, resource_type: $resource_type}
	+ (if $resource_id != "" then {resource_id: $resource_id} else {} end)'
)

# 需要 user_access_token，通过代理调用
resp=$(feishu_api_proxy POST "/task/v2/sections" "$params" "$body")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to create section: $resp" >&2
	exit 1
fi

echo "$resp"
