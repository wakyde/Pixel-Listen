---
kind: business_term
name: Business Glossary
category: business_term
scope:
    - '**'
---

### Pixel Listen
- Definition：Internal product name of the pixel-art styled English listening practice tool. The repo contains the Flutter shell, three learning plugins (English Listening, English Songs, Flashcards), shared libraries, and a Python FastAPI backend.
- Aliases：Pixel-Listen

### shell
- Definition：The top-level Flutter app that hosts and launches the three feature plugins (english_listening, english_songs, flashcards) via path dependencies. It also holds shared UI/auth/db packages and the login/home screens.
- Aliases：主壳、外壳

### 插件
- Definition：Feature modules packaged as independent Flutter packages under `platform/plugins/`: english_listening (video/audio player with subtitles, CEFR coloring, AB loop, shadowing), english_songs (MP3/LRC playback with recording), flashcards (SM-2 spaced repetition with Anki import/export). Each exposes a `plugin.dart` entry point consumed by the shell.
- Aliases：plugins

### shared_*
- Definition：Cross-cutting Flutter packages under `platform/shared/`: `shared_ui` (theme/responsive widgets), `shared_auth` (AuthService, token interceptor, auth provider), `shared_db` (Drift database, SyncService stub). Reused by all plugins and the shell.
- Aliases：共享包

### CEFR
- Definition：Common European Framework of Reference for Languages vocabulary levels used to color-code words in the listening player. Vocabulary data is bundled as `assets/cefr_vocabulary.json`.
- Aliases：CEFR词汇表

### AB Loop
- Definition：Playback feature allowing users to select a start/end segment and repeat it; the selected range persists across sessions and is stored in the `ab_history` table.
- Aliases：AB循环

### Shadowing Mode
- Definition：Pronunciation practice mode where the user records their voice along with the audio; recordings are stored locally and can be exported as part of Anki decks.
- Aliases：跟读模式、shadowing

### SM-2
- Definition：Spaced Repetition Method 2 algorithm powering the flashcard review scheduler. Implemented in the flashcards plugin with unit tests.
- Aliases：SM2

### LWW
- Definition：Last-Write-Wins conflict resolution strategy for multi-device sync: when two devices modify the same row, the one with the newer `updated_at` timestamp wins during pull.
- Aliases：最后写入获胜

### B站链接
- Definition：Bilibili video URLs pasted into the app; the backend resolves them via curl-cffi + yt-dlp, downloads the media, and serves it to the player. Requires ffmpeg in PATH.
- Aliases：Bilibili link

### Anki 导出
- Definition：Export of favorites/collocations/sentence clips into Anki `.apkg` deck format, optionally including embedded audio slices extracted via ffmpeg.
- Aliases：anki_export、.apkg

### 本地模式
- Definition：Auth mode where the app runs without a server account — all data stays in the local Drift database, no sync occurs. Selected by writing `auth_mode=local` in prefs.
- Aliases：local mode

### 账号模式
- Definition：Auth mode where the app connects to the backend, performs real registration/login, and enables multi-device sync via push/pull endpoints.
- Aliases：account mode

### mock-token
- Definition：Backdoor bearer token accepted by the backend middleware when `settings.debug=True`, allowing unauthenticated access for development/testing. Intended to be disabled in production.
- Aliases：mock token
