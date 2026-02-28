# Tasklists (任务清单)

飞书任务清单 API 相关脚本，位于 `scripts/tasklists/` 目录。

## 创建任务清单

```bash
bash ./scripts/tasklists/create_tasklist.sh "name"
```

> **自动添加成员**: 如果设置了 `FEISHU_TASK_ASSIGNEE_ID`，创建的清单会自动添加该用户为编辑者。

> **重要**: 通过应用 token 创建的清单，用户默认无法查看。必须将用户添加为清单成员（editor 或 viewer）后才能在飞书中看到该清单。

## 获取任务清单列表

```bash
bash ./scripts/tasklists/list_tasklists.sh [page_size] [page_token]
```

## 获取任务清单详情

```bash
bash ./scripts/tasklists/get_tasklist.sh <tasklist_guid>
```

## 删除任务清单

```bash
bash ./scripts/tasklists/delete_tasklist.sh <tasklist_guid>
```

## 任务与清单关联

### 添加任务到清单

```bash
bash ./scripts/tasklists/add_task_to_tasklist.sh <task_guid> <tasklist_guid>
```

### 从清单移除任务

```bash
bash ./scripts/tasklists/remove_task_from_tasklist.sh <task_guid> <tasklist_guid>
```

## 清单成员管理

### 添加清单成员

```bash
bash ./scripts/tasklists/add_tasklist_members.sh <tasklist_guid> <member_id> <role>
```

参数：
- `tasklist_guid` - 清单 GUID
- `member_id` - 成员 ID (open_id)
- `role` - `editor` (编辑者) 或 `viewer` (查看者)

可选环境变量：
- `FEISHU_TASK_USER_ID_TYPE` - ID类型: `open_id` | `user_id` | `union_id` (默认: open_id)

## 脚本列表

| 脚本 | 说明 |
|------|------|
| `create_tasklist.sh` | 创建任务清单（自动添加成员） |
| `list_tasklists.sh` | 获取任务清单列表（需代理） |
| `get_tasklist.sh` | 获取任务清单详情 |
| `delete_tasklist.sh` | 删除任务清单 |
| `add_task_to_tasklist.sh` | 添加任务到清单（需代理） |
| `remove_task_from_tasklist.sh` | 从清单移除任务 |
| `add_tasklist_members.sh` | 添加清单成员 |
