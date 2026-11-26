# AI Providers Configuration

<cite>
**Referenced Files in This Document**
- [config.py](file://platform/server/config.py)
- [ai.py](file://platform/server/routers/ai.py)
- [DEVELOPMENT_DOCS.md](file://DEVELOPMENT_DOCS.md)
- [OPTIMIZATION_PLAN.md](file://OPTIMIZATION_PLAN.md)
</cite>

## Table of Contents
1. [Introduction](#introduction)
2. [Project Structure](#project-structure)
3. [Core Components](#core-components)
4. [Architecture Overview](#architecture-overview)
5. [Detailed Component Analysis](#detailed-component-analysis)
6. [Dependency Analysis](#dependency-analysis)
7. [Performance Considerations](#performance-considerations)
8. [Troubleshooting Guide](#troubleshooting-guide)
9. [Conclusion](#conclusion)

## Introduction
This document explains how Pixel Listen’s backend configures and manages multiple AI providers for text tasks and transcription. It covers environment variable setup, configuration file structure, provider selection and fallback behavior, authentication methods, connection parameters, runtime considerations, rate limiting notes, and performance optimization guidance.

The supported providers include:
- Ollama (local OpenAI-compatible chat endpoint)
- MLX (local or remote OpenAI-compatible chat endpoint)
- Gemini (Google Generative Language API)
- DeepSeek (OpenAI-compatible chat endpoint)
- Groq (OpenAI-compatible chat endpoint)
- Groq Whisper (audio transcription via Groq)

Note: The repository does not implement a dedicated OpenAI provider client; OpenAI-style endpoints are used by Ollama, MLX, DeepSeek, and Groq.

## Project Structure
Pixel Listen’s AI provider configuration lives primarily in the backend FastAPI server:
- `platform/server/config.py` defines typed settings loaded from `.env`.
- `platform/server/routers/ai.py` implements provider clients, fallback logic, caching, and API routes.
- Documentation files describe expected environment variables and operational behavior.

```mermaid
graph TB
A["FastAPI Server"] --> B["Settings Loader<br/>platform/server/config.py"]
A --> C["AI Router<br/>platform/server/routers/ai.py"]
C --> D["Ollama Client"]
C --> E["MLX Client"]
C --> F["Gemini Client"]
C --> G["DeepSeek Client"]
C --> H["Groq Chat Client"]
C --> I["Groq Whisper Transcription"]
B --> J[".env File"]
```

**Diagram sources**
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)

**Section sources**
- [config.py:1-23](file://platform/server/config.py#L1-L23)
- [ai.py:1-20](file://platform/server/routers/ai.py#L1-L20)

## Core Components
- Settings model: Centralizes all provider-related configuration values and loads them from `.env`.
- Provider clients: Individual async functions call each provider with appropriate headers, URLs, models, and timeouts.
- Fallback orchestrator: Tries providers in a fixed order until one succeeds.
- Transcription helper: Uses Groq Whisper for audio-to-text transcription.
- Caching layer: Reduces repeated calls to external APIs.

Key responsibilities:
- Environment-driven configuration
- Authentication per provider
- Connection parameters (base URL, model name, timeout)
- Provider selection and fallback
- Graceful error handling and status reporting

**Section sources**
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)

## Architecture Overview
The AI router exposes several endpoints that build prompts and delegate to `_call_ai_fallback`, which sequentially tries local and cloud providers. Transcription is handled separately through Groq Whisper.

```mermaid
sequenceDiagram
participant Client as "Client"
participant Router as "AI Router"
participant Fallback as "_call_ai_fallback"
participant Ollama as "Ollama Client"
participant MLX as "MLX Client"
participant Gemini as "Gemini Client"
participant DeepSeek as "DeepSeek Client"
participant Groq as "Groq Chat Client"
Client->>Router : POST /api/ai/translate
Router->>Fallback : Build prompt + system_prompt
Fallback->>Ollama : Try first
alt Ollama success
Ollama-->>Fallback : content
Fallback-->>Router : result
else Ollama fails
Fallback->>MLX : Try next
alt MLX success
MLX-->>Fallback : content
Fallback-->>Router : result
else MLX fails
Fallback->>Gemini : Try next
alt Gemini success
Gemini-->>Fallback : content
Fallback-->>Router : result
else Gemini fails
Fallback->>DeepSeek : Try next
alt DeepSeek success
DeepSeek-->>Fallback : content
Fallback-->>Router : result
else DeepSeek fails
Fallback->>Groq : Try last
alt Groq success
Groq-->>Fallback : content
Fallback-->>Router : result
else All fail
Fallback-->>Router : None
Router-->>Client : 503 AI_SERVICE_UNAVAILABLE
end
end
end
end
end
```

**Diagram sources**
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)
- [ai.py:228-351](file://platform/server/routers/ai.py#L228-L351)

## Detailed Component Analysis

### Settings and Environment Variables
The settings class reads configuration from `.env` and provides defaults where applicable.

Provider-related settings:
- `ollama_base_url`: Base URL for Ollama’s OpenAI-compatible chat endpoint. Default points to localhost.
- `ollama_model`: Model name used when calling Ollama.
- `gemini_api_key`: API key for Google Generative Language API.
- `deepseek_api_key`: API key for DeepSeek chat completions.
- `groq_api_key`: API key for Groq chat and Whisper transcription.
- `mlx_base_url` and `mlx_model`: Optional base URL and model for an MLX-compatible endpoint.

Environment loading:
- The settings loader uses a `.env` file with UTF-8 encoding.

Recommended `.env` entries:
- `OLLAMA_BASE_URL=http://localhost:11434`
- `OLLAMA_MODEL=qwen2.5:7b`
- `GEMINI_API_KEY=your-gemini-key`
- `DEEPSEEK_API_KEY=your-deepseek-key`
- `GROQ_API_KEY=your-groq-key`
- `MLX_BASE_URL=http://localhost:8080` (optional)
- `MLX_MODEL=your-mlx-model` (optional)

Authentication methods:
- Ollama: No header required; relies on base URL and model name.
- MLX: No header required; relies on base URL and model name.
- Gemini: Query parameter `key={API_KEY}` appended to the request URL.
- DeepSeek: Header `Authorization: Bearer {API_KEY}`.
- Groq: Header `Authorization: Bearer {API_KEY}`.

Connection parameters:
- Timeouts: Most provider clients use a 60-second timeout; Groq Whisper uses a longer timeout due to audio processing.
- Trust environment: MLX client disables proxy/env-based trust to avoid unintended network routing.

**Section sources**
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [ai.py:228-351](file://platform/server/routers/ai.py#L228-L351)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)

### Provider Clients

#### Ollama Client
- Endpoint: `{ollama_base_url}/v1/chat/completions`
- Payload: OpenAI-compatible chat format with system and user messages.
- Behavior: Returns the first message content if present; otherwise falls back to reasoning field. Logs status and body on non-success responses.

#### MLX Client
- Endpoint: `{mlx_base_url}/v1/chat/completions`
- Payload: OpenAI-compatible chat format with temperature and max tokens.
- Behavior: Disables environment trust; logs status and body on non-success responses.

#### Gemini Client
- Endpoint: Google Generative Language API v1beta generateContent.
- Authentication: API key passed as query parameter.
- Payload: System instruction and contents parts.

#### DeepSeek Client
- Endpoint: `https://api.deepseek.com/v1/chat/completions`
- Authentication: Bearer token header.
- Payload: OpenAI-compatible chat format.

#### Groq Chat Client
- Endpoint: `https://api.groq.com/openai/v1/chat/completions`
- Authentication: Bearer token header.
- Payload: OpenAI-compatible chat format.

#### Groq Whisper Transcription
- Endpoint: `https://api.groq.com/openai/v1/audio/transcriptions`
- Authentication: Bearer token header.
- Input: Audio file uploaded as multipart form data.
- Output: Verbose JSON containing segments or full text.

```mermaid
classDiagram
class Settings {
+string ollama_base_url
+string ollama_model
+string gemini_api_key
+string deepseek_api_key
+string groq_api_key
+string mlx_base_url
+string mlx_model
}
class OllamaClient {
+call(prompt, system_prompt) string?
}
class MLXClient {
+call(prompt, system_prompt) string?
}
class GeminiClient {
+call(prompt, system_prompt) string?
}
class DeepSeekClient {
+call(prompt, system_prompt) string?
}
class GroqChatClient {
+call(prompt, system_prompt) string?
}
class GroqWhisperClient {
+transcribe(audio_path) dict
}
Settings --> OllamaClient : "uses"
Settings --> MLXClient : "uses"
Settings --> GeminiClient : "uses"
Settings --> DeepSeekClient : "uses"
Settings --> GroqChatClient : "uses"
Settings --> GroqWhisperClient : "uses"
```

**Diagram sources**
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [ai.py:228-351](file://platform/server/routers/ai.py#L228-L351)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)

**Section sources**
- [ai.py:228-351](file://platform/server/routers/ai.py#L228-L351)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)

### Provider Selection and Fallback Strategy
The fallback function attempts providers in this order:
1. Ollama
2. MLX
3. Gemini
4. DeepSeek
5. Groq

If none return a valid response, the router returns a 503 error indicating AI service unavailability.

```mermaid
flowchart TD
Start(["Start _call_ai_fallback"]) --> Ollama["Try Ollama"]
Ollama --> OllamaOK{"Ollama returned content?"}
OllamaOK --> |Yes| ReturnOllama["Return Ollama result"]
OllamaOK --> |No| MLX["Try MLX"]
MLX --> MLXOK{"MLX returned content?"}
MLXOK --> |Yes| ReturnMLX["Return MLX result"]
MLXOK --> |No| Gemini["Try Gemini"]
Gemini --> GeminiOK{"Gemini returned content?"}
GeminiOK --> |Yes| ReturnGemini["Return Gemini result"]
GeminiOK --> |No| DeepSeek["Try DeepSeek"]
DeepSeek --> DeepSeekOK{"DeepSeek returned content?"}
DeepSeekOK --> |Yes| ReturnDeepSeek["Return DeepSeek result"]
DeepSeekOK --> |No| Groq["Try Groq"]
Groq --> GroqOK{"Groq returned content?"}
GroqOK --> |Yes| ReturnGroq["Return Groq result"]
GroqOK --> |No| Fail["Return None"]
ReturnOllama --> End(["End"])
ReturnMLX --> End
ReturnGemini --> End
ReturnDeepSeek --> End
ReturnGroq --> End
Fail --> End
```

**Diagram sources**
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)

**Section sources**
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)

### Transcription Flow
Transcription uses Groq Whisper exclusively. Before transcription, the server checks for a cached SRT file and validates that `GROQ_API_KEY` is configured.

```mermaid
sequenceDiagram
participant Client as "Client"
participant Router as "AI Router"
participant FS as "Filesystem Cache"
participant FFmpeg as "FFmpeg"
participant GroqW as "Groq Whisper"
Client->>Router : POST /api/ai/transcribe {media_path}
Router->>FS : Check cache by media hash
alt Cache hit
FS-->>Router : srt_content
Router-->>Client : 200 {srt_content, cached=true}
else Cache miss
Router->>Router : Validate GROQ_API_KEY
Router->>FFmpeg : Extract audio to MP3
FFmpeg-->>Router : audio_path
Router->>GroqW : Upload audio + whisper model
GroqW-->>Router : verbose_json
Router->>FS : Write SRT cache
Router-->>Client : 200 {srt_content, cached=false}
end
```

**Diagram sources**
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)
- [ai.py:143-154](file://platform/server/routers/ai.py#L143-L154)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)

**Section sources**
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)
- [ai.py:143-154](file://platform/server/routers/ai.py#L143-L154)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)

### Caching and Performance
- Text task caching: Hashes input text and stores results in a database table with a 24-hour expiration.
- Subtitle caching: Stores generated SRT files on disk keyed by media path hash.
- These mechanisms reduce external API usage and improve response times.

**Section sources**
- [ai.py:200-226](file://platform/server/routers/ai.py#L200-L226)
- [ai.py:130-140](file://platform/server/routers/ai.py#L130-L140)

## Dependency Analysis
The AI router depends on:
- Settings from `config.py`
- HTTP client (`httpx`) for provider calls
- Database session for caching
- OS utilities for audio extraction and file operations

```mermaid
graph LR
Config["config.Settings"] --> Router["routers.ai"]
Router --> HTTPX["httpx.AsyncClient"]
Router --> DB["SQLAlchemy AsyncSession"]
Router --> OS["os/subprocess/pathlib"]
```

**Diagram sources**
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [ai.py:1-18](file://platform/server/routers/ai.py#L1-L18)

**Section sources**
- [ai.py:1-18](file://platform/server/routers/ai.py#L1-L18)
- [config.py:6-20](file://platform/server/config.py#L6-L20)

## Performance Considerations
- Prefer local providers (Ollama, MLX) to avoid network latency and quota limits.
- Use caching aggressively; many endpoints check caches before calling AI.
- Tune timeouts:
  - Text providers: 60 seconds is sufficient for most requests.
  - Transcription: Longer timeout accommodates audio processing.
- Keep model names aligned with available models on Ollama/MLX endpoints.
- Avoid unnecessary retries; the current fallback is sequential without explicit retry loops.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide

Common issues and resolutions:
- Missing API keys:
  - Ensure `GROQ_API_KEY`, `GEMINI_API_KEY`, `DEEPSEEK_API_KEY` are set in `.env` when using those providers.
  - For transcription, missing `GROQ_API_KEY` will cause a 503 error with a clear detail message.
- Ollama unreachable:
  - Verify `OLLAMA_BASE_URL` points to a running Ollama instance.
  - Confirm `OLLAMA_MODEL` matches a downloaded model.
- Gemini connectivity:
  - Ensure the API key is valid and the endpoint is reachable.
- DeepSeek/Groq errors:
  - Validate bearer tokens and quotas.
  - Check for 429 responses indicating rate limits.
- Transcription failures:
  - Confirm FFmpeg is installed and accessible.
  - Verify the media file exists and is readable.
  - Check Groq API key and quota.

Operational notes:
- If all providers fail, endpoints return `AI_SERVICE_UNAVAILABLE`.
- Some endpoints parse structured JSON from provider responses; malformed output may trigger parse errors.

**Section sources**
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)

## Conclusion
Pixel Listen’s backend centralizes provider configuration in a typed settings model and implements a robust fallback chain across local and cloud AI services. By configuring environment variables correctly and leveraging caching, you can achieve reliable, cost-effective AI features. For transcription, Groq Whisper is the only supported path, requiring a valid API key. When local providers are available, they reduce dependency on external quotas and improve responsiveness.

[No sources needed since this section summarizes without analyzing specific files]