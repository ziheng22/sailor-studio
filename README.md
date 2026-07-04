# sailor 工作室 — 工作区根目录

> **只维护两个 Git 仓库，不要改 `sailor-studio/`（已废弃）。**

## 目录

| 目录 | 用途 | 端口 |
|------|------|------|
| **`sailor-frontend/`** | 唯一前端 | **8001** |
| **`sailor-backend/`** | 唯一后端 + MDX 种子 | **8000** |
| `sailor-studio/` | ❌ 已废弃，勿 `pnpm start` | — |
| `scripts/` | 统一启动脚本 | — |

## 推荐打开方式

在 Cursor 中打开 **`sailor.code-workspace`**（多根工作区，仅含 frontend + backend）。

## 一键启动（两个终端合并为一条命令）

```powershell
cd C:\Users\31585\Desktop\projects
.\scripts\start-dev.ps1
```

或分开：

```powershell
.\scripts\start-backend.ps1   # 8000
.\scripts\start-frontend.ps1  # 8001
```

浏览器：**http://localhost:8001**

## 详细说明

见 [REPOS.md](./REPOS.md)
