# AI Services API

<cite>
**Referenced Files in This Document**
- [ai.py](file://platform/server/routers/ai.py)
- [config.py](file://platform/server/config.py)
- [database.py](file://platform/server/database.py)
</cite>

## Update Summary
**Changes Made**
- Updated provider configuration section to reflect optional settings with graceful fallback handling
- Enhanced troubleshooting guide with new error scenarios for missing configurations
- Added detailed explanation of provider selection logic with optional configuration support
- Updated architecture diagrams to show graceful degradation when providers are unavailable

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
10. [Appendices](#appendices)

## Introduction
This document provides comprehensive API documentation for the AI-powered language learning features exposed by the server. It covers grammar analysis, vocabulary detection, sentence translation, and related learning utilities such as cloze generation, example generation, word lookup, mistake analysis, dictation generation, chunk evaluation, memo template generation, and audio transcription.

The API integrates multiple AI providers through a unified fallback mechanism that supports **optional provider configuration with graceful handling of missing configurations**: Ollama, MLX, Gemini, DeepSeek, and Groq. The system automatically detects available providers and gracefully degrades when configurations are missing, ensuring service continuity even when some providers are unavailable.

## Project Structure
The AI services are implemented as FastAPI endpoints under the `/api/ai` router. Configuration is centralized in a settings module with **optional provider credentials**, and persistent caching is backed by an asynchronous SQLAlchemy database model.

```mermaid
graph TB
Client["Client"] --> Router["FastAPI Router<br/>/api/ai/*"]
Router --> CacheDB["AI Cache DB<br/>AiCache table"]
Router --> ProviderSelector["Provider Selector<br/>Optional Config Detection"]
ProviderSelector --> Ollama["Ollama<br/>Optional"]
ProviderSelector --> MLX["MLX<br/>Optional"]
ProviderSelector --> Gemini["Gemini<br/>Optional"]
ProviderSelector --> DeepSeek["DeepSeek<br/>Optional"]
ProviderSelector --> Groq["Groq<br/>Optional"]
Router --> Whisper["Groq Whisper<br/>Audio Transcription"]
```

**Diagram sources**
- [ai.py:20-20](file://platform/server/routers/ai.py#L20-L20)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)
- [database.py:96-105](file://platform/server/database.py#L96-L105)

**Section sources**
- [ai.py:1-26](file://platform/server/routers/ai.py#L1-L26)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:96-105](file://platform/server/database.py#L96-L105)

## Core Components
- API Router: Defines all AI-related endpoints under `/api/ai`.
- Request/Response Models: Pydantic models define inputs and outputs for each endpoint.
- **Optional Provider Abstraction**: Functions check configuration availability before attempting calls; missing configs return None for graceful fallback.
- **Graceful Fallback Orchestrator**: Tries multiple providers in order, automatically skipping unavailable ones.
- Caching Layer: Database-backed cache with TTL to reduce repeated AI calls.
- Audio Pipeline: Media extraction, Groq Whisper transcription, and SRT serialization.

Key responsibilities:
- Input validation and length limits.
- Prompt construction with system prompts tailored to each task.
- Robust JSON parsing from provider responses.
- **Optional configuration detection and graceful degradation**.
- Consistent error responses for unavailable or malformed results.

**Section sources**
- [ai.py:28-128](file://platform/server/routers/ai.py#L28-L128)
- [ai.py:200-226](file://platform/server/routers/ai.py#L200-L226)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)

## Architecture Overview
The AI request flow follows a consistent pattern with **graceful provider selection**:
1. Validate input.
2. Check cache.
3. Build system prompt and user prompt.
4. Call provider fallback chain with **automatic skip of unconfigured providers**.
5. Parse and validate JSON response.
6. Write to cache (if successful).
7. Return structured response.

```mermaid
sequenceDiagram
participant Client as "Client"
participant Router as "AI Router"
participant Cache as "AI Cache DB"
participant Fallback as "_call_ai_fallback"
participant Provider as "Provider(s)"
Client->>Router : POST /api/ai/{endpoint}
Router->>Router : Validate input
Router->>Cache : _check_cache(task_type, text)
alt Cache hit
Cache-->>Router : cached result
Router-->>Client : cached response
else Cache miss
Router->>Fallback : build prompts + call fallback
Note over Fallback : Check config availability
Fallback->>Provider : try Ollama (skip if not configured)
Provider-->>Fallback : None if not configured
Fallback->>Provider : try MLX (skip if not configured)
Provider-->>Fallback : None if not configured
Fallback->>Provider : try Gemini (skip if not configured)
Provider-->>Fallback : None if not configured
Fallback->>Provider : try DeepSeek (skip if not configured)
Provider-->>Fallback : None if not configured
Fallback->>Provider : try Groq (skip if not configured)
Provider-->>Fallback : None if not configured
alt Success
Fallback-->>Router : parsed content
Router->>Cache : _write_cache(task_type, text, response)
Router-->>Client : fresh response
else Failure
Router-->>Client : 503 AI_SERVICE_UNAVAILABLE
end
end
```

**Diagram sources**
- [ai.py:200-226](file://platform/server/routers/ai.py#L200-L226)
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)

## Detailed Component Analysis

### Translation Endpoint
- Path: `POST /api/ai/translate`
- Purpose: Translate English text to Chinese using AI.
- Input:
  - `text`: string (max 5000 characters)
  - `source_lang`: string (default "en")
  - `target_lang`: string (default "zh")
- Output:
  - `translation`: string
  - `cached`: boolean
- Behavior:
  - Validates input length.
  - Checks cache by task type and text.
  - Builds a translator system prompt and user prompt.
  - Calls provider fallback chain with **automatic skip of unconfigured providers**.
  - Writes result to cache on success.
  - Returns 503 if no provider responds.

**Section sources**
- [ai.py:28-37](file://platform/server/routers/ai.py#L28-L37)
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)

### Collocation Detection Endpoint
- Path: `POST /api/ai/detect-collocations`
- Purpose: Identify collocations, phrasal verbs, idioms, and fixed expressions in text.
- Input:
  - `text`: string (max 5000 characters)
- Output:
  - `collocations`: array of items with fields like `text`, `type`, `meaning`, `start_index`, `end_index`
- Behavior:
  - Validates input length.
  - Checks cache by task type and text.
  - Constructs a teacher-style system prompt requesting JSON output.
  - Parses provider response into JSON array.
  - Writes parsed data to cache.
  - Returns 500 if JSON parsing fails.

**Section sources**
- [ai.py:39-53](file://platform/server/routers/ai.py#L39-L53)
- [ai.py:402-438](file://platform/server/routers/ai.py#L402-L438)

### Cloze Generation Endpoint
- Path: `POST /api/ai/generate-cloze`
- Purpose: Create fill-in-the-blank exercises for a given collocation within a sentence.
- Input:
  - `collocation`: string
  - `original_sentence`: string
- Output:
  - `cloze_sentence`: string
  - `hint`: string (optional)
- Behavior:
  - Uses combined cache key of collocation and original sentence.
  - Builds a teacher-style prompt to generate JSON with cloze and hint.
  - Parses and caches result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:55-63](file://platform/server/routers/ai.py#L55-L63)
- [ai.py:440-474](file://platform/server/routers/ai.py#L440-L474)

### Example Sentence Generation Endpoint
- Path: `POST /api/ai/generate-examples`
- Purpose: Generate natural example sentences for a word, optionally guided by meaning.
- Input:
  - `word`: string (trimmed, max 100 characters)
  - `meaning`: string (optional)
  - `count`: integer (default 3)
- Output:
  - `examples`: array of objects with `sentence_en` and `sentence_zh`
  - `cached`: boolean
- Behavior:
  - Validates word presence and length.
  - Uses composite cache key including word, meaning, and count.
  - Builds a teacher-style prompt requesting JSON examples.
  - Parses and caches result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:65-78](file://platform/server/routers/ai.py#L65-L78)
- [ai.py:477-518](file://platform/server/routers/ai.py#L477-L518)

### Word Lookup Endpoint
- Path: `POST /api/ai/lookup-word`
- Purpose: Provide detailed lexical information for a word, including definitions, examples, collocations, and confusable words.
- Input:
  - `word`: string (trimmed, max 100 characters)
- Output:
  - `word`: string
  - `phonetic_us`: string
  - `senses`: array of objects with `definition_en` and `definition_zh`
  - `examples`: array of objects with `sentence_en` and `sentence_zh`
  - `collocations`: array of objects with `phrase` and `meaning`
  - `confusable_words`: array of objects with `word`, `meaning`, and `difference`
  - `cached`: boolean
- Behavior:
  - Validates word presence and length.
  - Uses strict system prompt enforcing JSON-only output.
  - Parses JSON robustly, trimming markdown blocks and tags.
  - Caches and returns structured result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:81-114](file://platform/server/routers/ai.py#L81-L114)
- [ai.py:521-598](file://platform/server/routers/ai.py#L521-L598)

### Audio Transcription Endpoint
- Path: `POST /api/ai/transcribe`
- Purpose: Transcribe media files to subtitles using Groq Whisper.
- Input:
  - `media_path`: string (path to local media file)
- Output:
  - `srt_content`: string
  - `cached`: boolean
- Behavior:
  - Validates file existence.
  - Computes file-based cache key using size and modification time.
  - If cached SRT exists, returns it immediately.
  - Requires Groq API key; otherwise returns 503.
  - Extracts audio via ffmpeg, calls Groq Whisper, parses verbose JSON to SRT.
  - Writes SRT to disk cache.
  - Cleans up temporary audio file.

**Section sources**
- [ai.py:116-128](file://platform/server/routers/ai.py#L116-L128)
- [ai.py:130-180](file://platform/server/routers/ai.py#L130-L180)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [ai.py:601-654](file://platform/server/routers/ai.py#L601-L654)

### Tutor Chat Endpoint
- Path: `POST /api/ai/tutor-chat`
- Purpose: Answer student questions about subtitles with contextual support.
- Input:
  - `question`: string (max 2000 characters)
  - `context_subtitles`: array of strings
  - `current_subtitle`: string
- Output:
  - `answer`: string
  - `cached`: boolean
- Behavior:
  - Validates question length.
  - Uses composite cache key based on question and current subtitle.
  - Builds a friendly tutor system prompt instructing concise, encouraging answers in Chinese with English examples.
  - Calls provider fallback chain with **automatic skip of unconfigured providers**.
  - Caches and returns answer.

**Section sources**
- [ai.py:656-665](file://platform/server/routers/ai.py#L656-L665)
- [ai.py:705-748](file://platform/server/routers/ai.py#L705-L748)

### Mistake Analysis Endpoint
- Path: `POST /api/ai/analyze-mistakes`
- Purpose: Analyze dictation mistakes to identify patterns and provide suggestions.
- Input:
  - `mistakes`: array of objects with `expected`, `typed`, `accuracy`
- Output:
  - `patterns`: array of objects with `type`, `description`, `examples`
  - `suggestions`: array of strings
  - `cached`: boolean
- Behavior:
  - Validates non-empty input.
  - Serializes mistakes to JSON for caching.
  - Builds a teacher-style system prompt enumerating common error types.
  - Parses JSON response and caches result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:667-686](file://platform/server/routers/ai.py#L667-L686)
- [ai.py:751-809](file://platform/server/routers/ai.py#L751-L809)

### Dictation Generation Endpoint
- Path: `POST /api/ai/generate-dictation`
- Purpose: Generate personalized dictation sentences targeting weak patterns.
- Input:
  - `source_sentences`: array of strings
  - `weak_patterns`: array of strings
  - `count`: integer (1-20)
- Output:
  - `sentences`: array of objects with `text` and `focus_pattern`
  - `cached`: boolean
- Behavior:
  - Validates count range.
  - Uses partial source sentences and patterns for cache key.
  - Builds a teacher-style prompt to generate JSON sentences.
  - Parses and caches result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:689-703](file://platform/server/routers/ai.py#L689-L703)
- [ai.py:812-868](file://platform/server/routers/ai.py#L812-L868)

### Chunk Evaluation Endpoint
- Path: `POST /api/ai/evaluate-chunk`
- Purpose: Evaluate subtitle lines for memorization value and highlight useful phrases.
- Input:
  - `lines`: array of objects with `index` and `text` (max 30 lines)
- Output:
  - `results`: array of objects with `index`, `score`, `reason`, `highlights`, `scenario`
  - `cached`: boolean
- Behavior:
  - Validates non-empty input and line count.
  - Serializes lines for cache key.
  - Builds a teacher-style prompt scoring lines 1-10 with explanations and highlights.
  - Parses JSON array and caches result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:871-890](file://platform/server/routers/ai.py#L871-L890)
- [ai.py:911-974](file://platform/server/routers/ai.py#L911-L974)

### Memo Template Generation Endpoint
- Path: `POST /api/ai/generate-memo-template`
- Purpose: Create flashcard templates focusing on key phrases and collocations.
- Input:
  - `text`: string (max 500 characters)
  - `highlights`: array of strings
- Output:
  - `cloze_text`: string
  - `hint`: string
  - `key_phrases`: array of objects with `phrase` and `meaning`
  - `usage_note`: string
  - `cached`: boolean
- Behavior:
  - Validates text presence and length.
  - Uses text and highlights for cache key.
  - Builds a detailed teacher-style prompt emphasizing phrase-level learning.
  - Parses JSON and caches result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:893-909](file://platform/server/routers/ai.py#L893-L909)
- [ai.py:977-1063](file://platform/server/routers/ai.py#L977-L1063)

### Grammar Analysis Endpoint
- Path: `POST /api/ai/analyze-grammar`
- Purpose: Analyze sentence grammar, structure, tense, difficulty, and learning notes.
- Input:
  - `text`: string (max 500 characters)
- Output:
  - `grammar_points`: array of objects with `name`, `explanation`, `example`, `related_text`
  - `sentence_structure`: string
  - `sentence_type`: string
  - `tense`: string
  - `difficulty`: string
  - `notes`: string
  - `cached`: boolean
- Behavior:
  - Validates text presence and length.
  - Uses exact text as cache key.
  - Builds a teacher-style prompt requesting JSON grammar analysis.
  - Parses JSON and caches result.
  - Returns 500 on parse failure.

**Section sources**
- [ai.py:1066-1085](file://platform/server/routers/ai.py#L1066-L1085)
- [ai.py:1087-1155](file://platform/server/routers/ai.py#L1087-L1155)

## Dependency Analysis
The AI router depends on:
- **Settings configuration with optional provider credentials** for provider connectivity.
- Database session for caching.
- HTTP client for provider calls.
- Optional external tools (ffmpeg) for audio processing.

```mermaid
graph LR
Router["AI Router"] --> Config["Settings<br/>config.py<br/>(Optional Provider Config)"]
Router --> DB["AsyncSession<br/>database.py"]
Router --> HTTP["httpx.AsyncClient"]
Router --> FFmpeg["ffmpeg (external)"]
Router --> Providers["Ollama / MLX / Gemini / DeepSeek / Groq<br/>(All Optional)"]
```

**Diagram sources**
- [ai.py:10-18](file://platform/server/routers/ai.py#L10-L18)
- [ai.py:143-154](file://platform/server/routers/ai.py#L143-L154)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-11](file://platform/server/database.py#L10-L11)

**Section sources**
- [ai.py:10-18](file://platform/server/routers/ai.py#L10-L18)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-11](file://platform/server/database.py#L10-L11)

## Performance Considerations
- Response Caching: All AI endpoints use a database-backed cache with a 24-hour TTL to avoid redundant calls. Cache keys vary per task type and input normalization.
- Input Limits: Endpoints enforce maximum lengths to control token usage and cost.
- **Provider Timeouts with Graceful Degradation**: Provider calls use timeouts (e.g., 60 seconds for LLMs, 300 seconds for Whisper) to prevent hanging requests. Unconfigured providers are skipped instantly without timeout delays.
- File-Based Subtitle Cache: Transcription results are persisted to disk to avoid reprocessing identical media files.
- Concurrency Guard: A global flag prevents overlapping transcription jobs.

Optimization recommendations:
- Configure only the providers you need to reduce configuration overhead.
- Prefer smaller models where quality permits (e.g., local Ollama models).
- Batch similar requests at the client layer to reduce network overhead.
- Tune cache TTL per feature based on volatility of results.
- Monitor provider latency and adjust timeouts accordingly.
- **Use minimal provider configuration to improve startup performance**.

## Troubleshooting Guide
Common issues and resolutions:
- **Missing Provider Configuration**:
  - Symptom: Service works but uses fewer providers than expected.
  - Cause: Some provider credentials are not configured in environment variables.
  - Resolution: Set required environment variables in `.env` (see Configuration). The system will automatically skip unconfigured providers.
- AI Service Unavailable:
  - Symptom: 503 status with detail `AI_SERVICE_UNAVAILABLE`.
  - Cause: All configured providers failed to respond or returned empty content.
  - Resolution: Verify provider credentials and connectivity; ensure at least one provider is properly configured.
- AI Response Parse Error:
  - Symptom: 500 status with detail `AI_RESPONSE_PARSE_ERROR`.
  - Cause: Provider did not return valid JSON matching expected schema.
  - Resolution: Inspect provider logs; refine system prompts to enforce stricter JSON output.
- Missing Provider Credentials:
  - Symptom: 503 status indicating missing API keys (e.g., Groq).
  - Resolution: Set required environment variables in `.env` (see Configuration).
- Audio Extraction Failure:
  - Symptom: 503 status with ffmpeg error details.
  - Resolution: Ensure ffmpeg is installed and accessible; verify media path validity.

Error handling patterns:
- **Provider functions check configuration availability first and return None if not configured**, allowing seamless fallback to next provider.
- Endpoints raise HTTPException with descriptive details for invalid inputs and parse errors.
- Cache writes occur only after successful provider responses.

**Section sources**
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)
- [ai.py:402-438](file://platform/server/routers/ai.py#L402-L438)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)

## Conclusion
The AI Services API offers a robust, multi-provider framework for language learning tasks with **graceful handling of optional provider configurations**. It standardizes prompt engineering, response parsing, and caching while providing resilient fallback logic across providers. The design emphasizes predictable behavior, clear error signaling, efficient reuse of AI results, and **service continuity even when some providers are unavailable**.

## Appendices

### Provider Selection Logic with Optional Configuration
The fallback chain attempts providers in this order, **automatically skipping any provider without proper configuration**:
1. Ollama (skipped if `ollama_base_url` not set)
2. MLX (skipped if `mlx_base_url` or `mlx_model` not set)
3. Gemini (skipped if `gemini_api_key` not set)
4. DeepSeek (skipped if `deepseek_api_key` not set)
5. Groq (skipped if `groq_api_key` not set)

Each provider function checks configuration availability first and returns None on missing configuration, enabling seamless fallback without errors.

```mermaid
flowchart TD
Start(["Start"]) --> CheckOllama["Check Ollama Config"]
CheckOllama --> OllamaConfig{"Configured?"}
OllamaConfig --> |No| MLXCheck["Check MLX Config"]
OllamaConfig --> |Yes| OllamaCall["Call Ollama"]
OllamaCall --> OllamaOK{"Response?"}
OllamaOK --> |Yes| ReturnOllama["Return Ollama result"]
OllamaOK --> |No| MLXCheck
MLXCheck --> MLXConfig{"Configured?"}
MLXConfig --> |No| GeminiCheck["Check Gemini Config"]
MLXConfig --> |Yes| MLXCall["Call MLX"]
MLXCall --> MLXOK{"Response?"}
MLXOK --> |Yes| ReturnMLX["Return MLX result"]
MLXOK --> |No| GeminiCheck
GeminiCheck --> GeminiConfig{"Configured?"}
GeminiConfig --> |No| DeepSeekCheck["Check DeepSeek Config"]
GeminiConfig --> |Yes| GeminiCall["Call Gemini"]
GeminiCall --> GeminiOK{"Response?"}
GeminiOK --> |Yes| ReturnGemini["Return Gemini result"]
GeminiOK --> |No| DeepSeekCheck
DeepSeekCheck --> DeepSeekConfig{"Configured?"}
DeepSeekConfig --> |No| GroqCheck["Check Groq Config"]
DeepSeekConfig --> |Yes| DeepSeekCall["Call DeepSeek"]
DeepSeekCall --> DeepSeekOK{"Response?"}
DeepSeekOK --> |Yes| ReturnDeepSeek["Return DeepSeek result"]
DeepSeekOK --> |No| GroqCheck
GroqCheck --> GroqConfig{"Configured?"}
GroqConfig --> |No| Fail["Return None"]
GroqConfig --> |Yes| GroqCall["Call Groq"]
GroqCall --> GroqOK{"Response?"}
GroqOK --> |Yes| ReturnGroq["Return Groq result"]
GroqOK --> |No| Fail
```

**Diagram sources**
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)

### Configuration Options with Optional Settings
Provider and runtime settings are loaded from environment variables via a Pydantic settings class. **Most provider settings are optional** to support graceful degradation.

- `ollama_base_url`: Base URL for local Ollama instance (required for Ollama)
- `ollama_model`: Model name used by Ollama (required for Ollama)
- `gemini_api_key`: API key for Google Gemini (optional)
- `deepseek_api_key`: API key for DeepSeek (optional)
- `groq_api_key`: API key for Groq (also used for Whisper transcription) (optional)
- `mlx_base_url`: Base URL for MLX-compatible server (optional)
- `mlx_model`: Model name used by MLX server (optional)

**Section sources**
- [config.py:6-23](file://platform/server/config.py#L6-L23)

### Data Models Diagram
```mermaid
erDiagram
AI_CACHE {
string cache_key PK
string task_type
string input_hash
text response
datetime created_at
datetime expires_at
}
```

**Diagram sources**
- [database.py:96-105](file://platform/server/database.py#L96-L105)

### API Endpoints Summary
- `POST /api/ai/translate`
- `POST /api/ai/detect-collocations`
- `POST /api/ai/generate-cloze`
- `POST /api/ai/generate-examples`
- `POST /api/ai/lookup-word`
- `GET /api/ai/subtitle-cache`
- `POST /api/ai/transcribe`
- `POST /api/ai/tutor-chat`
- `POST /api/ai/analyze-mistakes`
- `POST /api/ai/generate-dictation`
- `POST /api/ai/evaluate-chunk`
- `POST /api/ai/generate-memo-template`
- `POST /api/ai/analyze-grammar`

**Section sources**
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)
- [ai.py:402-438](file://platform/server/routers/ai.py#L402-L438)
- [ai.py:440-474](file://platform/server/routers/ai.py#L440-L474)
- [ai.py:477-518](file://platform/server/routers/ai.py#L477-L518)
- [ai.py:521-598](file://platform/server/routers/ai.py#L521-L598)
- [ai.py:601-654](file://platform/server/routers/ai.py#L601-L654)
- [ai.py:705-748](file://platform/server/routers/ai.py#L705-L748)
- [ai.py:751-809](file://platform/server/routers/ai.py#L751-L809)
- [ai.py:812-868](file://platform/server/routers/ai.py#L812-L868)
- [ai.py:911-974](file://platform/server/routers/ai.py#L911-L974)
- [ai.py:977-1063](file://platform/server/routers/ai.py#L977-L1063)
- [ai.py:1087-1155](file://platform/server/routers/ai.py#L1087-L1155)