#!/usr/bin/env bash

# 删除飞书文档
# Usage: ./delete_doc.sh <document_id> [type]
#
# 参数:
#   document_id - 文档的唯一标识
#   type        - 可选，文档类型，默认 docx
#                 可选值: docx, doc, file, sheet, bitable, folder, mindnote, shortcut
#
# 注意：删除后文档会移入回收站

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] document_id is required" >&2
	echo "Usage: $(basename "$0") <document_id> [type]" >&2
	exit 1
fi

document_id="$1"
doc_type="${2:-docx}"

params=$(jq -cn --arg type "$doc_type" '{type: $type}')

resp=$(feishu_api DELETE "/drive/v1/files/${document_id}" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to delete document: $resp" >&2
	exit 1
fi

echo "Document ${document_id} deleted successfully"
echo "$resp"
