#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
ROOT_DIR="$SCRIPT_DIR/.."
ENV_FILE="$ROOT_DIR/.env"
ENV_EXAMPLE="$ROOT_DIR/.env.example"
CONTACTS_FILE="$SCRIPT_DIR/messages/contacts.conf"
CONTACTS_EXAMPLE="$SCRIPT_DIR/messages/contacts.conf.example"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

info() { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; }

echo ""
echo "=========================================="
echo "  飞书自动化工具 - 初始化向导"
echo "=========================================="
echo ""

# Step 1: 检查 .env 文件
info "Step 1: 检查环境配置..."

if [[ ! -f "$ENV_FILE" ]]; then
  warn ".env 文件不存在"

  if [[ -f "$ENV_EXAMPLE" ]]; then
    echo ""
    echo "请按以下步骤配置:"
    echo "  1. 打开 https://open.feishu.cn/app 创建应用"
    echo "  2. 复制 App ID 和 App Secret"
    echo "  3. 编辑 .env 文件填入配置"
    echo ""
    read -p "是否从模板创建 .env 文件? [Y/n] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
      cp "$ENV_EXAMPLE" "$ENV_FILE"
      success "已创建 .env 文件，请编辑填入你的配置"
      echo ""
      echo "  vim $ENV_FILE"
      echo ""
      echo "配置完成后请重新运行此脚本。"
      exit 0
    fi
  else
    error "找不到 .env.example 模板文件"
    exit 1
  fi
else
  success ".env 文件已存在"
fi

# Step 2: 验证飞书配置
info "Step 2: 验证飞书 API 连接..."

source "$ENV_FILE"

if [[ -z "${FEISHU_APP_ID:-}" || -z "${FEISHU_APP_SECRET:-}" ]]; then
  error "FEISHU_APP_ID 或 FEISHU_APP_SECRET 未配置"
  echo "请编辑 .env 文件填入飞书应用凭证"
  exit 1
fi

# 尝试获取 tenant_access_token
resp=$(curl -sS -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
  -H "Content-Type: application/json" \
  -d "$(jq -cn --arg id "$FEISHU_APP_ID" --arg secret "$FEISHU_APP_SECRET" '{app_id: $id, app_secret: $secret}')"
)

code=$(jq -r '.code' <<<"$resp")
if [[ "$code" != "0" ]]; then
  error "飞书 API 连接失败: $(jq -r '.msg' <<<"$resp")"
  echo "请检查 FEISHU_APP_ID 和 FEISHU_APP_SECRET 是否正确"
  exit 1
fi

FEISHU_APP_TOKEN=$(jq -r '.tenant_access_token' <<<"$resp")
success "飞书 API 连接成功"

# Step 3: 检查联系人配置
info "Step 3: 检查联系人配置..."

if [[ ! -f "$CONTACTS_FILE" ]]; then
  warn "contacts.conf 文件不存在"

  if [[ -f "$CONTACTS_EXAMPLE" ]]; then
    cp "$CONTACTS_EXAMPLE" "$CONTACTS_FILE"
    success "已创建 contacts.conf 文件"
  else
    echo "# 飞书联系人配置" > "$CONTACTS_FILE"
    echo "# 格式: 别名=ID" >> "$CONTACTS_FILE"
    success "已创建空的 contacts.conf 文件"
  fi
else
  success "contacts.conf 文件已存在"
fi

# Step 4: 获取群聊列表
info "Step 4: 获取群聊列表..."

chats_resp=$(curl -sS "https://open.feishu.cn/open-apis/im/v1/chats?page_size=50" \
  -H "Authorization: Bearer ${FEISHU_APP_TOKEN}" 2>/dev/null || echo '{"code":1}')

chats_code=$(jq -r '.code' <<<"$chats_resp")
if [[ "$chats_code" == "0" ]]; then
  chat_count=$(jq -r '.data.items | length' <<<"$chats_resp")
  if [[ "$chat_count" -gt 0 ]]; then
    success "找到 $chat_count 个群聊"
    echo ""
    echo "群聊列表:"
    echo "$chats_resp" | jq -r '.data.items[] | "  - \(.name): \(.chat_id)"'
    echo ""

    # 询问是否添加到 contacts.conf
    read -p "是否将这些群聊添加到联系人配置? [Y/n] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
      echo "" >> "$CONTACTS_FILE"
      echo "# === 群聊 ===" >> "$CONTACTS_FILE"
      echo "$chats_resp" | jq -r '.data.items[] | "\(.name)=\(.chat_id)"' >> "$CONTACTS_FILE"
      success "已添加群聊到 contacts.conf"
    fi
  else
    warn "未找到任何群聊，请先将机器人添加到群聊中"
  fi
else
  warn "获取群聊列表失败 (可能需要 im:chat:readonly 权限)"
  echo "请在飞书开放平台添加权限后重试"
fi

# Step 5: 用户配置
info "Step 5: 用户配置..."

if [[ -n "${FEISHU_TASK_ASSIGNEE_ID:-}" ]]; then
  echo ""
  read -p "你的名字是? (用于联系人配置) " username
  if [[ -n "$username" ]]; then
    echo "" >> "$CONTACTS_FILE"
    echo "# === 用户 ===" >> "$CONTACTS_FILE"
    echo "${username}=${FEISHU_TASK_ASSIGNEE_ID}" >> "$CONTACTS_FILE"
    success "已添加 $username 到联系人配置"
  fi
else
  warn "未配置 FEISHU_TASK_ASSIGNEE_ID"
  echo "如需配置你的 open_id，请完成 OAuth 授权后运行:"
  echo "  bash ./scripts/messages/get_user_info.sh"
fi

# 完成
echo ""
echo "=========================================="
echo "  初始化完成!"
echo "=========================================="
echo ""
echo "你现在可以使用以下命令:"
echo ""
echo "  # 发送消息到群聊"
echo "  bash ./scripts/messages/send_msg.sh <群名或chat_id> \"消息内容\""
echo ""
echo "  # 查看群聊列表"
echo "  bash ./scripts/messages/list_chats.sh"
echo ""
echo "  # 查看联系人配置"
echo "  cat ./scripts/messages/contacts.conf"
echo ""
