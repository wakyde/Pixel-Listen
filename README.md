# Pixel Listen

沉浸式英语学习平台：Flutter 多插件桌面/移动客户端 + FastAPI 后端。

## 架构简介

```
platform/
├── shell/                  # 应用外壳（入口、插件注册、导航）
├── plugins/
│   ├── english_listening/  # 英语听力（视频播放、字幕 CEFR 着色、听写、AI 助教）
│   ├── english_songs/      # 英文歌（逐句歌词、录音跟唱评分）
│   └── flashcards/         # 闪卡（SM-2 间隔复习）
├── shared/
│   ├── shared_auth/        # 认证服务 / Token 拦截器 / ApiConfig
│   ├── shared_db/          # Drift 本地数据库 / 同步服务
│   └── shared_ui/          # 统一主题与组件
└── server/                 # FastAPI 后端（auth/songs/video/ai/favorites/flashcards/sync/anki）
```

- 客户端：Flutter + Riverpod + Drift（本地优先，离线可用）
- 视频/音频：media_kit（libmpv，Windows/macOS/Linux 全格式支持）、just_audio
- 后端：FastAPI + SQLAlchemy(async) + SQLite，AI 走 Groq / DeepSeek / Gemini / Ollama 兜底链

## Windows 快速开始

### 1. 工具链（一次性）

| 工具 | 安装方式 |
|------|---------|
| Flutter SDK 3.x 稳定版 | 解压到 `D:\DevelopSoft\flutter`，`bin` 目录加入 PATH |
| VS 2022 Build Tools | 勾选「使用 C++ 的桌面开发」（MSVC + Windows SDK） |
| Python 3.11+ | python.org 安装器，关闭 Store 别名 |
| ffmpeg | `winget install Gyan.FFmpeg` |

验证：`flutter doctor -v`（Windows 工具链全绿）、`python --version`、`ffmpeg -version`。

### 2. 后端

```powershell
cd platform\server
python -m venv .venv
.\.venv\Scripts\pip install -r requirements.txt
Copy-Item .env.example .env   # 编辑 .env：填 SECRET_KEY 与 GROQ_API_KEY
```

启动：`.\scripts\start_server.ps1`（仓库根目录），健康检查 `GET http://localhost:8000/api/health`。

### 3. 客户端

```powershell
cd platform\shell
flutter pub get
```

启动：`.\scripts\run_windows.ps1`。

### 4. 一键校验

```powershell
.\scripts\check_all.ps1   # 4 个包 dart analyze + flutter test
```

## AI 配置

在 `platform/server/.env` 中配置（三选一，推荐 Groq 免费额度）：

- `GROQ_API_KEY` — Whisper 转写 + Llama 文本（主力）
- `DEEPSEEK_API_KEY` / `GEMINI_API_KEY` — 文本兜底
- 本地 Ollama 可选（`OLLAMA_BASE_URL`）

## 文档索引

| 文档 | 内容 |
|------|------|
| [DEVELOPMENT_DOCS.md](./DEVELOPMENT_DOCS.md) | 需求与用户故事 |
| [OPTIMIZATION_PLAN.md](./OPTIMIZATION_PLAN.md) | 当前优化执行计划（v2.0） |
| [ENGLISH_LEARNING_FEATURES.md](./ENGLISH_LEARNING_FEATURES.md) | Learner-focused feature recommendations, priorities, and acceptance criteria |
| [plan.md](./plan.md) | v1.0 优化计划（大部分已执行） |
| [spec.md](./spec.md) | Bug 扫描记录 |
| [PLUGIN_SPEC.md](./PLUGIN_SPEC.md) | 插件接入规范 |
| [PLUGIN_SONGS.md](./PLUGIN_SONGS.md) | 英文歌插件说明 |