# Sections (自定义分组)

飞书任务自定义分区 API 相关脚本，位于 `scripts/sections/` 目录。

分区（Section）用于在任务清单或"我负责的"视图中对任务进行自定义分组。

## 创建分区

```bash
bash ./scripts/sections/create_section.sh <name> <resource_type> [resource_id]
```

参数：
- `name` - 分区名称（必填，最多100个UTF8字符）
- `resource_type` - 资源类型：
  - `tasklist` - 在任务清单中创建分区
  - `my_tasks` - 在"我负责的"视图中创建分区
- `resource_id` - 当 resource_type 为 `tasklist` 时，需要指定清单 GUID

示例：
```bash
# 在任务清单中创建分区
bash ./scripts/sections/create_section.sh "紧急任务" "tasklist" "7fb48955-5de0-4258-b7d9-5ff9f22887fb"

# 在"我负责的"视图中创建分区
bash ./scripts/sections/create_section.sh "本周完成" "my_tasks"
```

## 列出分区

```bash
bash ./scripts/sections/list_sections.sh <resource_type> [resource_id] [page_size] [page_token]
```

示例：
```bash
# 列出任务清单中的分区
bash ./scripts/sections/list_sections.sh "tasklist" "7fb48955-5de0-4258-b7d9-5ff9f22887fb"

# 列出"我负责的"视图中的分区
bash ./scripts/sections/list_sections.sh "my_tasks"
```

## 获取分区详情

```bash
bash ./scripts/sections/get_section.sh <section_guid>
```

## 更新分区

```bash
bash ./scripts/sections/update_section.sh <section_guid> '<json_payload>'
```

支持的 JSON 字段：
| 字段 | 说明 |
|------|------|
| `name` | 分区名称 |
| `insert_before` | 移动到指定分区之前 |
| `insert_after` | 移动到指定分区之后 |

示例：
```bash
# 重命名分区
bash ./scripts/sections/update_section.sh abc123 '{"name": "新名称"}'
```

## 删除分区

```bash
bash ./scripts/sections/delete_section.sh <section_guid>
```

> **注意**：删除分区不会删除分区内的任务，任务会被移到默认分区。

## 列出分区中的任务

```bash
bash ./scripts/sections/list_section_tasks.sh <section_guid> [page_size] [page_token]
```

## 将任务移动到分区

```bash
bash ./scripts/sections/move_task_to_section.sh <task_guid> <section_guid>
```

> **注意**：此操作会将任务添加到指定分区所在的清单中。

## 权限要求

使用 Section API 需要以下权限 scope：
- `task:section:read` - 读取分区
- `task:section:write` - 创建/更新/删除分区

> **重要**：如果遇到权限错误 99991679，需要在 proxy 服务器中添加 section 权限后重新授权。

## 脚本列表

| 脚本 | 说明 |
|------|------|
| `create_section.sh` | 创建分区（需代理） |
| `list_sections.sh` | 列出分区（需代理） |
| `get_section.sh` | 获取分区详情（需代理） |
| `update_section.sh` | 更新分区（需代理） |
| `delete_section.sh` | 删除分区（需代理） |
| `list_section_tasks.sh` | 列出分区中的任务（需代理） |
| `move_task_to_section.sh` | 将任务移动到分区（需代理） |
