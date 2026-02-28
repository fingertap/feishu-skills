# Tasks (任务)

飞书任务 API 相关脚本，位于 `scripts/tasks/` 目录。

## 基础操作

### 创建任务

```bash
bash ./scripts/tasks/create_task.sh "summary" ["description"]
```

**自动添加执行者和任务清单**：设置环境变量后，创建的任务会自动添加指定用户为执行者，并加入指定清单：

```bash
# .env 文件配置
export FEISHU_TASK_ASSIGNEE_ID="ou_xxxxxxxxxxxx"  # 用户的 open_id
export FEISHU_TASK_USER_ID_TYPE="open_id"         # ID 类型
export FEISHU_TASKLIST_GUID="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"  # 任务清单 GUID（可选）

bash ./scripts/tasks/create_task.sh "任务标题"
# 任务创建后会自动：
# 1. 添加用户为执行者
# 2. 将任务加入指定清单（如果设置了 FEISHU_TASKLIST_GUID）
```

> **重要**: 无论使用应用 token 还是用户 token 创建任务，创建者都不会自动成为任务成员。必须显式添加用户为成员（assignee 或 follower）后才能在飞书任务页面看到该任务。

### 获取任务列表

```bash
bash ./scripts/tasks/list_tasks.sh [page_size] [page_token]
```

可选环境变量：
- `FEISHU_TASKLIST_GUID` - 按任务清单过滤

### 获取任务详情

```bash
bash ./scripts/tasks/get_task.sh <task_guid>
```

### 更新任务

```bash
bash ./scripts/tasks/update_task.sh <task_guid> '<json_payload>'
```

支持的 JSON 字段：
| 字段 | 说明 | 示例 |
|------|------|------|
| `summary` | 任务标题 | `"新标题"` |
| `description` | 任务描述 | `"详细描述"` |
| `due` | 截止时间 | `{"timestamp": "1699012800", "is_all_day": false}` |
| `start` | 开始时间 | `{"timestamp": "1699012800", "is_all_day": false}` |
| `mode` | 完成模式 | `1` (会签) 或 `2` (或签) |
| `is_milestone` | 是否里程碑 | `true` / `false` |

示例：
```bash
bash ./scripts/tasks/update_task.sh abc123 '{"summary": "新标题", "due": {"timestamp": "1699012800"}}'
```

### 删除任务

```bash
bash ./scripts/tasks/delete_task.sh <task_guid>
```

## 任务状态

### 完成任务

```bash
bash ./scripts/tasks/complete_task.sh <task_guid>
```

### 取消完成

```bash
bash ./scripts/tasks/uncomplete_task.sh <task_guid>
```

## 任务成员

### 添加成员

```bash
bash ./scripts/tasks/add_task_members.sh <task_guid> <member_id> <role>
```

参数：
- `task_guid` - 任务GUID
- `member_id` - 成员ID (open_id 或 user_id)
- `role` - `assignee` (执行者) 或 `follower` (关注者)

可选环境变量：
- `FEISHU_TASK_USER_ID_TYPE` - ID类型: `open_id` | `user_id` | `union_id` (默认: open_id)

### 移除成员

```bash
bash ./scripts/tasks/remove_task_members.sh <task_guid> <member_id> <role>
```

## 子任务

### 创建子任务

```bash
bash ./scripts/tasks/create_subtask.sh <parent_task_guid> "summary" ["description"]
```

### 获取子任务列表

```bash
bash ./scripts/tasks/list_subtasks.sh <parent_task_guid> [page_size] [page_token]
```

## 任务提醒

> 注意：任务必须设置截止时间(due)才能添加提醒

### 添加提醒

```bash
bash ./scripts/tasks/add_task_reminders.sh <task_guid> <relative_fire_minute>
```

`relative_fire_minute` 参数：
- 正数：截止时间之前提醒（如 `30` 表示提前30分钟提醒）

### 移除提醒

```bash
bash ./scripts/tasks/remove_task_reminders.sh <task_guid> <reminder_id>
```

## 脚本列表

| 脚本 | 说明 |
|------|------|
| `create_task.sh` | 创建任务（需代理） |
| `list_tasks.sh` | 获取任务列表（需代理） |
| `get_task.sh` | 获取任务详情 |
| `update_task.sh` | 更新任务（需代理） |
| `delete_task.sh` | 删除任务（需代理） |
| `complete_task.sh` | 完成任务 |
| `uncomplete_task.sh` | 取消完成任务 |
| `add_task_members.sh` | 添加任务成员（需代理） |
| `remove_task_members.sh` | 移除任务成员 |
| `create_subtask.sh` | 创建子任务 |
| `list_subtasks.sh` | 获取子任务列表 |
| `add_task_reminders.sh` | 添加任务提醒 |
| `remove_task_reminders.sh` | 移除任务提醒 |

> 任务与清单关联的脚本见 [tasklists.md](./tasklists.md)
