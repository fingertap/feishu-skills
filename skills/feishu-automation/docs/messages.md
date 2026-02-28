# Messages (消息)

飞书消息 API 相关脚本，位于 `scripts/messages/` 目录。

## 检查联系人

联系人信息在 `scripts/messages/contacts.conf` 里可以找到。

## 联系人配置

配置文件 `scripts/messages/contacts.conf` 可以保存常用联系人和群聊的别名：

```conf
# 群聊
见闻分享=oc_xxx
工作群=oc_yyy

# 用户
张三=ou_xxx
```

配置后可以直接用别名发消息：
```bash
bash ./scripts/messages/send_msg.sh 见闻分享 "Hello"
bash ./scripts/messages/send_msg.sh 张三 "Hi"
```

## 获取当前用户信息

```bash
bash ./scripts/messages/get_user_info.sh
```

获取当前授权用户的 open_id 等信息（需要先完成 OAuth 授权）。

## 获取群聊列表

```bash
bash ./scripts/messages/list_chats.sh
```

列出机器人加入的所有群聊，显示格式：
```
[group] 群名称 | chat_id: oc_xxx
[topic_group] 话题群名称 | chat_id: oc_xxx | tag: topic_group
```

### 可选环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `FEISHU_PAGE_SIZE` | 每页数量 | 100 |
| `FEISHU_PAGE_TOKEN` | 分页 token | - |

## 发送消息

```bash
bash ./scripts/messages/send_msg.sh <receiver_id> <message> [reply_to_msg_id]
```

### 参数

| 参数 | 必需 | 说明 |
|------|------|------|
| `receiver_id` | ✓ | 接收者ID，支持 chat_id/open_id/user_id/email |
| `message` | ✓ | 消息内容 |
| `reply_to_msg_id` | | 要回复的消息ID (om_xxx)，回复后会在同一话题下 |

### ID 类型自动识别

脚本会根据 ID 前缀自动识别类型：

| 前缀 | 类型 | 说明 |
|------|------|------|
| `oc_*` | chat_id | 群聊 |
| `ou_*` | open_id | 用户 |
| `on_*` | union_id | 用户 |
| `*@*` | email | 邮箱 |
| 其他 | user_id | 用户ID |

### 示例

```bash
# 发送到群聊（话题群会创建新话题）
bash ./scripts/messages/send_msg.sh oc_xxx "Hello 群聊"

# 回复某条消息（话题群中会回复到同一话题下）
bash ./scripts/messages/send_msg.sh oc_xxx "回复这条消息" om_xxx

# 发送给个人
bash ./scripts/messages/send_msg.sh ou_xxx "Hello"
```

### 输出

发送成功后会返回：
```
Message sent successfully!
  message_id: om_xxx
  thread_id: omt_xxx (use this to reply to this topic)
```

> 话题群中发送消息会返回 `thread_id`，可用于后续回复该话题。

## 接收消息（WebSocket 长连接）

使用 WebSocket 长连接模式接收发给机器人的消息，无需公网服务器。

### 前置条件

1. 在飞书开放平台配置应用的**事件订阅**：
   - 进入应用管理 > 事件与回调 > 事件配置
   - 订阅方式选择「**使用长连接接收事件**」
   - 添加事件：`im.message.receive_v1`（接收消息）

2. 确保应用有「**读取用户发给机器人的单聊消息**」和「**接收群聊中@机器人消息事件**」权限

### 启动监听

```bash
# 正常启动
bash ./scripts/messages/listen.sh

# 调试模式（显示详细日志）
bash ./scripts/messages/listen.sh --debug

# 查看最近收到的消息
bash ./scripts/messages/listen.sh --list
```

### 或直接使用 Python

```bash
cd server
pip install lark-oapi>=1.4.0
python ws_client.py
```

### 消息存储

收到的消息会自动保存到 `server/messages/recent.json`，保留最近 100 条。

### 在代码中集成

```python
from ws_client import start_client_thread, set_message_callback

# 设置自定义回调
def my_handler(msg):
    print(f"收到消息: {msg['content']}")
    # 可以在这里触发自动回复等逻辑

set_message_callback(my_handler)

# 后台启动（非阻塞）
client = start_client_thread()

# 你的其他代码...
```

### 消息格式

收到的消息包含以下字段：

| 字段 | 说明 |
|------|------|
| `message_id` | 消息 ID (om_xxx) |
| `chat_id` | 会话 ID (oc_xxx) |
| `chat_type` | 会话类型: p2p (私聊) / group (群聊) |
| `msg_type` | 消息类型: text/image/file/audio/post 等 |
| `content` | 解析后的消息内容 |
| `sender` | 发送者信息 (open_id, sender_type) |
| `mentions` | @提及列表 |
| `thread_id` | 话题 ID（话题群中） |

### 注意事项

- 长连接模式**不支持**按钮点击回调，需要按钮交互请使用 Webhook 模式
- 运行环境需能访问公网（不需要公网 IP）
- lark-oapi 仅支持 Protobuf 3，可能与部分库冲突

## 脚本列表

| 脚本 | 说明 |
|------|------|
| `listen.sh` | WebSocket 长连接监听消息 |
| `list_chats.sh` | 获取机器人所在的群聊列表 |
| `get_user_info.sh` | 获取当前授权用户信息 |
| `send_msg.sh` | 发送文本消息（支持别名） |
| `contacts.conf` | 联系人别名配置文件 |
