#!/usr/bin/env bash

# 删除文档块
# Usage: ./delete_doc_block.sh <document_id> <start_index> [end_index] [parent_block_id]
#
# 参数:
#   document_id     - 文档的唯一标识 (27字符)
#   start_index     - 开始删除的索引位置 (从 0 开始)
#   end_index       - 可选，结束删除的索引位置 (不包含)，默认为 start_index + 1
#   parent_block_id - 可选，父块 ID，默认为文档根块 (document_id)
#
# 注意:
#   - 索引是子块在父块中的位置，从 0 开始
#   - 删除范围是 [start_index, end_index)，即包含 start_index，不包含 end_index
#   - 要删除单个块，设置 end_index = start_index + 1
#   - 不能删除文档根块（page 类型）
#
# 示例:
#   删除第一个子块: ./delete_doc_block.sh <doc_id> 0
#   删除第2-4个子块: ./delete_doc_block.sh <doc_id> 1 4
#
# 返回:
#   删除操作的结果

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 || -z "${1:-}" || -z "${2:-}" ]]; then
	echo "[ERROR] document_id and start_index are required" >&2
	echo "Usage: $(basename "$0") <document_id> <start_index> [end_index] [parent_block_id]" >&2
	exit 1
fi

document_id="$1"
start_index="$2"
end_index="${3:-$((start_index + 1))}"
parent_block_id="${4:-$document_id}"

# 构建请求体
payload=$(jq -cn \
	--argjson start_index "$start_index" \
	--argjson end_index "$end_index" \
	'{
		start_index: $start_index,
		end_index: $end_index
	}'
)

resp=$(feishu_api DELETE "/docx/v1/documents/${document_id}/blocks/${parent_block_id}/children/batch_delete" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to delete block: $resp" >&2
	exit 1
fi

echo "$resp"
