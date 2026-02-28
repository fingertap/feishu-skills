#!/usr/bin/env bash

# 向文档末尾追加文本内容
# Usage: ./append_doc_content.sh <document_id> <content> [block_type]
#
# 参数:
#   document_id - 文档的唯一标识 (27字符)
#   content     - 要追加的文本内容
#   block_type  - 可选，块类型，默认为 2 (文本段落)
#
# 常用块类型 (数字或名称):
#   2 / text     - 文本段落
#   3 / heading1 - 一级标题
#   4 / heading2 - 二级标题
#   5 / heading3 - 三级标题
#   12 / bullet  - 无序列表
#   13 / ordered - 有序列表
#   15 / quote   - 引用
#
# 返回:
#   创建的块信息
#
# 注意：使用 user_access_token 通过代理模式操作，需要配置代理服务器

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 || -z "${1:-}" || -z "${2:-}" ]]; then
	echo "[ERROR] document_id and content are required" >&2
	echo "Usage: $(basename "$0") <document_id> <content> [block_type]" >&2
	exit 1
fi

document_id="$1"
content="$2"
block_type_input="${3:-text}"

# 将字符串块类型转换为数字
case "$block_type_input" in
	text|2)     block_type=2 ;;
	heading1|3) block_type=3 ;;
	heading2|4) block_type=4 ;;
	heading3|5) block_type=5 ;;
	heading4|6) block_type=6 ;;
	heading5|7) block_type=7 ;;
	heading6|8) block_type=8 ;;
	heading7|9) block_type=9 ;;
	heading8|10) block_type=10 ;;
	heading9|11) block_type=11 ;;
	bullet|12)  block_type=12 ;;
	ordered|13) block_type=13 ;;
	quote|15)   block_type=15 ;;
	todo|17)    block_type=17 ;;
	callout|19) block_type=19 ;;
	*)          block_type=2 ;;
esac

# 首先获取根块的子块数量来确定追加位置
children_resp=$(feishu_api_proxy GET "/docx/v1/documents/${document_id}/blocks/${document_id}/children" \
	'{"document_revision_id": -1, "page_size": 500}' '{}'
)

# 计算子块数量作为追加索引
children_count=$(jq -r '.data.items | length' <<<"$children_resp" 2>/dev/null || echo "0")

# 根据块类型确定字段名
declare -A type_to_field=(
	[2]="text" [3]="heading1" [4]="heading2" [5]="heading3"
	[6]="heading4" [7]="heading5" [8]="heading6" [9]="heading7"
	[10]="heading8" [11]="heading9" [12]="bullet" [13]="ordered"
	[15]="quote" [17]="todo" [19]="callout"
)
field_name="${type_to_field[$block_type]:-text}"

# 构建请求体，index 设为子块数量表示追加到末尾
payload=$(jq -cn \
	--argjson block_type "$block_type" \
	--arg field_name "$field_name" \
	--arg content "$content" \
	--argjson index "$children_count" \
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

# 使用代理模式（user_access_token）创建块
resp=$(feishu_api_proxy POST "/docx/v1/documents/${document_id}/blocks/${document_id}/children" '{}' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to append content: $resp" >&2
	exit 1
fi

echo "$resp"
