#!/bin/bash
#
# 启动飞书消息监听（WebSocket 长连接）
# 用于接收发给机器人的消息
#
# 用法:
#   ./listen.sh          # 正常启动
#   ./listen.sh --debug  # 调试模式
#   ./listen.sh --list   # 查看最近收到的消息
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMON_DIR="$SCRIPT_DIR/../common"
SERVER_DIR="$SCRIPT_DIR/../../server"

# 加载通用函数
source "$COMMON_DIR/sanity_check.sh"

# 检查 Python 和依赖
check_python() {
    if ! command -v python3 &> /dev/null; then
        echo "Error: python3 is required"
        exit 1
    fi

    # 检查 lark-oapi 是否安装
    if ! python3 -c "import lark_oapi" 2>/dev/null; then
        echo "Installing lark-oapi SDK..."
        python3 -m pip install "lark-oapi>=1.4.0"
    fi
}

# 主函数
main() {
    check_python

    # 切换到 server 目录（确保 .env 被正确加载）
    cd "$SERVER_DIR"

    # 启动 WebSocket 客户端
    python3 ws_client.py "$@"
}

main "$@"
