#!/usr/bin/env bash

# 获取任务清单详情
# Usage: ./get_tasklist.sh <tasklist_guid>

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] tasklist_guid is required" >&2
	echo "Usage: $(basename "$0") <tasklist_guid>" >&2
	exit 1
fi

tasklist_guid="$1"

resp=$(feishu_api GET "/task/v2/tasklists/${tasklist_guid}")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get tasklist: $resp" >&2
	exit 1
fi

echo "$resp"
