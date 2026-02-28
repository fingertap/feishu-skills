#!/usr/bin/env bash

# 删除分区
# Usage: ./delete_section.sh <section_guid>
#
# 注意：
# - 此操作需要 user_access_token，通过代理服务器调用
# - 删除分区不会删除分区内的任务，任务会被移到默认分区

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] section_guid is required" >&2
	echo "Usage: $(basename "$0") <section_guid>" >&2
	exit 1
fi

section_guid="$1"

resp=$(feishu_api_proxy DELETE "/task/v2/sections/${section_guid}")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to delete section: $resp" >&2
	exit 1
fi

echo "Section ${section_guid} deleted successfully"
echo "$resp"
