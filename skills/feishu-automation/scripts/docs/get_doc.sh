#!/usr/bin/env bash

# 获取飞书文档基本信息
# Usage: ./get_doc.sh <document_id>
#
# 参数:
#   document_id - 文档的唯一标识 (27字符)
#
# 返回:
#   文档标题、版本号等基本信息

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] document_id is required" >&2
	echo "Usage: $(basename "$0") <document_id>" >&2
	exit 1
fi

document_id="$1"

resp=$(feishu_api GET "/docx/v1/documents/${document_id}")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to get document: $resp" >&2
	exit 1
fi

echo "$resp"
