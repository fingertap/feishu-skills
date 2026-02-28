#!/usr/bin/env bash

# 创建文件夹
# Usage: ./create_folder.sh "name" [parent_folder_token]
#
# 参数:
#   name                - 文件夹名称
#   parent_folder_token - 可选，父文件夹 token，不填则创建在根目录
#
# 环境变量:
#   FEISHU_DOC_FOLDER_TOKEN - 可选，默认父文件夹 token

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] folder name is required" >&2
	echo "Usage: $(basename "$0") \"name\" [parent_folder_token]" >&2
	exit 1
fi

name="$1"
folder_token="${2:-${FEISHU_DOC_FOLDER_TOKEN:-}}"

# 构建请求体
payload=$(jq -cn \
	--arg name "$name" \
	--arg folder_token "$folder_token" \
	'{name: $name} + (if ($folder_token | length) > 0 then {folder_token: $folder_token} else {} end)'
)

resp=$(feishu_api POST "/drive/v1/files/create_folder" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to create folder: $resp" >&2
	exit 1
fi

echo "$resp"
