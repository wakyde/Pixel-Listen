---
kind: external_dependency
name: curl-cffi — anti-bot bypass for Chinese video sites
slug: curl-cffi
category: external_dependency
category_hints:
    - framework_behavior
scope:
    - '**'
source_files:
    - platform/server/requirements.txt
    - platform/server/routers/video.py
---

Installed in requirements.txt and used by the video router to bypass anti-bot protections when scraping Bilibili pages before handing off to yt-dlp.