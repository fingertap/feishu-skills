#!/usr/bin/env python3
"""
飞书 API 代理服务器
启动: python main.py
"""

import os
import time
import json
import httpx
from pathlib import Path
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Header
from fastapi.responses import RedirectResponse, HTMLResponse
from pydantic import BaseModel
from typing import Optional
import uvicorn

# 加载 .env
ENV_FILE = Path(__file__).parent / ".env"
load_dotenv(ENV_FILE)

# 配置
APP_ID = os.getenv("FEISHU_APP_ID", "")
APP_SECRET = os.getenv("FEISHU_APP_SECRET", "")
PROXY_SECRET = os.getenv("FEISHU_PROXY_SECRET", "")
SERVER_HOST = os.getenv("FEISHU_SERVER_HOST", "0.0.0.0")
SERVER_PORT = int(os.getenv("FEISHU_SERVER_PORT", "8000"))
REDIRECT_URI = os.getenv("FEISHU_REDIRECT_URI", "")

TOKEN_FILE = Path(__file__).parent / "token.json"
FEISHU_API_BASE = "https://open.feishu.cn/open-apis"

app = FastAPI()


def load_token() -> dict:
    if TOKEN_FILE.exists():
        return json.loads(TOKEN_FILE.read_text())
    return {}


def save_token(data: dict):
    TOKEN_FILE.write_text(json.dumps(data, indent=2))


async def get_tenant_token() -> str:
    async with httpx.AsyncClient() as client:
        resp = await client.post(
            f"{FEISHU_API_BASE}/auth/v3/tenant_access_token/internal",
            json={"app_id": APP_ID, "app_secret": APP_SECRET},
        )
        data = resp.json()
        if data.get("code") != 0:
            raise HTTPException(500, f"Failed to get tenant token: {data}")
        return data["tenant_access_token"]


async def refresh_user_token(refresh_token: str) -> dict:
    tenant_token = await get_tenant_token()
    async with httpx.AsyncClient() as client:
        resp = await client.post(
            f"{FEISHU_API_BASE}/authen/v1/oidc/refresh_access_token",
            headers={"Authorization": f"Bearer {tenant_token}"},
            json={"grant_type": "refresh_token", "refresh_token": refresh_token},
        )
        data = resp.json()
        if data.get("code") != 0:
            raise HTTPException(500, f"Failed to refresh token: {data}")
        return data["data"]


async def get_valid_token() -> str:
    token_data = load_token()

    if not token_data.get("access_token"):
        raise HTTPException(401, "No token available. Please authorize first.")

    expires_at = token_data.get("expires_at", 0)
    if time.time() > expires_at - 300:
        refresh_token = token_data.get("refresh_token")
        if not refresh_token:
            raise HTTPException(401, "Token expired. Please re-authorize.")

        new_data = await refresh_user_token(refresh_token)
        token_data = {
            "access_token": new_data["access_token"],
            "refresh_token": new_data.get("refresh_token", refresh_token),
            "expires_at": time.time() + new_data.get("expires_in", 7200),
        }
        save_token(token_data)

    return token_data["access_token"]


@app.get("/feishu/auth")
async def auth():
    # 任务相关权限
    task_scopes = "task:task:read task:task:write task:tasklist:read task:tasklist:write task:section:read task:section:write"
    # 文档和云空间权限
    doc_scopes = "docx:document drive:drive"
    scope = f"{task_scopes} {doc_scopes}"
    url = (
        f"{FEISHU_API_BASE}/authen/v1/authorize"
        f"?app_id={APP_ID}"
        f"&redirect_uri={REDIRECT_URI}"
        f"&scope={scope}"
        f"&state=auth"
    )
    return RedirectResponse(url)


@app.get("/feishu/callback")
async def callback(code: str, state: str = ""):
    tenant_token = await get_tenant_token()

    async with httpx.AsyncClient() as client:
        resp = await client.post(
            f"{FEISHU_API_BASE}/authen/v1/oidc/access_token",
            headers={"Authorization": f"Bearer {tenant_token}"},
            json={"grant_type": "authorization_code", "code": code},
        )
        data = resp.json()

    if data.get("code") != 0:
        return HTMLResponse(f"<h1>授权失败</h1><pre>{json.dumps(data, indent=2, ensure_ascii=False)}</pre>")

    token_info = data["data"]
    save_token({
        "access_token": token_info["access_token"],
        "refresh_token": token_info["refresh_token"],
        "expires_at": time.time() + token_info.get("expires_in", 7200),
    })

    return HTMLResponse("<h1>✅ 授权成功</h1><p>可以关闭此页面了</p>")


class ApiRequest(BaseModel):
    method: str = "GET"
    path: str
    params: Optional[dict] = None
    body: Optional[dict] = None


@app.post("/feishu/api")
async def proxy_api(req: ApiRequest, x_secret: str = Header(...)):
    if x_secret != PROXY_SECRET:
        raise HTTPException(403, "Invalid secret")

    token = await get_valid_token()
    url = f"{FEISHU_API_BASE}{req.path}"

    async with httpx.AsyncClient() as client:
        if req.method.upper() == "GET":
            resp = await client.get(url, params=req.params, headers={"Authorization": f"Bearer {token}"})
        else:
            resp = await client.request(
                req.method.upper(), url, params=req.params, json=req.body,
                headers={"Authorization": f"Bearer {token}"},
            )

    return resp.json()


@app.get("/feishu/status")
async def status(x_secret: str = Header(...)):
    if x_secret != PROXY_SECRET:
        raise HTTPException(403, "Invalid secret")

    token_data = load_token()
    if not token_data.get("access_token"):
        return {"status": "no_token", "message": "Please authorize first"}

    expires_at = token_data.get("expires_at", 0)
    remaining = int(expires_at - time.time())

    return {
        "status": "ok" if remaining > 0 else "expired",
        "expires_in": max(0, remaining),
        "has_refresh_token": bool(token_data.get("refresh_token")),
    }


if __name__ == "__main__":
    print(f"Server starting on {SERVER_HOST}:{SERVER_PORT}")
    print(f"Auth URL: http://{SERVER_HOST}:{SERVER_PORT}/feishu/auth")
    uvicorn.run(app, host=SERVER_HOST, port=SERVER_PORT)
