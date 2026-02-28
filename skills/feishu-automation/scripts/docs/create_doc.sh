#!/usr/bin/env bash

# 创建新版飞书文档 (docx)
# Usage: ./create_doc.sh "title" [folder_token]
#
# 参数:
#   title        - 文档标题
#   folder_token - 可选，文件夹 token，不填则创建在用户根目录
#
# 环境变量:
#   FEISHU_DOC_FOLDER_TOKEN - 可选，默认文件夹 token
#   FEISHU_TENANT_DOMAIN    - 可选，租户域名（用于构建完整 URL）
#
# 注意：使用 user_access_token 创建文档，文档属于用户而非应用

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

source "$SCRIPT_DIR/../common/api.sh"

if [[ $# -lt 1 || -z "${1:-}" ]]; then
	echo "[ERROR] document title is required" >&2
	echo "Usage: $(basename "$0") \"title\" [folder_token]" >&2
	exit 1
fi

title="$1"
folder_token="${2:-${FEISHU_DOC_FOLDER_TOKEN:-}}"

# 构建请求体
payload=$(jq -cn \
	--arg title "$title" \
	--arg folder_token "$folder_token" \
	'{title: $title} + (if ($folder_token | length) > 0 then {folder_token: $folder_token} else {} end)'
)

# 使用代理模式（user_access_token）创建文档，文档属于用户
resp=$(feishu_api_proxy POST "/docx/v1/documents" '{}' "$payload")

code=$(jq -r '.code // empty' <<<"$resp")
if [[ -n "$code" && "$code" != "0" ]]; then
	echo "Fail to create document: $resp" >&2
	exit 1
fi

# 如果配置了租户域名，添加完整 URL 到响应
tenant_domain="${FEISHU_TENANT_DOMAIN:-}"
if [[ -n "$tenant_domain" ]]; then
	doc_id=$(jq -r '.data.document.document_id // empty' <<<"$resp")
	if [[ -n "$doc_id" ]]; then
		doc_url="https://${tenant_domain}/docx/${doc_id}"
		resp=$(jq --arg url "$doc_url" '.data.document.url = $url' <<<"$resp")
	fi
fi

echo "$resp"
