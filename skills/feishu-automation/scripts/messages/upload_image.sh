#!/usr/bin/env bash

# NOTE: This script uses raw curl instead of feishu_api because the image upload
# API requires multipart/form-data (-F flags), which feishu_api does not support.
# feishu_api only handles JSON Content-Type requests.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../common/api.sh"

usage() {
  cat <<EOF >&2
Usage: $(basename "$0") <image_path> <image_type>

Arguments:
  image_path    图片文件路径
  image_type    图片类型 (message 或 avatar)

Examples:
  $(basename "$0") /path/to/image.png message
  $(basename "$0") /path/to/avatar.jpg avatar
EOF
  exit 1
}

# 参数检查
if [[ $# -lt 2 ]]; then
  usage
fi

IMAGE_PATH="$1"
IMAGE_TYPE="$2"

if [[ ! -f "$IMAGE_PATH" ]]; then
  echo "[ERROR] Image file not found: $IMAGE_PATH" >&2
  exit 1
fi

if [[ "$IMAGE_TYPE" != "message" && "$IMAGE_TYPE" != "avatar" ]]; then
  echo "[ERROR] image_type must be 'message' or 'avatar'" >&2
  exit 1
fi

# Ensure token is available (api.sh sources .env; sanity_check runs inside _call_direct)
source "$SCRIPT_DIR/../common/sanity_check.sh"

if [[ -z "${FEISHU_APP_TOKEN:-}" ]]; then
  echo "[ERROR] FEISHU_APP_TOKEN is not set; token fetch may have failed" >&2
  exit 1
fi

URL="https://open.feishu.cn/open-apis/im/v1/images"

# Raw curl required: multipart/form-data upload not supported by feishu_api
resp=$(curl -sS -X POST "$URL" \
  -H "Authorization: Bearer ${FEISHU_APP_TOKEN}" \
  -F "image_type=${IMAGE_TYPE}" \
  -F "image=@${IMAGE_PATH}"
)

code=$(jq -r '.code' <<<"$resp")
if [[ "$code" != "0" ]]; then
  echo "Failed to upload image: $resp" >&2
  exit 1
fi

# 输出 image_key
image_key=$(jq -r '.data.image_key // empty' <<<"$resp")

if [[ -z "$image_key" ]]; then
  echo "Failed to get image_key from response: $resp" >&2
  exit 1
fi

echo "$image_key"
