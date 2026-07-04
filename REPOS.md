# sailor 工作室 — 固定开发习惯

> **只认 `sailor-frontend` + `sailor-backend`，不要用 `sailor-studio`、`posthog.com` 或其它旧路径。**

## 目录与端口（固定）

| 仓库 | 路径 | 启动命令 | 端口 |
|------|------|----------|------|
| **前端** | `sailor-frontend/` | `pnpm start` | **8001** |
| **后端** | `sailor-backend/` | `uvicorn app.main:app --reload --host 127.0.0.1 --port 8000` | **8000** |

- 浏览器访问：**http://localhost:8001**
- API / 健康检查：**http://127.0.0.1:8000/health**
- 前端 `.env`：`VITE_API_BASE_URL=http://localhost:8000`

## 每天开发（两个终端）

**终端 1 — 后端**

```powershell
cd C:\Users\31585\Desktop\projects\sailor-backend
.\.venv\Scripts\Activate.ps1
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

**终端 2 — 前端**

```powershell
cd C:\Users\31585\Desktop\projects\sailor-frontend
pnpm start
```

也可用根目录脚本（见 `scripts/`）：

```powershell
cd C:\Users\31585\Desktop\projects
.\scripts\start-dev.ps1        # 一键：后端新窗口 + 本窗口前端
# 或分开：
.\scripts\start-backend.ps1    # 终端 1
.\scripts\start-frontend.ps1   # 终端 2
# 或：pnpm start（在 projects 根目录）
```

## 禁止事项

- **不要在 `sailor-studio/` 里 `pnpm start`**（已废弃，与 frontend 同占 8001，会跑错代码）
- 不要在 `posthog.com` 里改代码或 `pnpm start`（已废弃）
- 不要只开前端不开后端（页面会空，数据在 SQLite API）
- 不要让 Vite 自动换到 8002（已配置 `strictPort`，8001 被占用时先关旧进程）

## 端口被占用时

```powershell
cd C:\Users\31585\Desktop\projects
.\scripts\check-ports.ps1
```

按提示结束占用 8000 / 8001 的旧进程后再启动。

## 内容维护（仅后端仓）

MDX：`sailor-backend/contents/studio/`

**不要在前端目录里执行**（`sailor-frontend` 里没有 `sync_slugs.py`）。

```powershell
# 若当前在 sailor-frontend，先返回上一级
cd C:\Users\31585\Desktop\projects\sailor-backend

# 或相对路径
cd ..\sailor-backend

python seed.py
python sync_slugs.py
```

也可：`.\scripts\sync-slugs.ps1`（在 `projects` 根目录执行）

## Cursor / VS Code

用工作区文件一次打开两仓：**`sailor.code-workspace`**（推荐）

旧文件名 `sailor-studio.code-workspace` 内容相同，可继续用；工作区已隐藏 `sailor-studio/` 目录避免误开。

## 生产（api 子域）

- 前端：`VITE_API_BASE_URL=https://api.yoursite.com`
- 后端：`CORS_ORIGINS=https://www.yoursite.com`，详见 `sailor-backend/DEPLOY.md`
