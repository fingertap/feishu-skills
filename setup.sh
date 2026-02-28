#!/usr/bin/env bash
#
# Feishu Skills - Setup Script
# Checks dependencies, configures environment, and registers skills.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
SKILL_DIR="$SCRIPT_DIR/skills/feishu-automation"
ENV_FILE="$SKILL_DIR/.env"
ENV_EXAMPLE="$SKILL_DIR/.env.example"
CONTACTS_FILE="$SKILL_DIR/scripts/messages/contacts.conf"
CONTACTS_EXAMPLE="$SKILL_DIR/scripts/messages/contacts.conf.example"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[OK]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; }

echo ""
echo "=========================================="
echo "  Feishu Skills for Claude Code - Setup"
echo "=========================================="
echo ""

# --- Step 1: Check dependencies ---
info "Step 1/5: Checking dependencies..."

MISSING=()
for cmd in curl jq python3; do
    if command -v "$cmd" &>/dev/null; then
        success "$cmd found: $(command -v "$cmd")"
    else
        error "$cmd not found"
        MISSING+=("$cmd")
    fi
done

# Optional: check npx (needed for arch-vision)
if command -v npx &>/dev/null; then
    success "npx found (needed for arch-vision)"
else
    warn "npx not found - arch-vision skill will not work without it"
fi

if [[ ${#MISSING[@]} -gt 0 ]]; then
    error "Missing required dependencies: ${MISSING[*]}"
    echo "Please install them and re-run this script."
    exit 1
fi

echo ""

# --- Step 2: Configure .env ---
info "Step 2/5: Configuring Feishu credentials..."

if [[ -f "$ENV_FILE" ]]; then
    success ".env already exists at $ENV_FILE"
    source "$ENV_FILE"
    if [[ -n "${FEISHU_APP_ID:-}" && -n "${FEISHU_APP_SECRET:-}" ]]; then
        success "FEISHU_APP_ID and FEISHU_APP_SECRET are set"
    else
        warn "FEISHU_APP_ID or FEISHU_APP_SECRET is empty in .env"
        echo "  Please edit: $ENV_FILE"
    fi
else
    if [[ ! -f "$ENV_EXAMPLE" ]]; then
        error ".env.example not found at $ENV_EXAMPLE"
        exit 1
    fi

    echo ""
    echo "You need a Feishu app to use these skills."
    echo "If you don't have one, see: docs/feishu-app-setup.md"
    echo ""
    read -p "Enter your Feishu App ID (cli_xxx): " APP_ID
    read -p "Enter your Feishu App Secret: " APP_SECRET

    if [[ -z "$APP_ID" || -z "$APP_SECRET" ]]; then
        warn "Skipping .env creation (no credentials provided)"
        cp "$ENV_EXAMPLE" "$ENV_FILE"
        echo "  Created .env from template. Please edit: $ENV_FILE"
    else
        cat > "$ENV_FILE" << EOF
# Feishu App Credentials
FEISHU_APP_ID=${APP_ID}
FEISHU_APP_SECRET=${APP_SECRET}

# Proxy server (optional, for user_access_token APIs)
# FEISHU_PROXY_SERVER=https://your-server.com
# FEISHU_PROXY_SECRET=your-random-secret-key

# OAuth redirect URI (optional)
# FEISHU_REDIRECT_URI=https://your-server.com/feishu/callback

# Default task assignee (optional, your open_id)
# FEISHU_TASK_ASSIGNEE_ID=ou_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
# FEISHU_TASK_USER_ID_TYPE=open_id

# Default tasklist (optional)
# FEISHU_TASKLIST_GUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx

# Tenant domain (optional, for document URLs)
# FEISHU_TENANT_DOMAIN=xxx.feishu.cn
EOF
        success ".env created with your credentials"
    fi
fi

echo ""

# --- Step 3: Validate Feishu connection ---
info "Step 3/5: Testing Feishu API connection..."

if [[ -f "$ENV_FILE" ]]; then
    source "$ENV_FILE"
fi

if [[ -n "${FEISHU_APP_ID:-}" && -n "${FEISHU_APP_SECRET:-}" ]]; then
    resp=$(curl -sS -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
        -H "Content-Type: application/json" \
        -d "{\"app_id\": \"${FEISHU_APP_ID}\", \"app_secret\": \"${FEISHU_APP_SECRET}\"}" 2>/dev/null || echo '{"code":-1}')

    code=$(echo "$resp" | jq -r '.code' 2>/dev/null || echo "-1")
    if [[ "$code" == "0" ]]; then
        success "Feishu API connection successful"
    else
        msg=$(echo "$resp" | jq -r '.msg // "unknown error"' 2>/dev/null || echo "unknown error")
        error "Feishu API connection failed: $msg"
        echo "  Please check FEISHU_APP_ID and FEISHU_APP_SECRET in: $ENV_FILE"
    fi
else
    warn "Skipping API test (credentials not configured)"
fi

echo ""

# --- Step 4: Configure contacts ---
info "Step 4/5: Setting up contacts..."

if [[ -f "$CONTACTS_FILE" ]]; then
    success "contacts.conf already exists"
else
    cp "$CONTACTS_EXAMPLE" "$CONTACTS_FILE"
    success "Created contacts.conf from template"
    echo "  Edit it to add your contacts: $CONTACTS_FILE"
    echo "  Use 'bash $SKILL_DIR/scripts/messages/list_chats.sh' to find chat IDs"
    echo "  Use 'bash $SKILL_DIR/scripts/messages/list_chat_members.sh <chat_name>' to find user IDs"
fi

echo ""

# --- Step 5: Register with Claude Code ---
info "Step 5/5: Registering skills with Claude Code..."

CLAUDE_SKILLS_DIR="${HOME}/.claude/skills"

if [[ -d "$CLAUDE_SKILLS_DIR" ]] || command -v claude &>/dev/null; then
    mkdir -p "$CLAUDE_SKILLS_DIR"

    for skill in feishu-automation; do
        SKILL_SRC="$SCRIPT_DIR/skills/$skill"
        SKILL_DST="$CLAUDE_SKILLS_DIR/$skill"

        if [[ -L "$SKILL_DST" || -d "$SKILL_DST" ]]; then
            warn "$skill already registered at $SKILL_DST"
        else
            ln -s "$SKILL_SRC" "$SKILL_DST"
            success "Registered $skill -> $SKILL_DST"
        fi
    done
else
    warn "Claude Code skills directory not found (~/.claude/skills)"
    echo "  You can manually link the skills later:"
    echo ""
    for skill in feishu-automation; do
        echo "  ln -s $SCRIPT_DIR/skills/$skill ~/.claude/skills/$skill"
    done
fi

echo ""
echo "=========================================="
echo "  Setup complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. Edit contacts.conf to add your Feishu contacts"
echo "  2. Start using skills in Claude Code"
echo ""
echo "Test connection:"
echo "  bash $SKILL_DIR/scripts/common/status.sh"
echo ""
echo "Quick test - send a message:"
echo "  bash $SKILL_DIR/scripts/messages/send_msg.sh <recipient> \"Hello from Claude Code\""
echo ""
