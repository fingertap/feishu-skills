#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

require_bin() {
  local bin="$1"
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "[ERROR] required command not found: $bin" >&2
    exit 1
  fi
}

require_bin curl
require_bin jq

# Loads .env and exports FEISHU_APP_TOKEN (tenant_access_token)
source "$SCRIPT_DIR/auth.sh"
