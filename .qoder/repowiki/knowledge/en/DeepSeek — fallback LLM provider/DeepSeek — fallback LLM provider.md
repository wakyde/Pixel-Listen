---
kind: external_dependency
name: DeepSeek — fallback LLM provider
slug: deepseek
category: external_dependency
category_hints:
    - vendor_identity
scope:
    - '**'
source_files:
    - platform/server/config.py
    - platform/server/routers/ai.py
---

Optional provider configured via `DEEPSEEK_API_KEY`. Invoked after Ollama → MLX → Gemini in the AI fallback chain. Uses the OpenAI-compatible chat completions shape.