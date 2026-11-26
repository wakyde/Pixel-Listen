---
kind: external_dependency
name: just_audio — audio playback (needs just_audio_windows on desktop)
slug: just-audio
category: external_dependency
category_hints:
    - client_constraint
scope:
    - '**'
source_files:
    - platform/plugins/english_songs/pubspec.yaml
---

Used by the english_songs plugin for MP3/LRC playback. On Windows desktop the base package lacks a native implementation; the plan adds `just_audio_windows` as a federated extension. The `record` package (also declared) already ships a Windows implementation for voice recording.