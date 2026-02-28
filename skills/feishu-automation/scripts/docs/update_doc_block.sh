#!/usr/bin/env bash

# 更新文档块内容
# Usage: ./update_doc_block.sh <document_id> <block_id> <content>
#
# 参数:
#   document_id - 文档的唯一标识 (27字符)
#   block_id    - 要更新的块 ID
#   content     - 新的文本内容
#
# 注意:
#   此脚本会替换整个块的内容
#   仅支持文本类型的块 (text, heading, bullet, ordered, quote, todo)
#
# 返回:
#   更新后的块信息

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 3 || -z "${1:-}" || -z "${2:-}" || -z "${3:-}" ]]; then
	echo "[ERROR] document_id, block_id, and content are required" >&2
	echo "Usage: $(basename "$0") <document_id> <block_id> <content>" >&2
	exit 1
fi

document_id="$1"
block_id="$2"
content="$3"

# 构建请求体
payload=$(jq -cn \
	--arg content "$content" \
	'{
		update_text_elements: {
			elements: [{
				text_run: {
					content: $content
				}
			}]
		}
	}'
)

resp=$(feishu_api PATCH "/docx/v1/documents/${document_id}/blocks/${block_id}" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to update block: $resp" >&2
	exit 1
fi

echo "$resp"
