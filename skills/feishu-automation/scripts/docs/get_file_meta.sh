#!/usr/bin/env bash

# 获取文件元信息
# Usage: ./get_file_meta.sh <file_token> <file_type>
#
# 参数:
#   file_token - 文件 token
#   file_type  - 文件类型: doc, sheet, bitable, docx, folder, file
#
# 返回:
#   文件的元信息（标题、所有者、创建/修改时间等）

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 ]]; then
	echo "[ERROR] file_token and file_type are required" >&2
	echo "Usage: $(basename "$0") <file_token> <file_type>" >&2
	echo "  file_type: doc, sheet, bitable, docx, folder, file" >&2
	exit 1
fi

file_token="$1"
file_type="$2"

# 构建请求体
payload=$(jq -cn \
	--arg token "$file_token" \
	--arg type "$file_type" \
	'{request_docs: [{doc_token: $token, doc_type: $type}]}'
)

resp=$(feishu_api POST "/drive/v1/metas/batch_query" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get file meta: $resp" >&2
	exit 1
fi

echo "$resp"
