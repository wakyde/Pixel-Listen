# Pixel Listen · 优化与改进方案 v2.0

> **日期**: 2026-11-26
> **目标**: 让项目在 Windows 上真正跑起来、用起来，再逐步补齐账号同步与质量短板
> **前置文档**: [DEVELOPMENT_DOCS.md](./DEVELOPMENT_DOCS.md)（需求）· [plan.md](./plan.md)（v1.0 优化计划，大部分已执行）· [spec.md](./spec.md)（Bug 扫描 Round 2）
> **使用方式**: 按 Phase 顺序开发，每个 Phase 末尾有验收清单，全部勾选后再进入下一个 Phase

---

## 1. 现状审计（本次扫描结论）

### 1.1 已完成的部分（无需重复做）

| 项目 | 状态 |
|------|------|
| 外壳 + 3 插件（听力/闪卡/英文歌）+ 3 共享包架构 | ✅ 完整 |
| v1.0 计划 Phase 0 静默吞异常修复 | ✅ 已加日志（`async_guard.dart`、`error_boundary.dart` 已存在） |
| ImportScreen / PlayerScreen 部分拆分 | ✅ `screens/import/`、`screens/player/` 子目录已建 |
| 深色模式 ThemeColors 全局替换（spec.md 19 项） | ✅ 17 项已修复 |
| 数据库索引（schema v3）+ examples 字段（v4） | ✅ `shared_db/lib/database.dart` 已实现 |
| 后端 8 个路由（auth/songs/video/ai/favorites/flashcards/sync/anki_import） | ✅ 端点齐全 |
| SM-2 / 字幕解析 / 评分等单元测试 | ✅ 18 个测试文件 |

### 1.2 阻塞「真正用起来」的核心问题（本次新发现）

| # | 严重度 | 问题 | 证据 |
|---|--------|------|------|
| **B1** | 🔴 P0 | **本机（Windows）开发环境完全缺失**：Flutter/Dart、真实 Python、ffmpeg 均未安装（只有 Windows Store 的 python 占位别名） | 终端实测 `flutter`/`dart`/`ffmpeg` 全部 CommandNotFound |
| **B2** | 🔴 P0 | **视频播放在 Windows 上不可用**：`english_listening` 仅依赖 `video_player`（官方不支持 Windows），打开任何视频都会抛 MissingPluginException | `plugins/english_listening/pubspec.yaml` 只有 `video_player: ^2.9.3` |
| **B3** | 🔴 P0 | **英文歌音频在 Windows 上不可用**：`just_audio` 缺少 Windows 实现（需 `just_audio_windows`） | `plugins/english_songs/pubspec.yaml` |
| **B4** | 🔴 P0 | **后端 AI 全链路 500**：`_call_mlx()` 读取 `settings.mlx_base_url`，但该字段在 `config.py` 中被注释掉 → Ollama 不在线时（本机必然）抛 AttributeError，所有 AI 接口返回 500 | `server/routers/ai.py` L330 vs `server/config.py` L17-18 |
| **B5** | 🔴 P0 | **后端地址配置是摆设**：设置页可改 `backend_url`，但 `AuthService.initialize(mockMode: true)` 与 `AIService(baseUrl: localhost:8000)` 全部硬编码，改了不生效 | `shell/lib/main.dart` L11、`ai_service.dart` L9、3 处 `AIService(getToken: () => 'mock-token')` |
| **B6** | 🟠 P1 | **yt-dlp 启动器在 Windows 上失效**：默认用 `python3.11` 启动子进程，Windows 上无此命令 | `server/routers/video.py` L19 |
| **B7** | 🟠 P1 | **无 `.env`、无 AI Key**：服务器没有任何 AI 提供商可用；转写还依赖 ffmpeg | `server/` 下无 `.env*` 文件 |
| **B8** | 🟠 P1 | **同步是空壳**：客户端 `SyncService.sync()` 只打日志，设置页「自动同步」开关无任何效果；后端 `/api/sync/push|pull` 已实现但无人调用 | `shared_db/lib/sync_service.dart` L33-43 |
| **B9** | 🟠 P1 | **Token 刷新拦截器无效**：401 后刷新了 prefs 里的 token，但 ① 不重放原请求 ② 不更新 `AuthService.dio` 的 Header ③ 刷新用的 Dio 硬编码 localhost | `shared_auth/lib/auth_interceptor.dart` |
| **B10** | 🟠 P1 | **真实登录流程未接通**：外壳永远 mock 模式，`login_screen.dart` 存在但注册/登录/登出从未被真正使用；多设备同步无从谈起 | `shell/lib/main.dart` |
| **B11** | 🟡 P2 | 根目录 README 仍是旧 React 版（`npm install`），仓库里已无 `package.json`，新人照做必失败 | `README.md` |
| **B12** | 🟡 P2 | 安全隐患：`secret_key` 用默认值、CORS `*`、`mock-token` 后门无条件开放 | `server/config.py` L7、`main.py` L24、`middleware/auth.py` L21 |
| **B13** | 🟡 P2 | spec.md 遗留 2 个 P3：历史条目无 `subtitleExtension` 字段；历史文件被删除后无友好提示 | `spec.md` §2.3 / §2.4 |
| **B14** | 🟡 P2 | 大文件仍未达标：`player_screen.dart` 1395 行、`typing_screen.dart` 1042 行、`import_screen.dart` 834 行、`songs/player_screen.dart` 1079 行；另有两份 `subtitle_parser.dart`（services/ 460 行 与 utils/ 98 行）疑似职责重叠 | 文件实测 |
| **B15** | 🟡 P2 | 后端零测试、无启动脚本、无日志框架（全 print）、AI 缓存无清理机制 | `server/` 目录 |

### 1.3 总体判断

代码功能层面完成度较高（约 80%），但项目是在 macOS 上开发的，**从未在 Windows 上验证过**。
当前距离「真正用起来」差三件事：**① 环境搭建 ② Windows 平台适配 ③ 配置/账号/同步接线**。
本方案按此顺序组织，先跑通最小闭环，再做增强。

---

## 2. 执行总览

```
Phase 0: Windows 环境搭建          → 0.5 天  → 工具链就绪（不写代码）
Phase 1: 最小可用闭环（P0 修复）    → 1.5 天  → 本机可导入/播放/字幕/AI/收藏/闪卡
Phase 2: 真实账号 + 数据同步        → 2.0 天  → 注册登录、多端同步真正生效
Phase 3: 健壮性与体验补齐           → 1.5 天  → 错误可感知、遗留 P3、设置增强
Phase 4: 质量 / 安全 / 性能         → 1.5 天  → 测试、CI、安全加固、日志
Phase 5: 功能增强（可选路线图）      → 按需    → 跟读评分、Anki 导出等
────────────────────────────────────────────
必做合计: 约 7 个工作日
```

**不可妥协的底线**（沿用 v1.0）：
- 数据库只增不改不删（新迁移一律走 `onUpgrade`，schemaVersion 递增）
- 每个 Phase 结束 `dart analyze` 0 error，现有功能零退化
- 每个 Phase 独立 git 分支：`phase/0-env`、`phase/1-mvp` …，出问题可整段回滚

---

## 3. Phase 0 · Windows 环境搭建（0.5 天）

> 目标：工具链就绪。本 Phase 不改任何业务代码。

### T0.1 安装工具链

| 工具 | 要求 | 安装方式 |
|------|------|---------|
| Flutter SDK | 3.x 稳定版（含 Dart） | 下载 zip 解压到 `D:\DevelopSoft\flutter`，把 `D:\DevelopSoft\flutter\bin` 加入 PATH |
| Visual Studio 2022 Build Tools | 含「使用 C++ 的桌面开发」工作负载 | Flutter Windows 桌面编译必需，安装器勾选 MSVC + Windows 10/11 SDK |
| Python | 3.11+（真实安装版，非 Store 别名） | python.org 安装器，勾选 Add to PATH；装完在「设置→应用→应用执行别名」里关闭 python 的 Store 别名 |
| ffmpeg | 任意近期版本 | `winget install Gyan.FFmpeg`，确认 `ffmpeg -version` 可用 |
| Git | 已安装 ✅ | — |

### T0.2 验证与初始化

```powershell
flutter doctor -v          # 要求 Flutter / Windows version 两项全绿
flutter config --enable-windows-desktop

# 后端
cd d:\WorkSpace\Myjob\Pixel-Listen\platform\server
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt

# 客户端依赖
cd ..\shell
flutter pub get
```

### T0.3 验收

```
☑ flutter doctor 无 Windows 工具链报错
☑ python --version 输出 3.11+（不再是 Store 别名）
☑ ffmpeg -version 正常输出
☑ server 虚拟环境 pip install 成功
☑ flutter pub get 成功（shell 及全部 path 依赖）
```

---

## 4. Phase 1 · 最小可用闭环（1.5 天）🔴 最高优先级

> 目标：在本机 Windows 上完成「导入视频 → 播放 → 字幕着色 → AI 翻译/查词 → 收藏 → 闪卡复习」全流程。
> 原则：只做让功能跑通的修复，不做重构。

### T1.1 修复后端 AI 链路崩溃（B4）

**文件**: `server/config.py`、`server/routers/ai.py`

1. `config.py` 恢复被注释的字段为可选配置（而不是删掉调用方）：

```python
mlx_base_url: Optional[str] = None
mlx_model: Optional[str] = None
```

2. `ai.py` 的 `_call_mlx` 开头加空值保护：`if not settings.mlx_base_url or not settings.mlx_model: return None`。
3. 顺手把 `_call_groq` 里与转写共用的 `_transcription_in_progress` 全局锁解耦（转写锁只应限制转写，不应连带禁用 Groq 文本兜底）。

**验收**: 不启动 Ollama、只配一个云端 Key 时，`POST /api/ai/translate` 返回 200 而非 500。

### T1.2 配置 AI 提供商（B7）

**新建**: `server/.env.example`（提交入库）+ `server/.env`（本地，不入库，确认 `.gitignore` 覆盖）

```ini
SECRET_KEY=<用 python -c "import secrets;print(secrets.token_hex(32))" 生成>
# 三选一即可，推荐 Groq（免费额度，同时覆盖 Whisper 转写 + Llama 文本）
GROQ_API_KEY=gsk_xxx
# DEEPSEEK_API_KEY=sk-xxx
# GEMINI_API_KEY=xxx
# 本地 Ollama 可选
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_MODEL=qwen2.5:7b
```

**决策**: 主力方案 = Groq（`whisper-large-v3` 转写 + `llama-3.3-70b-versatile` 文本），Ollama 作为可选本地优先项。不引入新的提供商。

### T1.3 修复 yt-dlp 启动器（B6）

**文件**: `server/routers/video.py` L19

```python
import sys
_YT_DLP_PYTHON = os.environ.get("YT_DLP_PYTHON", sys.executable)
```

yt-dlp 已在 requirements.txt 中，与服务器同虚拟环境，`sys.executable -m yt_dlp` 必然可用。
同时确认下载合并参数依赖的 ffmpeg 在 PATH（T0.1 已装）。

### T1.4 Windows 视频播放（B2）—— 本 Phase 最大改动

**决策**: `english_listening` 迁移到 **media_kit**（libmpv 内核，Windows/macOS/Linux/Android/iOS 全支持，MKV/ASS 天然可播，兑现开发文档的格式承诺）。
不选 `video_player_win`：Media Foundation 内核对 MKV 支持差，且非官方维护。

**步骤**:

1. `plugins/english_listening/pubspec.yaml` 替换依赖：

```yaml
  media_kit: ^1.1.0
  media_kit_video: ^1.2.0
  media_kit_libs_windows: ^1.0.0   # 按需再加 media_kit_libs_macos / _android / _ios
  # 移除 video_player
```

2. **新建适配层** `lib/services/media_player_adapter.dart`：封装一个 `MediaController` 类，对外暴露与现有 `VideoPlayerController` 相同的使用面（`initialize()` / `play()` / `pause()` / `seekTo()` / `setPlaybackSpeed()` / `value.position` / `value.duration` / `value.isPlaying` / `addListener()`），内部用 media_kit `Player` + 流订阅实现。
   - 目的：`player_screen.dart`、`typing_screen.dart`、`player_initializer.dart` 只改「创建控制器」一处，其余调用点不动，把改动面压到最小。
3. 视频渲染组件：`widgets/player/video_area.dart` 内改用 `Video(controller: ...)`（media_kit_video）。
4. `main()` 入口（shell 与 standalone）首行加 `MediaKit.ensureInitialized();`。
5. 音频-only 文件（MP3）同样走 media_kit，隐藏视频轨道即可。

**验收**: Windows 上分别打开 MP4 / MKV / MP3 各一个，播放、暂停、拖动、倍速、AB 循环全部正常。

### T1.5 Windows 歌曲音频（B3）

**文件**: `plugins/english_songs/pubspec.yaml`

```yaml
  just_audio_windows: ^0.2.0   # 联邦实现，加入即自动注册，业务代码零改动
```

`record: ^5.0.0` 自带 Windows 实现，录音无需改动。

**验收**: 英文歌插件导入本地音频 + LRC，播放/逐句定位/录音跟唱正常。

### T1.6 统一后端地址配置（B5）

**新建**: `shared/shared_auth/lib/api_config.dart`

```dart
class ApiConfig {
  static Future<String> baseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('backend_url') ?? 'http://localhost:8000';
  }
}
```

**接线点**（全部改为从 ApiConfig 读取）:
1. `shell/lib/main.dart`：`AuthService.initialize(baseUrl: await ApiConfig.baseUrl(), mockMode: true)`（本 Phase 暂留 mock，Phase 2 换真实登录）
2. `ai_service.dart`：删除 `_defaultBaseUrl` 硬编码；新增 Riverpod provider `aiServiceProvider`，baseUrl 取自设置、token 取自 `AuthService`（mock 模式下返回 `'mock-token'`，后端已支持）
3. 替换 3 处 `AIService(getToken: () => 'mock-token')`（`player_screen.dart` L62、`typing_screen.dart` L35、`memorization_provider.dart` L157）为 `ref.read(aiServiceProvider)`
4. `auth_interceptor.dart` L27 的硬编码 localhost 同步改为 ApiConfig（完整修复在 T2.2）
5. 设置页保存后端地址后弹 SnackBar「已保存，重启 App 后生效」（本 Phase 先接受重启生效，热切换在 Phase 3）

**验收**: 设置页把地址改成 `http://127.0.0.1:8000` 重启后，AI 翻译仍正常；改成错误地址时，AI 功能降级且控制台有日志。

### T1.7 启动脚本 + 文档修正（B11）

**新建**:
- `scripts/start_server.ps1`：激活 venv → `uvicorn main:app --host 0.0.0.0 --port 8000`
- `scripts/run_windows.ps1`：`cd platform/shell; flutter run -d windows`
- `scripts/check_all.ps1`：依次对 4 个包跑 `dart analyze` + `flutter test`，任一失败即退出非零

**重写** `README.md`：删除 React/npm 内容，改为「架构简介 + Windows 快速开始（引用 Phase 0 步骤）+ 目录结构 + 文档索引」。

### T1.8 Phase 1 验收清单

```
☑ scripts/start_server.ps1 启动后端，GET /api/health 返回 200
☑ scripts/run_windows.ps1 启动 Windows 客户端，进入首页看到 3 个插件
☐ 导入本地 MP4 + SRT → 播放 → 字幕 CEFR 着色 → 搭配高亮
☐ MKV 文件可播放；MP3 音频可播放
☐ AI 翻译 / 查词 / 语法分析返回真实结果（Groq Key 生效）
☐ 无字幕视频 → AI 转写生成 SRT（ffmpeg + Groq Whisper）
☐ 收藏单词/句子 → 闪卡插件生成卡片 → SM-2 复习流程正常
☐ 粘贴 B 站链接 → 解析 → 下载 → 播放（yt-dlp + sys.executable 生效）
☐ 英文歌插件：导入音频+歌词 → 播放 → 录音跟唱
☑ dart analyze 全部 0 error
```

> **验证记录（2026-11-26）**：
> - `flutter build windows --debug` 成功（修复：ATL 组件补装、record 升级 ^6.2.1 解决 record_linux 接口不兼容、CMake 加 `/utf-8` 解决 CP936 下 C4819）。
> - `scripts/check_all.ps1` 全绿（shell + 3 插件 analyze/test；shared 三包另行验证通过；遗留 Calculator 模板测试已替换为真实冒烟测试）。
> - 后端：`/api/health` 200；无 Key 时 `/api/ai/translate` 优雅返回 503（不再 500 崩溃）；yt-dlp 2026.11.23 在 venv 内可导入，`sys.executable` 启动器生效。
> - 首页 3 插件卡片由 shell widget test 断言通过；客户端 exe 启动正常。
> - **待人工验收**：上表未勾选项需本机交互验证；AI 真实结果需先在 `platform/server/.env` 填入 `GROQ_API_KEY`。全部通过后再打 tag `v0.2-mvp`。

---

## 5. Phase 2 · 真实账号 + 数据同步（2.0 天）

> 目标：摘掉 mock 面具，注册/登录/刷新真正可用；「自动同步」开关产生真实效果。
> 策略：**离线优先**。未登录 = 本地模式（现 mock 行为，数据存本地）；登录后 = 本地 + 云端同步。

### T2.1 接通登录流程（B10）

**文件**: `shell/lib/main.dart`、`screens/login_screen.dart`、`screens/home_screen.dart`

1. `main.dart` 改为：读取 prefs `auth_mode`（`local` / `account`，默认 `local`）。
   - `local` → `AuthService.initialize(mockMode: true, baseUrl: ...)`（现状）
   - `account` → `AuthService.initialize(mockMode: false, baseUrl: ...)`，内部走已有的 token 校验/刷新逻辑
2. 登录页增加「本地模式（不同步）」入口按钮：写 `auth_mode=local` 后直接进首页。
3. 首页 AppBar 增加用户菜单：本地模式显示「登录以同步」；账号模式显示用户名 + 退出登录（调 `AuthService.logout()`，清 `auth_mode`，回登录页）。
4. 注册/登录错误按 DEVELOPMENT_DOCS P0-01 的异常表展示（409 用户名占用、401 凭据错误、网络不可达不阻塞本地使用）。

### T2.2 修复 Token 刷新拦截器（B9）

**文件**: `shared_auth/lib/auth_interceptor.dart`（重写）

1. 拦截器持有 `AuthService.dio` 引用（构造传入），刷新成功后：更新 prefs **并**更新 dio 默认 Header。
2. 刷新成功后用新 token **重放原请求**（`dio.fetch(err.requestOptions)`），把结果交给 `handler.resolve(response)`；刷新失败才 `handler.next(err)` 并广播登出事件。
3. 加并发锁：多个请求同时 401 时只触发一次刷新，其余排队等待。
4. baseUrl 从 ApiConfig 读取（去掉硬编码）。

**验收**: 手动把 access_token 过期时间调成 1 分钟（服务端 `.env` 加 `ACCESS_TOKEN_EXPIRE_HOURS` 临时测试），过期后任意操作无感续期，不弹登录页。

### T2.3 实现真正的 SyncService（B8）

**文件**: `shared_db/lib/sync_service.dart`（重写核心逻辑）

后端 `/api/sync/push`、`/api/sync/pull` 已实现（LWW、按 `updated_at` 增量），客户端按以下协议对接：

```
sync() 流程:
1. 未登录（mock）→ 直接 return
2. push: 对每张注册表查询 updated_at > last_synced_at 的行 →
   POST /api/sync/push { last_synced_at, items: [{table, id, data, updated_at}] }
3. pull: GET /api/sync/pull?since=last_synced_at →
   对返回 6 张表逐行 upsert：
   - 本地不存在 → 插入
   - 本地存在 → 比较 updated_at，远端更新才覆盖（Last-Write-Wins）
4. 更新 SyncStatus.lastSyncedAt / serverGeneration
5. 失败（网络/401）→ 记日志，下次重试，不打断用户
```

1. 注册 6 张表：`favorites`、`flashcards`、`flashcard_reviews`、`collocations`、`typing_results`、`ab_history`（注意客户端 drift 表名与后端 `_TABLE_MAP` 的字段名映射，写一个统一的 `toJson/fromJson` 映射层，snake_case 对齐）。
2. `flashcard_reviews`、`ab_history` 等无 `updated_at` 的表用 `created_at`/`reviewed_at` 兜底（后端已支持）。
3. 触发时机：App 启动后 10s 首次同步；`autoSync=true` 时每 5 分钟周期同步；收藏/复习等写操作后 debounce 3s 追加一次。
4. 设置页「同步」区增强：显示上次同步时间、立即同步按钮、同步中/失败状态。

**验收（双端模拟）**: 本机跑两个客户端实例（Windows + `flutter run -d web` 或第二份文档目录数据库），A 收藏一个词 → B 在 5 分钟内看到；B 复习一张卡 → A 的到期队列同步更新。

### T2.4 Phase 2 验收清单

```
☐ 新用户注册（含密码强度校验）→ 自动登录进首页
☐ 退出登录 → 回登录页；「本地模式」可离线使用全部功能
☐ 断网启动 → 本地模式正常，不卡死在登录页
☐ access_token 过期 → 拦截器无感刷新并重放请求
☐ 两端登录同一账号 → 收藏/闪卡/复习记录双向同步
☐ 关闭「自动同步」→ 不再周期上传；手动「立即同步」仍可用
☐ dart analyze 0 error，现有测试全绿
```

---

## 6. Phase 3 · 健壮性与体验补齐（1.5 天）

### T3.1 AI 错误可感知（延续 v1.0 Phase 0 精神）

现状：`ai_service.dart` 失败只 `debugPrint` 返回 null，UI 无提示。
- `AIService` 各方法在 non-200 时抛出带语义的 `AiServiceException`（区分 401/503/网络不可达/超时）。
- 调用侧（翻译/查词/语法/导师聊天面板）捕获后 SnackBar 提示：「AI 服务不可用，请检查后端地址与 API Key」；本地词典功能（CEFR/搭配）不受影响。
- 转写失败给出具体原因（ffmpeg 缺失 / Key 未配置 / 文件不存在），对应后端 503 detail 直接透传。

### T3.2 spec.md 遗留 P3 收尾（B13）

1. **schema v5 迁移**：`ListeningHistory` 增加 `subtitleExtension` 可空列（`m.addColumn`），保存历史时写入，`_playFromHistory` 优先读库字段。
2. **文件失效提示**：历史记录/媒体记录点击播放前 `File.exists()` 检查，不存在则对话框「文件已移动或删除」+「删除该记录」按钮。

### T3.3 设置页增强

- 后端地址保存后**热生效**：`AuthService` 增加 `updateBaseUrl()`，同步更新 dio 与 `aiServiceProvider`（invalidate），无需重启。
- 新增「服务状态」卡片：一键检测 `/api/health`、AI 提供商可用性（后端加 `GET /api/ai/status` 返回各 provider 配置状态，不回传 Key 内容）。

### T3.4 代码结构收尾（B14，纯搬迁不改逻辑）

| 任务 | 目标 |
|------|------|
| `player_screen.dart`（1395 行）继续拆分 | 状态机/字幕联动逻辑下沉到 `player/` 子目录，主文件 ≤ 400 行 |
| `typing_screen.dart`（1042 行）拆分 | 输入区/评分区/结果区拆为 `widgets/typing/` 子组件 |
| `songs/player_screen.dart`（1079 行）拆分 | 同上策略 |
| 两份 `subtitle_parser.dart` 合并 | 确认 `utils/`（98 行）与 `services/`（460 行）职责，保留 services 版，utils 版改为 re-export 或删除并改引用 |

> 放宽说明：v1.0 的「≤300 行」目标对播放器这类状态密集页面不现实，本轮目标 ≤ 400 行且职责单一即可，避免为拆而拆。

### T3.5 Phase 3 验收清单

```
☐ 关掉后端 → 点 AI 翻译 → 明确错误提示，CEFR 着色仍正常
☐ 删除一个已导入的视频文件 → 点历史记录 → 友好提示 + 可删除记录
☐ 旧版本数据库升级 v5 后历史数据完好
☐ 修改后端地址不重启即生效
☐ 服务状态卡片正确显示后端/AI 可用性
☐ 拆分后全流程回归（同 T1.8 清单）
```

---

## 7. Phase 4 · 质量 / 安全 / 性能（1.5 天）

### T4.1 后端测试（从零到一）

**新建**: `server/tests/`（pytest + httpx.AsyncClient + 内存 SQLite）

| 测试文件 | 覆盖 |
|----------|------|
| `test_auth.py` | 注册/登录/刷新/me；409 重复、401 错误凭据、密码强度 |
| `test_sync.py` | push 新行/更新行、pull 增量（since）、LWW、generation 递增 |
| `test_ai.py` | mock `_call_ai_fallback`：缓存命中/未命中、503 无提供商、JSON 解析容错（```包裹/杂质前后缀） |
| `test_favorites.py` | CRUD + 用户隔离（A 看不到 B 的数据） |

### T4.2 安全加固（B12）

1. `config.py`：`secret_key` 无默认值，未配置直接启动失败（fail-fast）；`.env.example` 给生成命令。
2. `middleware/auth.py`：`mock-token` 后门仅在 `settings.debug=True` 时开放；生产默认关闭。
3. `main.py`：CORS 从 `*` 改为可配置白名单（默认 `http://localhost:*`），`allow_credentials=True` 与 `*` 并存本身违反 CORS 规范。
4. 服务器日志：`print` 全部替换为 `logging`（uvicorn 默认格式），AI 调用记录 provider/耗时/状态码，不记录 Key 与用户文本全文。

### T4.3 客户端测试补齐 + 一键校验

- 补：`SyncService`（push/pull/LWW，mock dio）、`AuthInterceptor`（401 刷新重放）、`ApiConfig`。
- shared 三个包的占位测试（各 12 行）替换为真实用例。
- `scripts/check_all.ps1` 纳入后端 `pytest`，作为每个 Phase 的统一验收命令。

### T4.4 性能小项（低成本高收益）

1. AI 缓存清理：后端启动时 + 每 24h 删除 `expires_at < now` 的 `AiCache` 行与过期字幕缓存文件。
2. `player_screen` 历史保存：确认仅播放中写库（v1.0 T0.11 回归验证）。
3. 字幕面板长列表：确认 `ScrollablePositionedList` 或等价懒加载已生效（v1.0 T3.4 回归验证），1000 句滚动无卡顿。

### T4.5 Phase 4 验收清单

```
☐ pytest 全绿；scripts/check_all.ps1 一键通过（4 包 analyze+test + pytest）
☐ 不配 SECRET_KEY 启动后端 → 明确报错退出
☐ debug=False 时 mock-token 请求返回 401
☐ AI 缓存过期行被自动清理
☐ 日志中无 API Key 明文
```

---

## 8. Phase 5 · 功能增强路线图（可选，按需排期）

> 以下为「用起来之后」的增值项，每项独立可交付，不阻塞前面任何 Phase。

| 优先级 | 功能 | 说明 | 预估 |
|--------|------|------|------|
| P1 | 听力插件跟读评分 | 复用 english_songs 的 `record` + `scoring_service`，抽到 shared 层共享 | 1.5 天 |
| P1 | Anki .apkg 导出（含音频切片） | 后端已有 anki_parser（导入方向），补导出方向；音频切片走 ffmpeg | 2 天 |
| P2 | 学习统计仪表盘 | 每日听写时长/正确率曲线、词汇量增长、连续打卡（数据已在 typing_results/flashcard_reviews） | 1.5 天 |
| P2 | 网盘导入（US-03） | 百度网盘/夸克开放 API，OAuth + 文件列表选择 | 3 天+ |
| P3 | 移动端打包验证 | Android 优先（media_kit 已支持），验证响应式布局与触摸交互 | 1 天 |
| P3 | AI 生成插件（Phase 3+ 愿景） | 按 PLUGIN_SPEC.md 生成插件骨架，远期项 | 未估 |

---

## 9. 风险与回滚

| 风险 | 概率 | 影响 | 缓解 |
|------|------|------|------|
| media_kit 迁移破坏现有播放逻辑 | 中 | 高 | 适配层保持原 API 面；先只改 player_initializer 一处灰度验证；失败可回退 video_player + Web 端验证 |
| VS Build Tools 安装失败/体积大 | 中 | 中 | 备选：先用 `flutter run -d web` 验证业务（Web 端 video_player 可用），桌面编译问题单独排查 |
| 同步 LWW 冲突丢数据 | 低 | 高 | 首次同步前自动备份本地 shared.db 到 `shared.db.bak-<日期>`；push 前日志记录行数 |
| Groq 免费额度限流 | 中 | 低 | 兜底链已支持多提供商；.env 配第二个 Key（DeepSeek）即自动切换 |
| schema v5 迁移失败 | 低 | 高 | 仅 addColumn 可空列，安全变更；迁移前同样备份 |

**回滚策略**: 每 Phase 独立分支，验收不过不合回 main；数据库变更前自动备份（见上）。

---

## 10. 每日执行建议

```
Day 1 上午: Phase 0 环境搭建（安装等待期间可先读 PLUGIN_SPEC.md）
Day 1 下午: T1.1~T1.3 后端三连修 + T1.7 脚本文档
Day 2:      T1.4 media_kit 迁移（最大块，独占一天）
Day 3 上午: T1.5/T1.6 收尾 → Phase 1 全流程验收
Day 3 下午: T2.1 登录流程
Day 4:      T2.2 拦截器 + T2.3 SyncService
Day 5 上午: Phase 2 双端同步验收
Day 5 下午: T3.1/T3.2 错误提示 + 遗留 P3
Day 6:      T3.3/T3.4 设置增强 + 结构收尾
Day 7:      Phase 4 测试/安全/性能 + 总验收
```

**每 Phase 完成的固定动作**:
1. `scripts/check_all.ps1` 全绿
2. 对照该 Phase 验收清单逐项勾选
3. git 提交并打 tag：`v0.2-mvp` / `v0.3-sync` / `v0.4-hardened`

---

## 附录 A · 关键文件索引

| 关注点 | 文件 |
|--------|------|
| 外壳入口（mock 开关） | `platform/shell/lib/main.dart` |
| 认证服务 / 拦截器 | `platform/shared/shared_auth/lib/auth_service.dart` / `auth_interceptor.dart` |
| 同步空壳 | `platform/shared/shared_db/lib/sync_service.dart` |
| 客户端数据库 / 迁移 | `platform/shared/shared_db/lib/database.dart`（当前 v4） |
| AI 客户端（硬编码处） | `platform/plugins/english_listening/lib/services/ai_service.dart` |
| AI 服务端（mlx 崩溃点） | `platform/server/routers/ai.py` L329-352 |
| 服务端配置 | `platform/server/config.py` |
| yt-dlp 启动器 | `platform/server/routers/video.py` L19 |
| 视频播放依赖 | `platform/plugins/english_listening/pubspec.yaml` |
| 歌曲音频依赖 | `platform/plugins/english_songs/pubspec.yaml` |
| 设置页（后端地址/自动同步） | `platform/plugins/english_listening/lib/screens/settings_screen.dart` |

## 附录 B · 与 v1.0 计划的关系

- v1.0 的 Phase 0（吞异常）、Phase 3（索引/缓存）、Phase 5（部分测试）**已完成**，本方案不重复。
- v1.0 的 Phase 1（拆分）**部分完成**，剩余部分并入本方案 T3.4，且放宽行数目标。
- v1.0 未覆盖的 **平台适配（Windows）、配置接线、真实账号、同步落地** 是本方案的核心增量。