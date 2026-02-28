#!/usr/bin/env bash

# 复制文件
# Usage: ./copy_file.sh <file_token> <type> [name] [target_folder_token]
#
# 参数:
#   file_token          - 文件 token
#   type                - 文件类型: doc, sheet, bitable, docx
#   name                - 可选，副本名称
#   target_folder_token - 可选，目标文件夹 token

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] file_token and type are required" >&2
	echo "Usage: $(basename "$0") <file_token> <type> [name] [target_folder_token]" >&2
	echo "  type: doc, sheet, bitable, docx" >&2
	exit 1
fi

file_token="$1"
file_type="$2"
name="${3:-}"
target_folder_token="${4:-}"

# 构建请求体
payload=$(jq -cn \
	--arg type "$file_type" \
	--arg name "$name" \
	--arg folder "$target_folder_token" \
	'{type: $type}
	+ (if ($name | length) > 0 then {name: $name} else {} end)
	+ (if ($folder | length) > 0 then {folder_token: $folder} else {} end)'
)

resp=$(feishu_api POST "/drive/v1/files/${file_token}/copy" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to copy file: $resp" >&2
	exit 1
fi

echo "$resp"
