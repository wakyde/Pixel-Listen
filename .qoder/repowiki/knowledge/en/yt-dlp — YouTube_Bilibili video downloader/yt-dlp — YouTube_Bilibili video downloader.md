---
kind: external_dependency
name: yt-dlp — YouTube/Bilibili video downloader
slug: yt-dlp
category: external_dependency
category_hints:
    - framework_behavior
scope:
    - '**'
source_files:
    - platform/server/routers/video.py
    - platform/server/requirements.txt
---

Used by the video router to fetch media from Bilibili links. On Windows the default `python3.11` subprocess call fails; the fix is to invoke it via `sys.executable -m yt_dlp` (or the `YT_DLP_PYTHON` env var). Requires ffmpeg in PATH for merging streams.