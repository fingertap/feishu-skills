#!/usr/bin/env bash

# 获取文档中指定块的信息
# Usage: ./get_doc_block.sh <document_id> <block_id>
#
# 参数:
#   document_id - 文档的唯一标识 (27字符)
#   block_id    - 块的唯一标识
#
# 返回:
#   块的详细信息，包括内容、类型、样式等

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 || -z "${1:-}" || -z "${2:-}" ]]; then
	echo "[ERROR] document_id and block_id are required" >&2
	echo "Usage: $(basename "$0") <document_id> <block_id>" >&2
	exit 1
fi

document_id="$1"
block_id="$2"

resp=$(feishu_api GET "/docx/v1/documents/${document_id}/blocks/${block_id}")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get block: $resp" >&2
	exit 1
fi

echo "$resp"
