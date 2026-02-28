#!/usr/bin/env bash

# 在文档中创建新块（文本段落）
# Usage: ./create_doc_block.sh <document_id> <content> [parent_block_id] [index] [block_type]
#
# 参数:
#   document_id     - 文档的唯一标识 (27字符)
#   content         - 文本内容
#   parent_block_id - 可选，父块 ID，默认为文档根块 (document_id)
#   index           - 可选，插入位置索引，默认为 0 (开头)
#   block_type      - 可选，块类型，默认为 2 (文本段落)
#
# 块类型说明:
#   1  - page (文档根节点)
#   2  - text (文本段落)
#   3  - heading1 (一级标题)
#   4  - heading2 (二级标题)
#   5  - heading3 (三级标题)
#   6  - heading4 (四级标题)
#   7  - heading5 (五级标题)
#   8  - heading6 (六级标题)
#   9  - heading7 (七级标题)
#   10 - heading8 (八级标题)
#   11 - heading9 (九级标题)
#   12 - bullet (无序列表)
#   13 - ordered (有序列表)
#   14 - code (代码块)
#   15 - quote (引用)
#   17 - todo (任务列表)
#   18 - bitable (多维表格)
#   19 - callout (高亮块)
#   20 - chat_card (会话卡片)
#   21 - diagram (流程图)
#   22 - divider (分割线)
#   27 - table (表格)
#   31 - grid (分栏)
#
# 返回:
#   创建的块信息

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 || -z "${1:-}" || -z "${2:-}" ]]; then
	echo "[ERROR] document_id and content are required" >&2
	echo "Usage: $(basename "$0") <document_id> <content> [parent_block_id] [index] [block_type]" >&2
	exit 1
fi

document_id="$1"
content="$2"
parent_block_id="${3:-$document_id}"
index="${4:-0}"
block_type="${5:-2}"

# 根据块类型确定字段名
case "$block_type" in
	2)  field_name="text" ;;
	3)  field_name="heading1" ;;
	4)  field_name="heading2" ;;
	5)  field_name="heading3" ;;
	6)  field_name="heading4" ;;
	7)  field_name="heading5" ;;
	8)  field_name="heading6" ;;
	9)  field_name="heading7" ;;
	10) field_name="heading8" ;;
	11) field_name="heading9" ;;
	12) field_name="bullet" ;;
	13) field_name="ordered" ;;
	15) field_name="quote" ;;
	17) field_name="todo" ;;
	19) field_name="callout" ;;
	*)  field_name="text" ;;
esac

# 构建请求体
payload=$(jq -cn \
	--argjson block_type "$block_type" \
	--arg field_name "$field_name" \
	--arg content "$content" \
	--argjson index "$index" \
	'{
		children: [{
			block_type: $block_type,
			($field_name): {
				elements: [{
					text_run: {
						content: $content
					}
				}],
				style: {}
			}
		}],
		index: $index
	}'
)

resp=$(feishu_api POST "/docx/v1/documents/${document_id}/blocks/${parent_block_id}/children" '' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to create block: $resp" >&2
	exit 1
fi

echo "$resp"
