#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../../.env"

if [[ -z "${FEISHU_APP_ID:-}" ]]; then
  echo "[ERROR] FEISHU_APP_ID is not set or empty" >&2
  exit 1
fi

if [[ -z "${FEISHU_APP_SECRET:-}" ]]; then
  echo "[ERROR] FEISHU_APP_SECRET is not set or empty" >&2
  exit 1
fi

TOKEN_TTL=$((90 * 60))  # 90 minutes
TENANT_TOKEN_URL=https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal
USER_TOKEN_URL=https://open.feishu.cn/open-apis/authen/v1/oidc/access_token
USER_REFRESH_URL=https://open.feishu.cn/open-apis/authen/v1/oidc/refresh_access_token

# Get tenant access token (for app-level operations)
update_tenant_token() {
  local resp code new_token
  resp=$(curl -sS -X POST "$TENANT_TOKEN_URL" \
    -H "Content-Type: application/json" \
    -d "{
      \"app_id\": \"${FEISHU_APP_ID}\",
      \"app_secret\": \"${FEISHU_APP_SECRET}\"
    }"
  )

  code=$(jq -r '.code' <<<"$resp")
  if [[ "$code" != "0" ]]; then
    echo "Fail to get tenant token: $resp" >&2
    exit 1
  fi

  new_token=$(jq -r '.tenant_access_token' <<<"$resp")
  if [[ -z "$new_token" || "$new_token" == "null" ]]; then
    echo "Fail to get tenant token: $resp" >&2
    exit 1
  fi

  export FEISHU_APP_TOKEN="$new_token"
  export FEISHU_APP_TOKEN_CREATE_TIME=$(date +%s)
}

# Refresh user access token using refresh_token
refresh_user_token() {
  local resp code new_token new_refresh
  resp=$(curl -sS -X POST "$USER_REFRESH_URL" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer ${FEISHU_APP_TOKEN}" \
    -d "{
      \"grant_type\": \"refresh_token\",
      \"refresh_token\": \"${FEISHU_USER_REFRESH_TOKEN}\"
    }"
  )

  code=$(jq -r '.code' <<<"$resp")
  if [[ "$code" != "0" ]]; then
    echo "[WARN] Failed to refresh user token: $resp" >&2
    return 1
  fi

  new_token=$(jq -r '.data.access_token' <<<"$resp")
  new_refresh=$(jq -r '.data.refresh_token' <<<"$resp")

  if [[ -n "$new_token" && "$new_token" != "null" ]]; then
    export FEISHU_USER_ACCESS_TOKEN="$new_token"
    export FEISHU_USER_ACCESS_TOKEN_TIME=$(date +%s)
    # Update refresh token if provided
    if [[ -n "$new_refresh" && "$new_refresh" != "null" ]]; then
      export FEISHU_USER_REFRESH_TOKEN="$new_refresh"
    fi
    return 0
  fi
  return 1
}

# Always get tenant token first (needed for some operations)
if [[ -z "${FEISHU_APP_TOKEN:-}" || -z "${FEISHU_APP_TOKEN_CREATE_TIME:-}" ]]; then
  update_tenant_token
fi

now=$(date +%s)
if (( now - ${FEISHU_APP_TOKEN_CREATE_TIME:-0} > TOKEN_TTL )); then
  update_tenant_token
fi

# If user access token is configured, use it and try to refresh if needed
if [[ -n "${FEISHU_USER_ACCESS_TOKEN:-}" ]]; then
  # Check if user token might be expired (2 hours = 7200 seconds)
  user_token_age=$(( now - ${FEISHU_USER_ACCESS_TOKEN_TIME:-0} ))
  if (( user_token_age > 7000 )) && [[ -n "${FEISHU_USER_REFRESH_TOKEN:-}" ]]; then
    refresh_user_token || true
  fi
  # Use user token as the primary token for API calls
  export FEISHU_APP_TOKEN="$FEISHU_USER_ACCESS_TOKEN"
fi
