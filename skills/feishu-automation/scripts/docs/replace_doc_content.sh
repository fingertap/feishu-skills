#!/usr/bin/env bash

# 替换文档全部内容
# Usage: ./replace_doc_content.sh <document_id> <content>
#
# 参数:
#   document_id - 文档的唯一标识 (27字符)
#   content     - 新的文档内容 (多行文本，每行创建一个文本块)
#
# 功能:
#   1. 获取文档所有子块
#   2. 删除所有现有子块
#   3. 按行创建新的文本块
#
# 速率限制:
#   修改操作限制为每秒最多 3 次，脚本会自动添加延迟
#
# 示例:
#   # 替换为单行内容
#   ./replace_doc_content.sh "doxcn..." "新的文档内容"
#
#   # 替换为多行内容
#   ./replace_doc_content.sh "doxcn..." "第一行
#   第二行
#   第三行"
#
# 返回:
#   替换操作的结果

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 2 || -z "${1:-}" || -z "${2:-}" ]]; then
	echo "[ERROR] document_id and content are required" >&2
	echo "Usage: $(basename "$0") <document_id> <content>" >&2
	exit 1
fi

# 速率限制延迟 (每秒最多 3 次修改操作，使用 0.4 秒延迟)
RATE_LIMIT_DELAY=0.4

document_id="$1"
content="$2"

echo "[INFO] Starting content replacement for document: $document_id" >&2

# Step 1: 获取文档根块的所有子块
echo "[INFO] Fetching existing blocks..." >&2

params=$(jq -cn '{document_revision_id: "-1", page_size: "500"}')
children_resp=$(feishu_api GET "/docx/v1/documents/${document_id}/blocks/${document_id}/children" "$params")

code=$(jq -r '.code // empty' <<<"$children_resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "[ERROR] Fail to get document blocks: $children_resp" >&2
	exit 1
fi

# 获取子块数量
children_count=$(jq -r '.data.items | length' <<<"$children_resp" 2>/dev/null || echo "0")
echo "[INFO] Found $children_count existing blocks" >&2

# Step 2: 删除所有现有子块 (如果有的话)
if [[ "$children_count" -gt 0 ]]; then
	echo "[INFO] Deleting all existing blocks..." >&2
	delete_payload=$(jq -cn \
		--argjson start_index 0 \
		--argjson end_index "$children_count" \
		'{
			start_index: $start_index,
			end_index: $end_index
		}'
	)

	delete_resp=$(feishu_api DELETE "/docx/v1/documents/${document_id}/blocks/${document_id}/children/batch_delete" '' "$delete_payload")

	code=$(jq -r '.code // empty' <<<"$delete_resp")
	if [[ -n "$code" && "$code" != "0" ]]; then
		echo "[ERROR] Fail to delete blocks: $delete_resp" >&2
		exit 1
	fi
	echo "[INFO] Deleted $children_count blocks" >&2

	# 速率限制延迟
	sleep "$RATE_LIMIT_DELAY"
fi

# Step 3: 按行创建新的文本块

# 将内容按行分割
IFS=$'\n' read -r -d '' -a lines <<< "$content" || true

line_count="${#lines[@]}"
echo "[INFO] Creating $line_count new blocks..." >&2

created_count=0
for i in "${!lines[@]}"; do
	line="${lines[$i]}"

	# 跳过空行
	if [[ -z "$line" ]]; then
		continue
	fi

	# 构建请求体
	payload=$(jq -cn \
		--arg content "$line" \
		--argjson index "$created_count" \
		'{
			children: [{
				block_type: 2,
				text: {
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

	resp=$(feishu_api POST "/docx/v1/documents/${document_id}/blocks/${document_id}/children" '' "$payload")

	code=$(jq -r '.code // empty' <<<"$resp")
	if [[ -n "$code" && "$code" != "0" ]]; then
		echo "[ERROR] Fail to create block at line $((i+1)): $resp" >&2
		exit 1
	fi

	created_count=$((created_count + 1))
	echo "[INFO] Created block $created_count/$line_count" >&2

	# 速率限制延迟 (最后一个不需要延迟)
	if [[ $i -lt $((line_count - 1)) ]]; then
		sleep "$RATE_LIMIT_DELAY"
	fi
done

echo "[INFO] Successfully replaced document content with $created_count blocks" >&2

# 返回成功结果
jq -cn \
	--arg document_id "$document_id" \
	--argjson deleted_count "$children_count" \
	--argjson created_count "$created_count" \
	'{
		code: 0,
		msg: "success",
		data: {
			document_id: $document_id,
			deleted_blocks: $deleted_count,
			created_blocks: $created_count
		}
	}'
