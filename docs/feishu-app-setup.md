# 飞书应用创建指南

本文档指导你在飞书开放平台创建自建应用，获取 API 凭证。

## 第一步：登录飞书开放平台

1. 访问 https://open.feishu.cn
2. 使用飞书账号登录
3. 如果没有飞书账号，先在 https://www.feishu.cn 注册

## 第二步：创建应用

1. 进入开发者后台，点击「创建自建应用」
2. 填写应用名称（如 "Claude Code Assistant"）和描述
3. 选择应用图标
4. 创建成功后，进入应用详情页

## 第三步：获取凭证

在应用详情页的「凭证与基础信息」中：
- 记录 **App ID** (格式: cli_xxxxxx)
- 记录 **App Secret**

这两个值需要填入 `.env` 文件。

## 第四步：配置权限

在「权限管理」中添加以下权限：

### 消息相关 (必需)
- `im:message` — 获取与发送单聊、群组消息
- `im:message:send_as_bot` — 以应用的身份发消息
- `im:chat:readonly` — 获取群组信息
- `im:resource` — 读取与上传图片/文件资源

### 任务相关 (按需)
- `task:task:read` — 读取任务
- `task:task:write` — 创建/更新任务
- `task:tasklist:read` — 读取任务清单
- `task:tasklist:write` — 创建/更新任务清单
- `task:section:read` — 读取分区
- `task:section:write` — 创建/更新分区

### 云文档相关 (按需)
- `docx:document` — 读写文档
- `docx:document:readonly` — 只读文档
- `drive:drive` — 访问云空间
- `drive:drive:readonly` — 只读云空间

### 用户信息 (可选)
- `contact:user.base:readonly` — 获取用户基本信息

## 第五步：发布应用

1. 在「版本管理」中创建应用版本
2. 申请发布（自建应用一般自动审批）
3. 等待审批通过

> 注意：权限变更后需要重新发布版本才会生效。

## 第六步：将机器人添加到群聊

如果需要在群聊中使用：

1. 在飞书中打开目标群聊
2. 点击群设置 > 群机器人
3. 添加你创建的应用

## 第七步：配置 OAuth (高级)

如果需要使用 user_access_token（如任务列表查询）：

1. 在「安全设置」中配置重定向 URL
2. 部署代理服务器 (参见 [server/README.md](../skills/feishu-automation/server/README.md))
3. 通过浏览器完成 OAuth 授权

## 常见问题

### 权限不足错误
确认已添加所需权限，且应用版本已发布。每次修改权限后需要重新发布。

### 获取不到群聊列表
确认机器人已被添加到目标群聊中。

### API 调用失败
检查 App ID 和 App Secret 是否正确，可运行 `bash skills/feishu-automation/scripts/common/status.sh` 测试连接。
