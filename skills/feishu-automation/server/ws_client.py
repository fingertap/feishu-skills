#!/usr/bin/env python3
"""
飞书 WebSocket 长连接客户端
用于接收发给机器人的消息

启动: python ws_client.py
"""

import os
import json
import threading
import time
from pathlib import Path
from datetime import datetime
from typing import Callable, Optional
from dotenv import load_dotenv

import lark_oapi as lark
from lark_oapi.api.im.v1 import P2ImMessageReceiveV1

# 加载 .env
ENV_FILE = Path(__file__).parent / ".env"
load_dotenv(ENV_FILE)

# 配置
APP_ID = os.getenv("FEISHU_APP_ID", "")
APP_SECRET = os.getenv("FEISHU_APP_SECRET", "")

# 消息存储目录
MESSAGES_DIR = Path(__file__).parent / "messages"
MESSAGES_DIR.mkdir(exist_ok=True)

# 最近消息文件（保存最近 100 条）
RECENT_MESSAGES_FILE = MESSAGES_DIR / "recent.json"

# 全局消息处理回调
_message_callback: Optional[Callable] = None


def load_recent_messages() -> list:
    """加载最近的消息"""
    if RECENT_MESSAGES_FILE.exists():
        try:
            return json.loads(RECENT_MESSAGES_FILE.read_text())
        except Exception:
            pass
    return []


def save_message(msg: dict):
    """保存消息到文件"""
    messages = load_recent_messages()
    messages.append(msg)
    # 只保留最近 100 条
    if len(messages) > 100:
        messages = messages[-100:]
    RECENT_MESSAGES_FILE.write_text(json.dumps(messages, ensure_ascii=False, indent=2))


def parse_message_content(msg_type: str, content: str) -> dict:
    """解析消息内容"""
    try:
        content_obj = json.loads(content)
        if msg_type == "text":
            return {"type": "text", "text": content_obj.get("text", "")}
        elif msg_type == "image":
            return {"type": "image", "image_key": content_obj.get("image_key", "")}
        elif msg_type == "file":
            return {"type": "file", "file_key": content_obj.get("file_key", ""), "file_name": content_obj.get("file_name", "")}
        elif msg_type == "audio":
            return {"type": "audio", "file_key": content_obj.get("file_key", "")}
        elif msg_type == "post":
            return {"type": "post", "title": content_obj.get("title", ""), "content": content_obj.get("content", [])}
        elif msg_type == "interactive":
            return {"type": "interactive", "card": content_obj}
        else:
            return {"type": msg_type, "raw": content_obj}
    except Exception:
        return {"type": msg_type, "raw": content}


def do_p2_im_message_receive_v1(data: P2ImMessageReceiveV1) -> None:
    """处理接收到的消息事件"""
    try:
        event = data.event
        message = event.message
        sender = event.sender

        # 提取消息信息
        msg_data = {
            "timestamp": datetime.now().isoformat(),
            "message_id": message.message_id,
            "chat_id": message.chat_id,
            "chat_type": message.chat_type,  # p2p / group
            "msg_type": message.message_type,
            "content": parse_message_content(message.message_type, message.content),
            "sender": {
                "sender_id": sender.sender_id.open_id if sender.sender_id else None,
                "sender_type": sender.sender_type,  # user / app
                "tenant_key": sender.tenant_key,
            },
            "mentions": [],
            "parent_id": message.parent_id,
            "root_id": message.root_id,
            "thread_id": message.thread_id,
        }

        # 处理 @mentions
        if message.mentions:
            for m in message.mentions:
                msg_data["mentions"].append({
                    "key": m.key,
                    "id": m.id.open_id if m.id else None,
                    "name": m.name,
                    "tenant_key": m.tenant_key,
                })

        # 保存消息
        save_message(msg_data)

        # 打印消息
        print_message(msg_data)

        # 调用自定义回调
        if _message_callback:
            try:
                _message_callback(msg_data)
            except Exception as e:
                print(f"[ERROR] Message callback failed: {e}")

    except Exception as e:
        print(f"[ERROR] Failed to process message: {e}")
        import traceback
        traceback.print_exc()


def print_message(msg: dict):
    """格式化打印消息"""
    timestamp = msg["timestamp"]
    chat_type = "私聊" if msg["chat_type"] == "p2p" else "群聊"
    msg_type = msg["msg_type"]
    content = msg["content"]

    print(f"\n{'='*60}")
    print(f"[{timestamp}] 新消息 ({chat_type})")
    print(f"  消息ID: {msg['message_id']}")
    print(f"  会话ID: {msg['chat_id']}")
    print(f"  发送者: {msg['sender']['sender_id']} ({msg['sender']['sender_type']})")

    if msg_type == "text":
        print(f"  内容: {content.get('text', '')}")
    elif msg_type == "image":
        print(f"  [图片] image_key: {content.get('image_key', '')}")
    elif msg_type == "file":
        print(f"  [文件] {content.get('file_name', '')} (key: {content.get('file_key', '')})")
    elif msg_type == "audio":
        print(f"  [语音] file_key: {content.get('file_key', '')}")
    elif msg_type == "post":
        print(f"  [富文本] 标题: {content.get('title', '')}")
    else:
        print(f"  [{msg_type}] {json.dumps(content, ensure_ascii=False)[:100]}")

    if msg["mentions"]:
        mentions_str = ", ".join([f"@{m['name']}" for m in msg["mentions"]])
        print(f"  @提及: {mentions_str}")

    print(f"{'='*60}\n")


def set_message_callback(callback: Callable):
    """设置消息处理回调函数"""
    global _message_callback
    _message_callback = callback


class FeishuWSClient:
    """飞书 WebSocket 客户端封装"""

    def __init__(self, app_id: str = None, app_secret: str = None, log_level=None):
        self.app_id = app_id or APP_ID
        self.app_secret = app_secret or APP_SECRET
        self.log_level = log_level or lark.LogLevel.INFO
        self._client = None
        self._thread = None
        self._running = False

        if not self.app_id or not self.app_secret:
            raise ValueError("FEISHU_APP_ID and FEISHU_APP_SECRET must be set")

    def _build_event_handler(self):
        """构建事件处理器"""
        return (
            lark.EventDispatcherHandler.builder("", "")
            .register_p2_im_message_receive_v1(do_p2_im_message_receive_v1)
            .build()
        )

    def start(self, blocking: bool = True):
        """启动 WebSocket 客户端

        Args:
            blocking: 是否阻塞当前线程
        """
        if self._running:
            print("[WARN] Client is already running")
            return

        event_handler = self._build_event_handler()

        self._client = lark.ws.Client(
            self.app_id,
            self.app_secret,
            event_handler=event_handler,
            log_level=self.log_level,
        )

        self._running = True

        print(f"[INFO] Starting Feishu WebSocket client...")
        print(f"[INFO] App ID: {self.app_id[:10]}...")
        print(f"[INFO] Messages will be saved to: {MESSAGES_DIR}")
        print(f"[INFO] Press Ctrl+C to stop\n")

        if blocking:
            try:
                self._client.start()
            except KeyboardInterrupt:
                print("\n[INFO] Shutting down...")
                self._running = False
        else:
            self._thread = threading.Thread(target=self._client.start, daemon=True)
            self._thread.start()

    def start_in_thread(self):
        """在后台线程中启动"""
        self.start(blocking=False)

    def is_running(self) -> bool:
        """检查是否正在运行"""
        return self._running


def create_client(app_id: str = None, app_secret: str = None) -> FeishuWSClient:
    """创建飞书 WebSocket 客户端实例"""
    return FeishuWSClient(app_id, app_secret)


def start_client(blocking: bool = True):
    """快速启动客户端"""
    client = create_client()
    client.start(blocking=blocking)
    return client


def start_client_thread() -> FeishuWSClient:
    """在后台线程启动客户端（供其他模块集成使用）"""
    client = create_client()
    client.start_in_thread()
    return client


# 命令行入口
if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="飞书 WebSocket 长连接客户端")
    parser.add_argument("--debug", action="store_true", help="启用调试日志")
    parser.add_argument("--list", action="store_true", help="列出最近收到的消息")
    args = parser.parse_args()

    if args.list:
        messages = load_recent_messages()
        if not messages:
            print("暂无消息记录")
        else:
            print(f"最近 {len(messages)} 条消息:\n")
            for msg in messages[-10:]:  # 只显示最近 10 条
                print_message(msg)
    else:
        log_level = lark.LogLevel.DEBUG if args.debug else lark.LogLevel.INFO
        client = FeishuWSClient(log_level=log_level)
        client.start()
