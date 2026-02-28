#!/usr/bin/env bash

# 列出分区
# Usage: ./list_sections.sh <resource_type> [resource_id] [page_size] [page_token]
#
# Arguments:
#   resource_type - 资源类型：tasklist（任务清单）或 my_tasks（我负责的）
#   resource_id   - 当 resource_type 为 tasklist 时，需要指定清单 GUID
#   page_size     - 每页数量，默认 50
#   page_token    - 分页标记
#
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 ]]; then
	echo "[ERROR] resource_type is required" >&2
	echo "Usage: $(basename "$0") <resource_type> [resource_id] [page_size] [page_token]" >&2
	echo "  resource_type: tasklist | my_tasks" >&2
	exit 1
fi

resource_type="$1"
resource_id="${2:-}"
page_size="${3:-50}"
page_token="${4:-}"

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

params=$(jq -cn \
	--arg user_id_type "$user_id_type" \
	--arg page_size "$page_size" \
	--arg page_token "$page_token" \
	--arg resource_type "$resource_type" \
	--arg resource_id "$resource_id" \
	'{user_id_type: $user_id_type, page_size: $page_size, resource_type: $resource_type}
	+ (if $page_token != "" then {page_token: $page_token} else {} end)
	+ (if $resource_id != "" then {resource_id: $resource_id} else {} end)'
)

# 需要 user_access_token，通过代理调用
resp=$(feishu_api_proxy GET "/task/v2/sections" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to list sections: $resp" >&2
	exit 1
fi

echo "$resp"
