#!/usr/bin/env bash

# 获取分区详情
# Usage: ./get_section.sh <section_guid>
#
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] section_guid is required" >&2
	echo "Usage: $(basename "$0") <section_guid>" >&2
	exit 1
fi

section_guid="$1"
user_id_type="${FEISHU_TASK_USER_ID_TYPE:-open_id}"

params=$(jq -cn --arg user_id_type "$user_id_type" '{user_id_type: $user_id_type}')

resp=$(feishu_api_proxy GET "/task/v2/sections/${section_guid}" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get section: $resp" >&2
	exit 1
fi

echo "$resp"
