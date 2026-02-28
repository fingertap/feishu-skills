# Docs (云文档)

飞书云文档 API 相关脚本，位于 `scripts/docs/` 目录。

支持新版文档 (docx) 和云空间文件管理操作。

## API 速率限制

飞书云文档 API 有以下速率限制：

| 操作类型 | 限制 | 说明 |
|---------|------|------|
| 读取操作 | 每秒最多 5 次 | 包括 get_doc, get_doc_content, get_doc_blocks 等 |
| 修改操作 | 每秒最多 3 次 | 包括 create, update, delete 等写操作 |

> **注意**：超过速率限制会返回错误码 99991672。批量操作脚本（如 `replace_doc_content.sh`）已内置延迟处理。

## 权限要求

使用云文档 API 需要以下权限 scope：
- `docx:document` - 读写新版文档
- `docx:document:readonly` - 只读新版文档
- `drive:drive` - 访问云空间
- `drive:drive:readonly` - 只读云空间

> **注意**：访问其他用户的文档需要取得文档所有者的授权。所有者需在文档页面右上方「...」->「...更多」-> 「添加文档应用」入口添加应用。

## 文档操作

### 创建文档

```bash
bash ./scripts/docs/create_doc.sh "文档标题" [folder_token]
```

参数：
- `文档标题` - 必填，文档的标题
- `folder_token` - 可选，目标文件夹 token，不填则创建在根目录

环境变量：
- `FEISHU_DOC_FOLDER_TOKEN` - 可选，默认文件夹 token

返回示例：
```json
{
  "code": 0,
  "data": {
    "document": {
      "document_id": "doxcn...",
      "revision_id": 1,
      "title": "文档标题"
    }
  },
  "msg": "success"
}
```

### 获取文档基本信息

```bash
bash ./scripts/docs/get_doc.sh <document_id>
```

参数：
- `document_id` - 文档的唯一标识 (27字符)

### 获取文档纯文本内容

```bash
bash ./scripts/docs/get_doc_content.sh <document_id> [lang]
```

参数：
- `document_id` - 文档的唯一标识
- `lang` - 可选，语言选项
  - `0` - 中文（默认）
  - `1` - 英文
  - `2` - 日文

返回示例：
```json
{
  "code": 0,
  "data": {
    "content": "文档的纯文本内容..."
  },
  "msg": "success"
}
```

### 获取文档结构化内容（所有块）

```bash
bash ./scripts/docs/get_doc_blocks.sh <document_id> [page_size] [page_token]
```

参数：
- `document_id` - 文档的唯一标识
- `page_size` - 可选，每页数量，默认 500
- `page_token` - 可选，分页标记

> 块 (Block) 是文档的结构化组成元素，包括段落、标题、列表、代码块等。

## 文档内容修改

### 创建文档块

在文档中创建新的内容块（段落、标题、列表等）。

```bash
bash ./scripts/docs/create_doc_block.sh <document_id> <content> [parent_block_id] [index] [block_type]
```

参数：
- `document_id` - 文档的唯一标识 (27字符)
- `content` - 文本内容
- `parent_block_id` - 可选，父块 ID，默认为文档根块
- `index` - 可选，插入位置索引，默认为 0（开头）
- `block_type` - 可选，块类型，默认为 2（文本段落）

支持的块类型：
| 类型 | 说明 |
|------|------|
| 2 | text - 文本段落 |
| 3 | heading1 - 一级标题 |
| 4 | heading2 - 二级标题 |
| 5 | heading3 - 三级标题 |
| 6-11 | heading4-9 - 四至九级标题 |
| 12 | bullet - 无序列表 |
| 13 | ordered - 有序列表 |
| 15 | quote - 引用块 |
| 17 | todo - 任务列表 |
| 19 | callout - 高亮块 |

示例：
```bash
# 在文档开头插入一级标题
bash ./scripts/docs/create_doc_block.sh "doxcn..." "这是标题" "" 0 3

# 在末尾添加无序列表项
bash ./scripts/docs/create_doc_block.sh "doxcn..." "列表项内容" "" 999 12
```

### 追加文档内容

向文档末尾追加内容（简化版，自动计算位置）。

```bash
bash ./scripts/docs/append_doc_content.sh <document_id> <content> [block_type]
```

参数：
- `document_id` - 文档的唯一标识
- `content` - 要追加的文本内容
- `block_type` - 可选，块类型，默认为 2（文本段落）

示例：
```bash
# 追加普通段落
bash ./scripts/docs/append_doc_content.sh "doxcn..." "新的段落内容"

# 追加二级标题
bash ./scripts/docs/append_doc_content.sh "doxcn..." "章节标题" 4
```

### 获取指定块

获取文档中指定块的详细信息。

```bash
bash ./scripts/docs/get_doc_block.sh <document_id> <block_id>
```

参数：
- `document_id` - 文档的唯一标识
- `block_id` - 块的唯一标识

### 更新文档块

更新指定块的文本内容。

```bash
bash ./scripts/docs/update_doc_block.sh <document_id> <block_id> <content>
```

参数：
- `document_id` - 文档的唯一标识
- `block_id` - 要更新的块 ID
- `content` - 新的文本内容

> **注意**：此操作会替换整个块的内容。仅支持文本类型的块（text、heading、bullet、ordered、quote、todo）。

### 删除文档块

删除文档中的块（按索引范围删除）。

```bash
bash ./scripts/docs/delete_doc_block.sh <document_id> <start_index> [end_index] [parent_block_id]
```

参数：
- `document_id` - 文档的唯一标识
- `start_index` - 开始删除的索引位置（从 0 开始）
- `end_index` - 可选，结束删除的索引位置（不包含），默认为 start_index + 1
- `parent_block_id` - 可选，父块 ID，默认为文档根块

示例：
```bash
# 删除第一个子块
bash ./scripts/docs/delete_doc_block.sh "doxcn..." 0

# 删除第2-4个子块（索引1、2、3）
bash ./scripts/docs/delete_doc_block.sh "doxcn..." 1 4
```

> **注意**：不能删除文档根块（page 类型）。索引是子块在父块中的位置。

### 替换文档全部内容

清空文档并写入新内容。

```bash
bash ./scripts/docs/replace_doc_content.sh <document_id> <content>
```

参数：
- `document_id` - 文档的唯一标识
- `content` - 新的文档内容（多行文本，每行创建一个文本块）

示例：
```bash
# 替换为单行内容
bash ./scripts/docs/replace_doc_content.sh "doxcn..." "新的文档内容"

# 替换为多行内容
bash ./scripts/docs/replace_doc_content.sh "doxcn..." "第一行
第二行
第三行"

# 从文件读取内容
bash ./scripts/docs/replace_doc_content.sh "doxcn..." "$(cat content.txt)"
```

返回示例：
```json
{
  "code": 0,
  "msg": "success",
  "data": {
    "document_id": "doxcn...",
    "deleted_blocks": 5,
    "created_blocks": 3
  }
}
```

> **注意**：此脚本会删除文档的所有现有内容（保留根块），然后按行创建新的文本块。脚本已内置速率限制处理（每次 API 调用间隔 0.4 秒）。

### 删除文档

```bash
bash ./scripts/docs/delete_doc.sh <document_id> [type]
```

参数：
- `document_id` - 文档的唯一标识
- `type` - 可选，文档类型，默认 `docx`

支持的文档类型：
| 类型 | 说明 |
|------|------|
| `docx` | 新版文档 |
| `doc` | 旧版文档 |
| `sheet` | 电子表格 |
| `bitable` | 多维表格 |
| `folder` | 文件夹 |
| `file` | 文件 |
| `mindnote` | 思维笔记 |
| `shortcut` | 快捷方式 |

> **注意**：删除后文档会移入回收站，可在回收站中恢复。

## 文件夹操作

### 列出文件夹内容

```bash
bash ./scripts/docs/list_files.sh [folder_token] [page_size] [page_token]
```

参数：
- `folder_token` - 可选，文件夹 token，不填则列出根目录
- `page_size` - 可选，每页数量，默认 50
- `page_token` - 可选，分页标记

### 创建文件夹

```bash
bash ./scripts/docs/create_folder.sh "文件夹名称" <parent_folder_token>
```

参数：
- `文件夹名称` - 必填
- `parent_folder_token` - 必填，父文件夹 token

> **注意**：创建文件夹必须指定父文件夹 token，可以通过 `list_files.sh` 获取文件的 `parent_token` 作为根目录 token。

## 文件管理

### 获取文件元信息

```bash
bash ./scripts/docs/get_file_meta.sh <file_token> <file_type>
```

参数：
- `file_token` - 文件 token
- `file_type` - 文件类型: `doc`, `sheet`, `bitable`, `docx`, `folder`, `file`

### 移动文件

```bash
bash ./scripts/docs/move_file.sh <file_token> <type> <target_folder_token>
```

参数：
- `file_token` - 文件 token
- `type` - 文件类型
- `target_folder_token` - 目标文件夹 token

### 复制文件

```bash
bash ./scripts/docs/copy_file.sh <file_token> <type> [name] <target_folder_token>
```

参数：
- `file_token` - 文件 token
- `type` - 文件类型: `doc`, `sheet`, `bitable`, `docx`
- `name` - 可选，副本名称
- `target_folder_token` - 必填，目标文件夹 token

> **注意**：复制文件必须指定目标文件夹 token。

## 脚本列表

| 脚本 | 说明 |
|------|------|
| `create_doc.sh` | 创建新版文档 |
| `get_doc.sh` | 获取文档基本信息 |
| `get_doc_content.sh` | 获取文档纯文本内容 |
| `get_doc_blocks.sh` | 获取文档所有块（结构化内容） |
| `get_doc_block.sh` | 获取指定块的详细信息 |
| `create_doc_block.sh` | 在文档中创建新块 |
| `append_doc_content.sh` | 向文档末尾追加内容 |
| `update_doc_block.sh` | 更新指定块的内容 |
| `delete_doc_block.sh` | 删除文档中的块 |
| `replace_doc_content.sh` | 替换文档全部内容 |
| `delete_doc.sh` | 删除文档/文件 |
| `list_files.sh` | 列出文件夹内容 |
| `create_folder.sh` | 创建文件夹 |
| `get_file_meta.sh` | 获取文件元信息 |
| `move_file.sh` | 移动文件 |
| `copy_file.sh` | 复制文件 |

## 其他限制

- 文档 ID 长度固定为 27 字符
- 创建文档需要对目标文件夹有编辑权限
- 详细的速率限制请参见文档开头的 [API 速率限制](#api-速率限制) 章节

## 常见错误码

| 错误码 | 说明 |
|--------|------|
| 99991663 | 文档不存在或无权限访问 |
| 99991668 | 文档已被删除 |
| 99991672 | 操作频率超限 |
| 1061001 | 无效的 document_id |

## 获取文档 Token

文档 token 可以从文档 URL 中获取，格式如下：
- 新版文档: `https://xxx.feishu.cn/docx/{document_id}`
- 旧版文档: `https://xxx.feishu.cn/docs/{document_id}`
- 电子表格: `https://xxx.feishu.cn/sheets/{spreadsheet_token}`
