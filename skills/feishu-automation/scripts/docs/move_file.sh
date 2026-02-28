#!/usr/bin/env bash

# 移动文件到指定文件夹
# Usage: ./move_file.sh <file_token> <type> <target_folder_token>
#
# 参数:
#   file_token          - 文件 token
#   type                - 文件类型: doc, sheet, bitable, docx, folder, file, mindnote, shortcut
#   target_folder_token - 目标文件夹 token

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 3 ]]; then
	echo "[ERROR] file_token, type and target_folder_token are required" >&2
	echo "Usage: $(basename "$0") <file_token> <type> <target_folder_token>" >&2
	echo "  type: doc, sheet, bitable, docx, folder, file, mindnote, shortcut" >&2
	exit 1
fi

file_token="$1"
file_type="$2"
target_folder_token="$3"

# 构建请求体
payload=$(jq -cn \
	--arg type "$file_type" \
	--arg folder "$target_folder_token" \
	'{type: $type, folder_token: $folder}'
)

resp=$(feishu_api POST "/drive/v1/files/${file_token}/move" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to move file: $resp" >&2
	exit 1
fi

echo "File ${file_token} moved successfully"
echo "$resp"
