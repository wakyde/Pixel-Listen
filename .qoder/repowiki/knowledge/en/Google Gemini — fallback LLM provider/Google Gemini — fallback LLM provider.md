---
kind: external_dependency
name: Google Gemini — fallback LLM provider
slug: gemini
category: external_dependency
category_hints:
    - vendor_identity
scope:
    - '**'
source_files:
    - platform/server/config.py
    - platform/server/routers/ai.py
---

Optional provider configured via `GEMINI_API_KEY`. Invoked after Ollama and MLX in the AI fallback chain. Uses the OpenAI-compatible chat completions shape.