# 飞书 API 代理服务器

## 部署

```bash
pip install -r requirements.txt

# 设置环境变量
export FEISHU_APP_ID="你的app_id"
export FEISHU_APP_SECRET="你的app_secret"
export FEISHU_PROXY_SECRET="随机密钥"
export FEISHU_REDIRECT_URI="https://your-server.com/feishu/callback"

# 启动
uvicorn main:app --host 0.0.0.0 --port 8000
```

## 飞书配置

在飞书开放平台将回调地址设置为：`https://your-server.com/feishu/callback`

## 使用

1. 手机访问 `https://your-server.com/feishu/auth` 授权
2. CLI 通过 `/feishu/api` 调用飞书 API
