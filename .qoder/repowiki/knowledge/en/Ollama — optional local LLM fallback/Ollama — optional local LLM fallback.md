---
kind: external_dependency
name: Ollama — optional local LLM fallback
slug: ollama
category: external_dependency
category_hints:
    - vendor_identity
    - client_constraint
scope:
    - '**'
source_files:
    - platform/server/config.py
    - platform/server/routers/ai.py
---

Optional local inference provider at `settings.ollama_base_url` (default `http://localhost:11434`) using model `settings.ollama_model` (default `qwen2.5:7b`). Called first in `_call_ai_fallback`; if unavailable the chain continues to MLX → Gemini → DeepSeek → Groq. Not required for basic operation.