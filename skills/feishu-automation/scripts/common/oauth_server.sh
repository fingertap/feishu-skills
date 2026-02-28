#!/usr/bin/env bash

# 一键 OAuth 授权
# 启动本地服务器接收回调，自动获取 token

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/../../.env"

PORT="${FEISHU_OAUTH_PORT:-9999}"
REDIRECT_URI="http://localhost:${PORT}/callback"

# 检查 python3
if ! command -v python3 &>/dev/null; then
  echo "[ERROR] python3 is required" >&2
  exit 1
fi

# 生成授权 URL
AUTH_URL="https://open.feishu.cn/open-apis/authen/v1/authorize?app_id=${FEISHU_APP_ID}&redirect_uri=${REDIRECT_URI}&scope=task:task:read%20task:task:write&state=feishu_auth"

echo "=========================================="
echo "飞书 OAuth 授权"
echo "=========================================="
echo ""
echo "请在浏览器中打开以下链接并授权："
echo ""
echo "$AUTH_URL"
echo ""
echo "等待授权回调..."
echo ""

# 创建临时 Python 服务器脚本
TEMP_SERVER=$(mktemp)
trap 'rm -f "$TEMP_SERVER"' EXIT
cat > "$TEMP_SERVER" << 'PYEOF'
import http.server
import urllib.parse
import sys
import json
import subprocess

PORT = int(sys.argv[1])
APP_ID = sys.argv[2]
APP_SECRET = sys.argv[3]
ENV_FILE = sys.argv[4]

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith('/callback'):
            query = urllib.parse.urlparse(self.path).query
            params = urllib.parse.parse_qs(query)

            if 'code' in params:
                code = params['code'][0]

                # 获取 tenant token
                import urllib.request
                tenant_req = urllib.request.Request(
                    'https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal',
                    data=json.dumps({'app_id': APP_ID, 'app_secret': APP_SECRET}).encode(),
                    headers={'Content-Type': 'application/json'}
                )
                tenant_resp = json.loads(urllib.request.urlopen(tenant_req).read())
                tenant_token = tenant_resp.get('tenant_access_token')

                # 用 code 换取 user token
                user_req = urllib.request.Request(
                    'https://open.feishu.cn/open-apis/authen/v1/oidc/access_token',
                    data=json.dumps({'grant_type': 'authorization_code', 'code': code}).encode(),
                    headers={
                        'Content-Type': 'application/json',
                        'Authorization': f'Bearer {tenant_token}'
                    }
                )
                user_resp = json.loads(urllib.request.urlopen(user_req).read())

                if user_resp.get('code') == 0:
                    data = user_resp.get('data', {})
                    access_token = data.get('access_token')
                    refresh_token = data.get('refresh_token')

                    # 追加到 .env
                    with open(ENV_FILE, 'a') as f:
                        f.write(f'\n# Feishu User Token (auto-generated)\n')
                        f.write(f'FEISHU_USER_ACCESS_TOKEN={access_token}\n')
                        f.write(f'FEISHU_USER_REFRESH_TOKEN={refresh_token}\n')

                    self.send_response(200)
                    self.send_header('Content-Type', 'text/html; charset=utf-8')
                    self.end_headers()
                    self.wfile.write('授权成功！Token 已保存到 .env 文件。可以关闭此页面。'.encode('utf-8'))

                    print(f'\n✅ 授权成功！Token 已自动保存到 .env')
                    print(f'   access_token: {access_token[:20]}...')
                    print(f'   refresh_token: {refresh_token[:20]}...')
                else:
                    self.send_response(400)
                    self.end_headers()
                    self.wfile.write(f'授权失败: {user_resp}'.encode())
                    print(f'❌ 授权失败: {user_resp}')
            else:
                self.send_response(400)
                self.end_headers()
                self.wfile.write(b'Missing code parameter')

            # 关闭服务器
            import threading
            threading.Thread(target=self.server.shutdown).start()
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, format, *args):
        pass  # 静默日志

with http.server.HTTPServer(('', PORT), Handler) as server:
    server.handle_request()
PYEOF

# 运行服务器
python3 "$TEMP_SERVER" "$PORT" "$FEISHU_APP_ID" "$FEISHU_APP_SECRET" "$SCRIPT_DIR/../../.env"

echo ""
echo "=========================================="
