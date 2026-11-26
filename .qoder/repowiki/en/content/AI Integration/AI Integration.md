# AI Integration

<cite>
**Referenced Files in This Document**
- [main.py](file://platform/server/main.py)
- [config.py](file://platform/server/config.py)
- [ai.py](file://platform/server/routers/ai.py)
- [database.py](file://platform/server/database.py)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)
- [collocation_detector.dart](file://platform/plugins/english_listening/lib/services/collocation_detector.dart)
- [media_file_cache.dart](file://platform/plugins/english_listening/lib/services/media_file_cache.dart)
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
This document explains Pixel Listen’s AI-powered features, focusing on multi-provider integration, transcription with Whisper, translation and grammar analysis, vocabulary detection, flashcard generation, caching, configuration, error handling, performance optimization, and debugging strategies. The system consists of:
- A FastAPI backend exposing AI endpoints for translation, collocation detection, cloze generation, examples, word lookup, transcription, tutoring, mistake analysis, dictation generation, chunk evaluation, memo template generation, and grammar analysis.
- A Flutter client that calls the backend via an HTTP service layer.
- Local vocabulary detection using a built-in collocations dictionary.
- File-level media caching for subtitles and audio assets.

## Project Structure
The AI capabilities are primarily implemented in the server router and supported by configuration and database models. The Flutter plugin provides a thin HTTP client and local detection utilities.

```mermaid
graph TB
subgraph "Flutter Plugin"
AIService["AIService (HTTP client)"]
Colloc["CollocationDetector (local)"]
MediaCache["MediaFileCache (platform abstraction)"]
end
subgraph "FastAPI Server"
Main["main.py (app + routers)"]
RouterAI["routers/ai.py (AI endpoints)"]
Config["config.py (settings)"]
DB["database.py (models + session)"]
end
subgraph "External Providers"
Groq["Groq API"]
Ollama["Ollama API"]
Gemini["Gemini API"]
DeepSeek["DeepSeek API"]
MLX["MLX API"]
end
AIService --> RouterAI
Colloc --> AIService
MediaCache --> AIService
Main --> RouterAI
RouterAI --> Config
RouterAI --> DB
RouterAI --> Groq
RouterAI --> Ollama
RouterAI --> Gemini
RouterAI --> DeepSeek
RouterAI --> MLX
```

**Diagram sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [ai.py:20-25](file://platform/server/routers/ai.py#L20-L25)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.py:96-105](file://platform/server/database.py#L96-L105)
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [collocation_detector.dart:14-20](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L14-L20)
- [media_file_cache.dart:7-13](file://platform/plugins/english_listening/lib/services/media_file_cache.dart#L7-L13)

**Section sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [ai.py:20-25](file://platform/server/routers/ai.py#L20-L25)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.py:96-105](file://platform/server/database.py#L96-L105)
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [collocation_detector.dart:14-20](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L14-L20)
- [media_file_cache.dart:7-13](file://platform/plugins/english_listening/lib/services/media_file_cache.dart#L7-L13)

## Core Components
- Multi-provider AI fallback chain: Ollama → MLX → Gemini → DeepSeek → Groq. Each provider is called only if configured; failures return None and the next provider is tried.
- Transcription pipeline: Extract audio via ffmpeg, call Groq Whisper, parse verbose JSON to SRT, cache SRT files locally.
- Translation and language services: Translate text, detect collocations, generate cloze exercises, produce example sentences, look up words, analyze mistakes, generate dictation, evaluate subtitle chunks, generate memo templates, and analyze grammar.
- Caching: Database-backed cache for AI responses with expiration; file-based cache for transcribed subtitles; in-memory caches for local collocation detection and media files.
- Configuration: Provider keys and endpoints loaded from environment via pydantic settings.

**Section sources**
- [ai.py:228-376](file://platform/server/routers/ai.py#L228-L376)
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:379-600](file://platform/server/routers/ai.py#L379-L600)
- [ai.py:615-655](file://platform/server/routers/ai.py#L615-L655)
- [ai.py:657-1156](file://platform/server/routers/ai.py#L657-L1156)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.py:96-105](file://platform/server/database.py#L96-L105)

## Architecture Overview
The Flutter app uses AIService to call backend endpoints. The backend validates inputs, checks the database cache, constructs prompts, invokes providers through the fallback chain, parses structured JSON responses, writes results to cache, and returns typed responses.

```mermaid
sequenceDiagram
participant Client as "Flutter AIService"
participant Server as "FastAPI /api/ai/*"
participant Cache as "DB AiCache"
participant Fallback as "_call_ai_fallback"
participant Provider as "Ollama/Gemini/DeepSeek/Groq/MLX"
Client->>Server : POST /translate | /detect-collocations | ...
Server->>Cache : Check cache by task_type + input hash
alt Cache hit
Cache-->>Server : response
Server-->>Client : cached response
else Cache miss
Server->>Fallback : build prompt + system_prompt
Fallback->>Provider : try first available provider
Provider-->>Fallback : JSON/text or error
Fallback-->>Server : parsed result or None
Server->>Cache : write response with expiry
Server-->>Client : fresh response
end
```

**Diagram sources**
- [ai_service.dart:24-44](file://platform/plugins/english_listening/lib/services/ai_service.dart#L24-L44)
- [ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:355-376](file://platform/server/routers/ai.py#L355-L376)
- [ai.py:228-352](file://platform/server/routers/ai.py#L228-L352)

## Detailed Component Analysis

### Multi-Provider AI Integration and Fallback Chain
- Provider functions:
  - Ollama: Uses base URL and model from settings; supports reasoning content fallback.
  - MLX: Optional endpoint with trust_env disabled; logs status and errors.
  - Gemini: Uses generative language API key; reads first candidate text.
  - DeepSeek: Standard chat completions with bearer token.
  - Groq: Chat completions; also used for Whisper transcription separately.
- Fallback order: Ollama → MLX → Gemini → DeepSeek → Groq. If all fail, endpoints return 503 with “AI_SERVICE_UNAVAILABLE”.

```mermaid
flowchart TD
Start(["Call _call_ai_fallback"]) --> Ollama["_call_ollama()"]
Ollama --> |result| ReturnO["Return result"]
Ollama --> |None| MLX["_call_mlx()"]
MLX --> |result| ReturnM["Return result"]
MLX --> |None| Gemini["_call_gemini()"]
Gemini --> |result| ReturnG["Return result"]
Gemini --> |None| DeepSeek["_call_deepseek()"]
DeepSeek --> |result| ReturnD["Return result"]
DeepSeek --> |None| Groq["_call_groq()"]
Groq --> |result| ReturnR["Return result"]
Groq --> |None| Fail["Return None"]
```

**Diagram sources**
- [ai.py:228-352](file://platform/server/routers/ai.py#L228-L352)
- [ai.py:355-376](file://platform/server/routers/ai.py#L355-L376)

**Section sources**
- [ai.py:228-352](file://platform/server/routers/ai.py#L228-L352)
- [ai.py:355-376](file://platform/server/routers/ai.py#L355-L376)

### Transcription Pipeline Using Whisper
- Audio extraction: ffmpeg converts media to mono 16kHz MP3 at low bitrate.
- Groq Whisper: Uploads audio to Groq OpenAI-compatible endpoint with verbose JSON.
- SRT parsing: Converts segments to SRT format; handles single-segment fallback.
- Caching: Writes SRT to ai_subtitles directory keyed by media path hash; serves cached SRT on subsequent requests.
- Concurrency guard: Prevents overlapping transcription runs.

```mermaid
sequenceDiagram
participant Client as "Flutter AIService"
participant Server as "POST /transcribe"
participant FS as "Local FS"
participant FF as "ffmpeg"
participant GroqW as "Groq Whisper"
Client->>Server : {media_path}
Server->>FS : check ai_subtitles/{hash}.srt
alt Cached
FS-->>Server : srt_content
Server-->>Client : {srt_content, cached : true}
else Not cached
Server->>FF : extract audio to temp mp3
Server->>GroqW : upload mp3, get verbose_json
GroqW-->>Server : segments/text
Server->>Server : parse to SRT
Server->>FS : write .srt
Server-->>Client : {srt_content, cached : false}
end
```

**Diagram sources**
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:602-655](file://platform/server/routers/ai.py#L602-L655)

**Section sources**
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:602-655](file://platform/server/routers/ai.py#L602-L655)

### Translation Services
- Endpoint: POST /translate
- Behavior: Validates length, checks cache, builds translator prompt, calls fallback chain, writes cache, returns translation.
- Error handling: 400 for too long input; 503 when no provider responds.

**Section sources**
- [ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)

### Grammar Analysis Capabilities
- Endpoint: POST /analyze-grammar
- Behavior: Parses sentence structure, type, tense, difficulty, and grammar points; returns structured JSON; caches results.
- Prompting: Strongly constrains output to valid JSON with Chinese explanations where required.

**Section sources**
- [ai.py:1067-1156](file://platform/server/routers/ai.py#L1067-L1156)

### Vocabulary Detection Algorithms
- Local algorithm: CollocationDetector loads a bundled collocations dictionary, tokenizes text with positions, scans n-grams from 5 down to 2, matches against dictionary, and caches results in memory with LRU-like eviction.
- AI-assisted detection: Endpoint POST /detect-collocations asks the fallback chain to identify phrasal verbs, idioms, and fixed expressions with indices and meanings; returns JSON array.

```mermaid
flowchart TD
Start(["Input text"]) --> Load["Load collocations.json"]
Load --> Tokenize["Tokenize with positions"]
Tokenize --> ScanNGrams["Scan n-grams (5..2)"]
ScanNGrams --> Match{"Match in dictionary?"}
Match --> |Yes| AddToken["Add CollocationToken<br/>mark indices matched"]
Match --> |No| NextNGram["Next n-gram"]
AddToken --> NextNGram
NextNGram --> Sort["Sort by startIndex"]
Sort --> Cache["In-memory cache (LRU cap)"]
Cache --> End(["Return tokens"])
```

**Diagram sources**
- [collocation_detector.dart:22-46](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L22-L46)
- [collocation_detector.dart:48-70](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L48-L70)
- [collocation_detector.dart:72-99](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L72-L99)
- [collocation_detector.dart:101-112](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L101-L112)

**Section sources**
- [collocation_detector.dart:14-112](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L14-L112)
- [ai.py:403-438](file://platform/server/routers/ai.py#L403-L438)

### AI-Recommended Flashcard Generation
- Memo template generation: POST /generate-memo-template creates cloze exercises targeting useful phrases, collocations, idioms, and patterns; returns hint, key phrases, and usage notes.
- Cloze generation: POST /generate-cloze generates fill-in-the-blank items for a given collocation and sentence.
- Examples: POST /generate-examples produces natural bilingual example sentences for a word.

```mermaid
sequenceDiagram
participant Client as "Flutter UI"
participant Server as "POST /generate-memo-template"
participant Cache as "DB AiCache"
participant Fallback as "_call_ai_fallback"
Client->>Server : {text, highlights}
Server->>Cache : check cache
alt Hit
Cache-->>Server : template JSON
Server-->>Client : template (cached)
else Miss
Server->>Fallback : prompt for flashcard template
Fallback-->>Server : JSON template
Server->>Cache : write template
Server-->>Client : template (fresh)
end
```

**Diagram sources**
- [ai.py:978-1064](file://platform/server/routers/ai.py#L978-L1064)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:355-376](file://platform/server/routers/ai.py#L355-L376)

**Section sources**
- [ai.py:441-475](file://platform/server/routers/ai.py#L441-L475)
- [ai.py:478-519](file://platform/server/routers/ai.py#L478-L519)
- [ai.py:978-1064](file://platform/server/routers/ai.py#L978-L1064)

### Caching Mechanisms
- Database cache: AiCache stores task_type + input_hash -> response with 24-hour expiry. All AI endpoints use _check_cache/_write_cache.
- File cache: Subtitle SRT files stored under ai_subtitles directory keyed by media hash.
- In-memory caches: CollocationDetector caches per-text results; MediaFileCache abstracts platform storage for media bytes and blob URLs.

```mermaid
classDiagram
class AiCache {
+string cache_key
+string task_type
+string input_hash
+string response
+datetime created_at
+datetime expires_at
}
class CollocationDetector {
+Map~String,_CollocationEntry~ dictionary
+Map~String,CollocationToken[]~ cache
+loadDictionary()
+detect(text) CollocationToken[]
}
class MediaFileCache {
+store(path, bytes, name)
+hasBytes(path) bool
+getBlobUrl(path) string?
+loadFromIndexedDB(path) string?
+hasBytesIndexedDB(fileName) bool
+getBlobUrlFromIndexedDB(fileName) string?
}
AiCache <.. CollocationDetector : "conceptual parallel caching"
AiCache <.. MediaFileCache : "complementary persistence"
```

**Diagram sources**
- [database.py:96-105](file://platform/server/database.py#L96-L105)
- [collocation_detector.dart:14-20](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L14-L20)
- [media_file_cache.dart:7-37](file://platform/plugins/english_listening/lib/services/media_file_cache.dart#L7-L37)

**Section sources**
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:602-655](file://platform/server/routers/ai.py#L602-L655)
- [collocation_detector.dart:14-70](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L14-L70)
- [media_file_cache.dart:7-37](file://platform/plugins/english_listening/lib/services/media_file_cache.dart#L7-L37)

### Configuration Options and API Key Management
- Settings include JWT secrets, database URL, Ollama base URL/model, Gemini API key, DeepSeek API key, Groq API key.
- Environment variables are loaded from .env via pydantic settings.
- Missing keys cause specific behaviors:
  - Groq Whisper transcription requires GROQ_API_KEY; otherwise returns 503.
  - Provider-specific functions return None if their key/base_url is missing.

**Section sources**
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [ai.py:632-636](file://platform/server/routers/ai.py#L632-L636)

### Error Handling Patterns
- Input validation: Length limits enforced for translate, collocations, examples, lookup-word, tutor-chat, evaluate-chunk, memo-template, analyze-grammar.
- Provider failures: Each provider function catches exceptions and returns None; fallback chain tries next provider.
- Parsing robustness: Endpoints strip markdown code blocks and optional markers before JSON parsing; invalid JSON yields 500 with “AI_RESPONSE_PARSE_ERROR”.
- Service unavailable: When all providers fail, endpoints return 503 with “AI_SERVICE_UNAVAILABLE”.

**Section sources**
- [ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)
- [ai.py:403-438](file://platform/server/routers/ai.py#L403-L438)
- [ai.py:478-519](file://platform/server/routers/ai.py#L478-L519)
- [ai.py:522-599](file://platform/server/routers/ai.py#L522-L599)
- [ai.py:706-749](file://platform/server/routers/ai.py#L706-L749)
- [ai.py:912-975](file://platform/server/routers/ai.py#L912-L975)
- [ai.py:978-1064](file://platform/server/routers/ai.py#L978-L1064)
- [ai.py:1088-1156](file://platform/server/routers/ai.py#L1088-L1156)

### Performance Optimization Techniques
- Concurrency control: Global flag prevents concurrent transcription runs.
- Efficient audio processing: ffmpeg extracts low-bitrate mono audio to reduce payload size.
- Caching: Database cache avoids repeated AI calls; file cache avoids re-transcribing identical media.
- Local detection: CollocationDetector reduces network calls by matching against a local dictionary.
- Prompt constraints: Strict JSON schemas minimize retries due to malformed responses.

**Section sources**
- [ai.py:22-25](file://platform/server/routers/ai.py#L22-L25)
- [ai.py:143-154](file://platform/server/routers/ai.py#L143-L154)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:602-655](file://platform/server/routers/ai.py#L602-L655)
- [collocation_detector.dart:48-70](file://platform/plugins/english_listening/lib/services/collocation_detector.dart#L48-L70)

### Debugging Approaches
- Logging: Provider functions print status codes and truncated bodies on non-200 responses; general exceptions are logged.
- Health check: GET /api/health returns status ok for basic service liveness.
- Client-side logging: Flutter AIService prints debug logs on failures for each endpoint.

**Section sources**
- [ai.py:244-255](file://platform/server/routers/ai.py#L244-L255)
- [ai.py:329-352](file://platform/server/routers/ai.py#L329-L352)
- [main.py:40-42](file://platform/server/main.py#L40-L42)
- [ai_service.dart:39-43](file://platform/plugins/english_listening/lib/services/ai_service.dart#L39-L43)

## Dependency Analysis
The following diagram shows runtime dependencies between modules and external services.

```mermaid
graph LR
AIService["Flutter AIService"] --> RouterAI["FastAPI /api/ai/*"]
RouterAI --> Config["Settings (.env)"]
RouterAI --> DB["SQLAlchemy AsyncSession"]
RouterAI --> Groq["Groq API"]
RouterAI --> Ollama["Ollama API"]
RouterAI --> Gemini["Gemini API"]
RouterAI --> DeepSeek["DeepSeek API"]
RouterAI --> MLX["MLX API"]
RouterAI --> FS["Local FS (ai_subtitles)"]
```

**Diagram sources**
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [ai.py:16-18](file://platform/server/routers/ai.py#L16-L18)
- [ai.py:228-352](file://platform/server/routers/ai.py#L228-L352)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.py:10-11](file://platform/server/database.py#L10-L11)

**Section sources**
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [ai.py:16-18](file://platform/server/routers/ai.py#L16-L18)
- [ai.py:228-352](file://platform/server/routers/ai.py#L228-L352)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.py:10-11](file://platform/server/database.py#L10-L11)

## Performance Considerations
- Prefer cached responses by reusing identical inputs; avoid redundant transcription by relying on file cache.
- Keep prompts concise and well-structured to reduce token usage and parsing errors.
- Use local collocation detection for frequent operations to minimize network latency.
- Monitor provider timeouts and consider implementing retry/backoff for transient failures.
- Ensure ffmpeg is installed and accessible to avoid transcription failures.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- “AI_SERVICE_UNAVAILABLE” (503): No provider responded. Verify provider keys and connectivity; check provider logs for errors.
- “AI_RESPONSE_PARSE_ERROR” (500): Provider returned malformed JSON. Inspect raw responses printed by provider functions; adjust prompts to enforce strict JSON.
- Transcription fails: Confirm GROQ_API_KEY is set; ensure ffmpeg is installed; verify media_path exists and is readable.
- Slow responses: Check network latency to providers; enable caching; reduce input sizes; prefer local detection where possible.
- Health check: Use GET /api/health to confirm server liveness.

**Section sources**
- [ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)
- [ai.py:403-438](file://platform/server/routers/ai.py#L403-L438)
- [ai.py:632-636](file://platform/server/routers/ai.py#L632-L636)
- [ai.py:244-255](file://platform/server/routers/ai.py#L244-L255)
- [ai.py:329-352](file://platform/server/routers/ai.py#L329-L352)
- [main.py:40-42](file://platform/server/main.py#L40-L42)

## Conclusion
Pixel Listen integrates multiple AI providers through a resilient fallback chain, offering robust transcription, translation, vocabulary detection, flashcard generation, and grammar analysis. Caching at both database and filesystem levels improves performance and reliability. Proper configuration, error handling, and debugging practices ensure stable operation across diverse environments.

[No sources needed since this section summarizes without analyzing specific files]