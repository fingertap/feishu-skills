#!/usr/bin/env bash

# 飞书 API 调用封装
# 支持混合模式：大部分 API 直接调用，部分需要 user_access_token 的 API 通过代理
#
# 混合模式逻辑:
#   - 需要 user_access_token 的 API（如列表查询）→ 自动走代理
#   - 其他 API（如创建、更新、删除）→ 直接调用
#
# 使用方式:
#   source api.sh
#   feishu_api GET "/task/v2/tasks" '{"page_size": 50}'
#   feishu_api POST "/task/v2/tasks" '' '{"summary": "test"}'

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../../.env"

FEISHU_API_BASE="https://open.feishu.cn/open-apis"

# 需要 user_access_token 的 API 路径模式（正则表达式）
# 这些 API 必须通过代理服务器调用
# 策略: tenant_token by default, proxy (user_token) for task writes, section ops, and doc creation/mutation
PROXY_REQUIRED_PATTERNS=(
  # --- Task 读取 ---
  "^GET /task/v2/tasks$"                  # 列出任务
  "^GET /task/v2/tasklists$"              # 列出任务清单
  # --- Task 写入 ---
  "^POST /task/v2/tasks$"                 # 创建任务
  "^POST /task/v2/tasks/.*/subtasks$"     # 创建子任务
  "^PATCH /task/v2/tasks/"                # 更新任务
  "^DELETE /task/v2/tasks/"               # 删除任务
  # --- Task 成员/清单关联 ---
  "^POST .*/add_members$"                 # 添加成员
  "^POST .*/remove_members$"              # 移除成员
  "^POST .*/add_tasklist$"                # 添加到任务清单
  "^POST .*/remove_tasklist$"             # 从任务清单移除
  # --- Section 操作 ---
  "^POST /task/v2/sections$"              # 创建自定义分组
  "^GET /task/v2/sections"                # 列出/获取自定义分组
  "^PATCH /task/v2/sections/"             # 更新自定义分组
  "^DELETE /task/v2/sections/"            # 删除自定义分组
  # --- Doc 创建/变更 ---
  "^POST /docx/v1/documents$"            # 创建文档
  "^POST .*/children$"                    # 创建子块
  "^DELETE .*/batch_delete$"              # 批量删除块
  "^PATCH .*/blocks/"                     # 更新块
)

# 检查是否需要通过代理
_requires_proxy() {
  local method="$1"
  local path="$2"
  local request_pattern="$method $path"

  for pattern in "${PROXY_REQUIRED_PATTERNS[@]}"; do
    if [[ "$request_pattern" =~ $pattern ]]; then
      return 0  # 需要代理
    fi
  done
  return 1  # 不需要代理
}

# 通过代理服务器调用
_call_via_proxy() {
  local method="$1"
  local path="$2"
  local params="${3:-}"
  local body="${4:-}"

  local payload
  payload=$(jq -cn \
    --arg method "$method" \
    --arg path "$path" \
    --argjson params "${params:-null}" \
    --argjson body "${body:-null}" \
    '{method: $method, path: $path} + (if $params then {params: $params} else {} end) + (if $body then {body: $body} else {} end)'
  )

  curl -sS -X POST "${FEISHU_PROXY_SERVER}/feishu/api" \
    -H "Content-Type: application/json" \
    -H "X-Secret: ${FEISHU_PROXY_SECRET}" \
    -d "$payload"
}

# 直接调用飞书 API
_call_direct() {
  local method="$1"
  local path="$2"
  local params="${3:-}"
  local body="${4:-}"

  # 确保有 token
  source "$SCRIPT_DIR/sanity_check.sh"

  local url="${FEISHU_API_BASE}${path}"

  # 添加 query params
  if [[ -n "$params" && "$params" != "null" && "$params" != "{}" ]]; then
    local query_string
    query_string=$(echo "$params" | jq -r 'to_entries | map("\(.key)=" + (.value | tostring | @uri)) | join("&")')
    url="${url}?${query_string}"
  fi

  if [[ "$method" == "GET" ]]; then
    curl -sS -X GET "$url" \
      -H "Content-Type: application/json" \
      -H "Authorization: Bearer ${FEISHU_APP_TOKEN}"
  else
    curl -sS -X "$method" "$url" \
      -H "Content-Type: application/json" \
      -H "Authorization: Bearer ${FEISHU_APP_TOKEN}" \
      -d "${body:-{}}"
  fi
}

# 主函数 - 混合模式
feishu_api() {
  local method="$1"
  local path="$2"
  local params="${3:-}"
  local body="${4:-}"

  # 检查是否需要代理
  if _requires_proxy "$method" "$path"; then
    # 需要 user_access_token，必须通过代理
    if [[ -z "${FEISHU_PROXY_SERVER:-}" || -z "${FEISHU_PROXY_SECRET:-}" ]]; then
      echo '{"error": "此 API 需要用户授权，请配置 FEISHU_PROXY_SERVER 和 FEISHU_PROXY_SECRET"}' >&2
      return 1
    fi
    _call_via_proxy "$method" "$path" "$params" "$body"
  else
    # 不需要代理，直接调用
    _call_direct "$method" "$path" "$params" "$body"
  fi
}

# 强制通过代理调用（用于手动指定）
feishu_api_proxy() {
  local method="$1"
  local path="$2"
  local params="${3:-}"
  local body="${4:-}"

  if [[ -z "${FEISHU_PROXY_SERVER:-}" || -z "${FEISHU_PROXY_SECRET:-}" ]]; then
    echo '{"error": "代理模式需要配置 FEISHU_PROXY_SERVER 和 FEISHU_PROXY_SECRET"}' >&2
    return 1
  fi
  _call_via_proxy "$method" "$path" "$params" "$body"
}

# 强制直接调用（用于手动指定）
feishu_api_direct() {
  local method="$1"
  local path="$2"
  local params="${3:-}"
  local body="${4:-}"

  _call_direct "$method" "$path" "$params" "$body"
}

# 导出函数
export -f feishu_api feishu_api_proxy feishu_api_direct _call_via_proxy _call_direct _requires_proxy
