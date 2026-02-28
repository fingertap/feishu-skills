# Common (通用脚本)

通用脚本位于 `scripts/common/` 目录，提供认证、API 调用和基础检查功能。

## API 调用模式

系统支持**混合模式**，自动根据 API 类型选择最佳调用方式：

| API 类型 | 调用方式 | 说明 |
|----------|----------|------|
| 大部分操作 | 代理调用 | 使用 user_access_token（推荐） |
| 只读查询 | 直接调用 | 使用 tenant_access_token |

### 需要代理的操作

以下操作需要用户授权，通过代理服务器调用（user_access_token）：

- 任务：创建、更新、删除、添加成员、列表查询
- 清单：添加任务到清单、列表查询
- 未来：消息回复等 API

> **重要**: 使用 user_access_token 可以确保用户对任务和清单有完整的操作权限。

### API 封装 (api.sh)

统一的 API 调用接口，自动判断调用模式：

```bash
source scripts/common/api.sh

# 自动模式（推荐）- 系统自动判断走直接还是代理
feishu_api GET "/task/v2/tasks" '{"page_size": 50}'
feishu_api POST "/task/v2/tasks" '' '{"summary": "test"}'

# 强制代理模式
feishu_api_proxy GET "/some/api" '{}' '{}'

# 强制直接模式
feishu_api_direct GET "/some/api" '{}' '{}'
```

## 认证 (auth.sh)

自动获取和刷新飞书 `tenant_access_token`。

- Token 有效期：90分钟
- 自动刷新：过期后自动重新获取

## 依赖检查 (sanity_check.sh)

检查必需的命令行工具并加载认证：
- `curl` - HTTP 请求
- `jq` - JSON 解析

## 状态检查 (status.sh)

```bash
bash ./scripts/common/status.sh
```

## 环境变量配置

### 直接模式（必需）

在项目根目录的 `.env` 文件中配置：

```bash
FEISHU_APP_ID=your_app_id
FEISHU_APP_SECRET=your_app_secret
```

### 代理模式（列表查询需要）

```bash
FEISHU_PROXY_SERVER=https://your-server.com
FEISHU_PROXY_SECRET=your-random-secret-key
```

### 可选环境变量

| 变量 | 说明 |
|------|------|
| `FEISHU_MSG_RECEIVER_ID` | 消息接收者ID |
| `FEISHU_MSG_RECEIVER_ID_TYPE` | 消息接收者ID类型 |
| `FEISHU_TASK_ASSIGNEE_ID` | 任务默认执行者ID |
| `FEISHU_TASK_USER_ID_TYPE` | 任务用户ID类型 |
| `FEISHU_TASKLIST_GUID` | 用于过滤任务的清单GUID |
| `FEISHU_TENANT_DOMAIN` | 飞书租户域名（用于构建文档 URL，如 `xxx.feishu.cn`） |

## 代理服务器

代理服务器代码位于 `server/` 目录，用于处理 OAuth 用户授权流程。

### 部署

```bash
cd server
cp .env.example .env
# 编辑 .env 配置
python3 main.py
```

### 端点

| 端点 | 说明 |
|------|------|
| `GET /feishu/auth` | 获取授权链接 |
| `GET /feishu/callback` | OAuth 回调 |
| `POST /feishu/api` | API 代理 |
| `GET /feishu/status` | 检查授权状态 |
