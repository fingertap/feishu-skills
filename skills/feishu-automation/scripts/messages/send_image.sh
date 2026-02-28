#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
MESSAGES_DIR="$SCRIPT_DIR"
CONTACTS_FILE="$SCRIPT_DIR/contacts.conf"

source "$SCRIPT_DIR/../common/api.sh"
source "$SCRIPT_DIR/../common/message_helpers.sh"

usage() {
  cat <<EOF >&2
Usage: $(basename "$0") <receiver_id> <image_path> [reply_to_msg_id]

Arguments:
  receiver_id       接收者ID (chat_id/open_id/user_id/email) 或别名
  image_path        图片文件路径
  reply_to_msg_id   [可选] 要回复的消息ID (om_xxx)

Examples:
  # 发送图片到群聊
  $(basename "$0") oc_xxx /path/to/image.png

  # 发送图片给个人
  $(basename "$0") ou_xxx /path/to/image.jpg

  # 回复某条消息并附带图片
  $(basename "$0") oc_xxx /path/to/image.png om_xxx

ID类型自动识别:
  oc_*  → chat_id (群聊)
  ou_*  → open_id (用户)
  on_*  → union_id (用户)
  *@*   → email (邮箱)
  其他  → user_id
EOF
  exit 1
}

# 参数检查
if [[ $# -lt 2 ]]; then
  usage
fi

RECEIVER_INPUT="$1"
IMAGE_PATH="$2"
REPLY_TO_MSG_ID="${3:-}"

if [[ -z "$RECEIVER_INPUT" || -z "$IMAGE_PATH" ]]; then
  usage
fi

if [[ ! -f "$IMAGE_PATH" ]]; then
  echo "[ERROR] Image file not found: $IMAGE_PATH" >&2
  exit 1
fi

RECEIVER_ID=$(resolve_alias "$RECEIVER_INPUT" "$CONTACTS_FILE")

RECEIVER_ID_TYPE=$(detect_id_type "$RECEIVER_ID")

# 1. 上传图片获取 image_key
echo "[INFO] Uploading image..." >&2
image_key=$("$MESSAGES_DIR/upload_image.sh" "$IMAGE_PATH" "message")

if [[ -z "$image_key" ]]; then
  echo "[ERROR] Failed to upload image" >&2
  exit 1
fi

echo "[INFO] Image uploaded successfully, image_key: $image_key" >&2

# 2. 发送图片消息
# 构建 payload
content=$(jq -cn --arg image_key "$image_key" '{image_key: $image_key}')

if [[ -n "$REPLY_TO_MSG_ID" ]]; then
  # 回复特定消息
  payload=$(jq -cn \
    --arg content "$content" \
    --arg uuid "$(uuidgen 2>/dev/null || cat /proc/sys/kernel/random/uuid)" \
    '{msg_type: "image", content: $content, uuid: $uuid}'
  )
  resp=$(feishu_api POST "/im/v1/messages/${REPLY_TO_MSG_ID}/reply" '' "$payload")
else
  payload=$(jq -cn \
    --arg rid "$RECEIVER_ID" \
    --arg content "$content" \
    '{receive_id: $rid, msg_type: "image", content: $content}'
  )
  params=$(jq -cn --arg receive_id_type "$RECEIVER_ID_TYPE" '{receive_id_type: $receive_id_type}')
  resp=$(feishu_api POST "/im/v1/messages" "$params" "$payload")
fi

code=$(jq -r '.code' <<<"$resp")
if [[ "$code" != "0" ]]; then
  echo "Failed to send image message: $resp" >&2
  exit 1
fi

# 输出有用信息
msg_id=$(jq -r '.data.message_id // empty' <<<"$resp")
thread_id=$(jq -r '.data.thread_id // empty' <<<"$resp")

echo "Image message sent successfully!"
[[ -n "$msg_id" ]] && echo "  message_id: $msg_id" || true
[[ -n "$thread_id" ]] && echo "  thread_id: $thread_id" || true
