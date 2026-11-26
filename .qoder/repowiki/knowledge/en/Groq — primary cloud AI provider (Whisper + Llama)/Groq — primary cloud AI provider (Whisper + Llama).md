---
kind: external_dependency
name: Groq — primary cloud AI provider (Whisper + Llama)
slug: groq
category: external_dependency
category_hints:
    - vendor_identity
scope:
    - '**'
source_files:
    - platform/server/config.py
    - platform/server/routers/ai.py
---

Configured via `GROQ_API_KEY` in `.env`. Used for both Whisper transcription and text LLM calls. The plan designates Groq as the recommended provider (free tier covers both whisper-large-v3 and llama-3.3-70b-versatile); DeepSeek/Gemini are listed as alternatives.