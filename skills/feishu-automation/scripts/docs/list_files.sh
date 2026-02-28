#!/usr/bin/env bash

# 获取文件夹中的文件列表
# Usage: ./list_files.sh [folder_token] [page_size] [page_token]
#
# 参数:
#   folder_token - 可选，文件夹 token，不填则列出根目录
#   page_size    - 可选，每页数量，默认 50
#   page_token   - 可选，分页标记
#
# 环境变量:
#   FEISHU_DOC_FOLDER_TOKEN - 可选，默认文件夹 token

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

folder_token="${1:-${FEISHU_DOC_FOLDER_TOKEN:-}}"
page_size="${2:-50}"
page_token="${3:-}"

params=$(jq -cn \
	--arg page_size "$page_size" \
	--arg folder_token "$folder_token" \
	--arg page_token "$page_token" \
	'{page_size: $page_size}
	+ (if ($folder_token | length) > 0 then {folder_token: $folder_token} else {} end)
	+ (if ($page_token | length) > 0 then {page_token: $page_token} else {} end)'
)

resp=$(feishu_api GET "/drive/v1/files" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to list files: $resp" >&2
	exit 1
fi

echo "$resp"
