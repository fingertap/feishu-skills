#!/usr/bin/env bash

# 获取飞书文档纯文本内容
# Usage: ./get_doc_content.sh <document_id> [lang]
#
# 参数:
#   document_id - 文档的唯一标识 (27字符)
#   lang        - 可选，语言选项 (0=中文, 1=英文, 2=日文)，默认 0
#
# 返回:
#   文档的纯文本内容

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] document_id is required" >&2
	echo "Usage: $(basename "$0") <document_id> [lang]" >&2
	exit 1
fi

document_id="$1"
lang="${2:-0}"

params=$(jq -cn --arg lang "$lang" '{lang: $lang}')

resp=$(feishu_api GET "/docx/v1/documents/${document_id}/raw_content" "$params")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get document content: $resp" >&2
	exit 1
fi

echo "$resp"
