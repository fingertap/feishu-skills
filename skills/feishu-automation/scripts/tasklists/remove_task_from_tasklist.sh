#!/usr/bin/env bash

# 从任务清单移除任务
# Usage: ./remove_task_from_tasklist.sh <task_guid> <tasklist_guid>
# 注意：参数顺序是 task_guid 在前，tasklist_guid 在后
# 注意：此操作需要 user_access_token，通过代理服务器调用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
  echo "[ERROR] task_guid and tasklist_guid are required" >&2
  echo "Usage: $(basename "$0") <task_guid> <tasklist_guid>" >&2
  exit 1
fi

task_guid="$1"
tasklist_guid="$2"

body=$(jq -cn --arg tasklist_guid "$tasklist_guid" '{tasklist_guid: $tasklist_guid}')

# 需要 user_access_token，通过代理调用
resp=$(feishu_api_proxy POST "/task/v2/tasks/${task_guid}/remove_tasklist" '{}' "$body")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
  echo "Fail: $resp" >&2
  exit 1
fi

echo "$resp"
