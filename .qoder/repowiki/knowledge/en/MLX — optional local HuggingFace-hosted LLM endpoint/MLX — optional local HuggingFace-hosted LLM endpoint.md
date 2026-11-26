---
kind: external_dependency
name: MLX — optional local HuggingFace-hosted LLM endpoint
slug: mlx-hf
category: external_dependency
category_hints:
    - vendor_identity
scope:
    - '**'
source_files:
    - platform/server/config.py
    - platform/server/routers/ai.py
---

Optional provider at `settings.mlx_base_url` calling `/v1/chat/completions` with `settings.mlx_model`. Currently commented out in config.py; `_call_mlx` returns None when base_url is unset, so it is effectively disabled until re-enabled.