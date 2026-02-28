#!/usr/bin/env bash

# 获取飞书文档所有块 (结构化内容)
# Usage: ./get_doc_blocks.sh <document_id> [page_size] [page_token]
#
# 参数:
#   document_id - 文档的唯一标识 (27字符)
#   page_size   - 可选，每页数量，默认 500
#   page_token  - 可选，分页标记
#
# 返回:
#   文档的结构化块内容

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] document_id is required" >&2
	echo "Usage: $(basename "$0") <document_id> [page_size] [page_token]" >&2
	exit 1
fi

document_id="$1"
page_size="${2:-500}"
page_token="${3:-}"

params=$(jq -cn \
	--arg document_revision_id "-1" \
	--arg page_size "$page_size" \
	--arg page_token "$page_token" \
	'{document_revision_id: $document_revision_id, page_size: $page_size} + (if $page_token != "" then {page_token: $page_token} else {} end)'
)

resp=$(feishu_api GET "/docx/v1/documents/${document_id}/blocks" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get document blocks: $resp" >&2
	exit 1
fi

echo "$resp"
