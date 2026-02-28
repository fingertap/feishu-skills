---
name: feishu-automation
description: Automate Feishu (Lark) operations via API. Use when managing tasks and tasklists, creating/editing cloud documents, sending messages to users or groups, or building workflow automations. Supports task management (create, update, complete, reminders), document operations (create, edit, append content), and messaging (text, images, rich content).
---

## Quick Start

```bash
# 1. 初始化认证
./scripts/init.sh

# 2. 常用操作示例
./scripts/tasks/create_task.sh "任务标题" "任务描述"
./scripts/messages/send_msg.sh "user_id" "消息内容"
./scripts/docs/create_doc.sh "文档标题"
```

## Modules

| Module | Documentation | Description |
|--------|---------------|-------------|
| Common | [docs/common.md](./docs/common.md) | 认证、环境变量配置 |
| Tasks | [docs/tasks.md](./docs/tasks.md) | 任务 CRUD、成员、子任务、提醒 |
| Tasklists | [docs/tasklists.md](./docs/tasklists.md) | 任务清单管理 |
| Sections | [docs/sections.md](./docs/sections.md) | 自定义分区（分组） |
| Docs | [docs/docs.md](./docs/docs.md) | 云文档操作 |
| Messages | [docs/messages.md](./docs/messages.md) | 发送消息 |

## Scripts Structure

```
scripts/
├── common/     # 认证、检查
├── tasks/      # 任务操作
├── tasklists/  # 任务清单
├── sections/   # 自定义分区
├── docs/       # 云文档
└── messages/   # 消息
```
