---
kind: external_dependency
name: video_player — current video backend (Windows unsupported)
slug: video-player
category: external_dependency
category_hints:
    - client_constraint
scope:
    - '**'
source_files:
    - platform/plugins/english_listening/pubspec.yaml
---

Currently declared in `english_listening` pubspec but does NOT support Windows desktop; opening any video throws MissingPluginException. The optimization plan proposes migrating to `media_kit` (libmpv-based) to gain Windows/MKV/ASS support, but this change has not been applied yet.