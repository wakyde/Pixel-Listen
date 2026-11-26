# Backend Services

<cite>
**Referenced Files in This Document**
- [main.py](file://platform/server/main.py)
- [config.py](file://platform/server/config.py)
- [database.py](file://platform/server/database.py)
- [auth.py](file://platform/server/middleware/auth.py)
- [auth.py](file://platform/server/routers/auth.py)
- [video.py](file://platform/server/routers/video.py)
- [ai.py](file://platform/server/routers/ai.py)
- [favorites.py](file://platform/server/routers/favorites.py)
- [flashcards.py](file://platform/server/routers/flashcards.py)
- [songs.py](file://platform/server/routers/songs.py)
- [sync.py](file://platform/server/routers/sync.py)
- [anki_import.py](file://platform/server/routers/anki_import.py)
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
This document provides comprehensive API documentation for Pixel Listen’s FastAPI backend services. It covers authentication, video processing, AI-powered learning features, favorites management, flashcard operations, song search and streaming, synchronization, and Anki import capabilities. The guide explains request/response schemas, authentication methods, middleware behavior, database models, file handling, media pipelines, error patterns, and operational considerations such as versioning, rate limiting, and monitoring.

## Project Structure
The backend is a FastAPI application with modular routers, shared configuration, async SQLAlchemy models, and optional external integrations (Ollama, Gemini, DeepSeek, Groq, iTunes, QQ Music, Netease).

```mermaid
graph TB
Client["Client App"] --> API["FastAPI Application<br/>main.py"]
API --> CORS["CORS Middleware"]
API --> AuthRouter["Auth Router<br/>routers/auth.py"]
API --> VideoRouter["Video Router<br/>routers/video.py"]
API --> AIRouter["AI Router<br/>routers/ai.py"]
API --> FavoritesRouter["Favorites Router<br/>routers/favorites.py"]
API --> FlashcardsRouter["Flashcards Router<br/>routers/flashcards.py"]
API --> SongsRouter["Songs Router<br/>routers/songs.py"]
API --> SyncRouter["Sync Router<br/>routers/sync.py"]
API --> AnkiRouter["Anki Import Router<br/>routers/anki_import.py"]
API --> DB["Async Database<br/>database.py"]
API --> Config["Settings<br/>config.py"]
API --> AuthMW["Auth Middleware<br/>middleware/auth.py"]
VideoRouter --> YTDL["yt-dlp Process"]
AIRouter --> Ollama["Ollama"]
AIRouter --> Gemini["Gemini"]
AIRouter --> Deepseek["DeepSeek"]
AIRouter --> Groq["Groq"]
SongsRouter --> iTunes["iTunes API"]
SongsRouter --> QQMusic["QQ Music API"]
SongsRouter --> Netease["Netease API"]
```

**Diagram sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [video.py:17-22](file://platform/server/routers/video.py#L17-L22)
- [ai.py:20-25](file://platform/server/routers/ai.py#L20-L25)
- [songs.py:41-51](file://platform/server/routers/songs.py#L41-L51)

**Section sources**
- [main.py:10-42](file://platform/server/main.py#L10-L42)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-11](file://platform/server/database.py#L10-L11)

## Core Components
- Application bootstrap and lifecycle: initializes the database on startup and registers routers.
- Configuration: environment-driven settings for JWT, database URL, and AI providers.
- Authentication: JWT-based access and refresh tokens; Bearer token validation via middleware.
- Data layer: Async SQLAlchemy models for users, favorites, collocations, flashcards, reviews, cache, typing results, AB history, sync status, video sources, and import logs.
- Routers: Feature modules for auth, video, AI, favorites, flashcards, songs, sync, and Anki imports.

Key responsibilities:
- Security: CORS enabled, Bearer token validation, optional user injection.
- Media pipeline: yt-dlp integration for parsing/downloading videos and subtitles; ffmpeg for audio extraction.
- AI orchestration: fallback chain across multiple LLM providers with caching.
- Learning tools: favorites, flashcards with spaced repetition, dictation analysis, tutoring chat.
- Media discovery: song search and lyrics/audio retrieval from multiple providers.
- Sync: bidirectional sync endpoints for client-server data consistency.

**Section sources**
- [main.py:10-42](file://platform/server/main.py#L10-L42)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:14-176](file://platform/server/database.py#L14-L176)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)

## Architecture Overview
The FastAPI app mounts routers under /api prefixes. Authentication uses HTTPBearer with optional mock support. External processes (yt-dlp, ffmpeg) are invoked asynchronously. AI calls use httpx with timeouts and provider-specific endpoints. Caching occurs both in-memory (video tasks) and persistent (AI cache table and filesystem).

```mermaid
sequenceDiagram
participant Client as "Client"
participant API as "FastAPI"
participant MW as "Auth Middleware"
participant DB as "Database"
participant EXT as "External Providers"
Client->>API : POST /api/auth/login
API->>DB : Validate credentials
DB-->>API : User record
API->>API : Generate JWTs
API-->>Client : {access_token, refresh_token}
Client->>API : GET /api/flashcards/due (Bearer)
API->>MW : Validate token
MW->>DB : Lookup user by sub
DB-->>MW : User exists
MW-->>API : user_id
API->>DB : Query due cards
DB-->>API : Cards
API-->>Client : Due flashcards
```

**Diagram sources**
- [auth.py:78-113](file://platform/server/routers/auth.py#L78-L113)
- [auth.py:148-157](file://platform/server/routers/auth.py#L148-L157)
- [auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [flashcards.py:101-116](file://platform/server/routers/flashcards.py#L101-L116)

## Detailed Component Analysis

### Authentication API
Endpoints:
- POST /api/auth/register
  - Request body: username, email, password
  - Response: access_token, refresh_token, token_type
  - Errors: 409 Conflict if username/email exists
- POST /api/auth/login
  - Request body: email, password
  - Response: access_token, refresh_token, token_type
  - Errors: 401 Unauthorized if invalid credentials
- POST /api/auth/refresh
  - Request body: refresh_token
  - Response: new access_token, refresh_token, token_type
  - Errors: 400 Bad Request if missing token; 401 Unauthorized if invalid/expired
- GET /api/auth/me
  - Requires Bearer token
  - Response: id, username, email, created_at

Authentication flow:
- Password hashing and verification using bcrypt.
- JWT encoding/decoding with configurable secret key and algorithm.
- Access token short-lived; refresh token longer-lived with type claim.
- Optional mock-token support for development.

Security notes:
- Use HTTPS in production.
- Rotate secret_key and adjust expiration policies.
- Enforce strong passwords at client side.

```mermaid
sequenceDiagram
participant Client as "Client"
participant Auth as "Auth Router"
participant DB as "Database"
participant MW as "Auth Middleware"
Client->>Auth : POST /api/auth/register
Auth->>DB : Check uniqueness
DB-->>Auth : None or existing
Auth->>DB : Insert hashed password
Auth-->>Client : Tokens
Client->>Auth : POST /api/auth/login
Auth->>DB : Find user by email
Auth->>Auth : Verify password
Auth-->>Client : Tokens
Client->>MW : Bearer token
MW->>DB : Resolve user by sub
MW-->>Client : user_id
```

**Diagram sources**
- [auth.py:78-113](file://platform/server/routers/auth.py#L78-L113)
- [auth.py:116-145](file://platform/server/routers/auth.py#L116-L145)
- [auth.py:148-157](file://platform/server/routers/auth.py#L148-L157)
- [auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)

**Section sources**
- [auth.py:19-75](file://platform/server/routers/auth.py#L19-L75)
- [auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)
- [auth.py:15-69](file://platform/server/middleware/auth.py#L15-L69)

### Video Processing API
Endpoints:
- POST /api/video/parse
  - Request body: url
  - Response: platform, title, thumbnail_url, duration, has_subtitles
  - Errors: 400 Unsupported URL format; 400 Parse failure
- POST /api/video/download
  - Request body: url
  - Response: task_id, status
  - Behavior: Starts background download via yt-dlp; returns immediately
- GET /api/video/progress/{task_id}
  - Response: task status, progress, file_id, optional errors
  - Errors: 404 Task not found
- GET /api/video/progress/{task_id}/stream
  - SSE stream until done/failed
- GET /api/video/files/{file_id}/subtitle/{index}
  - Response: name, content, extension
  - Errors: 404 Files not found; 404 Subtitle not found
- GET /api/video/files/{file_id}/stream
  - Returns first available video file

Processing logic:
- Platform detection via regex patterns.
- yt-dlp subprocess invocation with timeout and error handling.
- In-memory task registry for progress tracking.
- File serving via FileResponse; subtitle listing by index.

```mermaid
flowchart TD
Start(["POST /api/video/download"]) --> Detect["Detect platform from URL"]
Detect --> Valid{"Valid URL?"}
Valid --> |No| Err400["Return 400"]
Valid --> |Yes| CreateTask["Create task_id + file_id"]
CreateTask --> Background["Start background _do_download"]
Background --> RunYTDL["Run yt-dlp with options"]
RunYTDL --> Success{"Exit code == 0?"}
Success --> |No| Fail["Mark task failed"]
Success --> |Yes| Collect["Collect video/subtitle files"]
Collect --> Done["Mark task done with paths"]
```

**Diagram sources**
- [video.py:67-75](file://platform/server/routers/video.py#L67-L75)
- [video.py:78-101](file://platform/server/routers/video.py#L78-L101)
- [video.py:135-193](file://platform/server/routers/video.py#L135-L193)

**Section sources**
- [video.py:17-22](file://platform/server/routers/video.py#L17-L22)
- [video.py:35-49](file://platform/server/routers/video.py#L35-L49)
- [video.py:51-65](file://platform/server/routers/video.py#L51-L65)
- [video.py:103-132](file://platform/server/routers/video.py#L103-L132)
- [video.py:135-259](file://platform/server/routers/video.py#L135-L259)

### AI Services API
Endpoints:
- POST /api/ai/translate
  - Request: text, source_lang, target_lang
  - Response: translation, cached
- POST /api/ai/detect-collocations
  - Request: text
  - Response: collocations array
- POST /api/ai/generate-cloze
  - Request: collocation, original_sentence
  - Response: cloze_sentence, hint
- POST /api/ai/generate-examples
  - Request: word, meaning, count
  - Response: examples array
- POST /api/ai/lookup-word
  - Request: word
  - Response: detailed word info JSON structure
- GET /api/ai/subtitle-cache
  - Query: media_path
  - Response: cached flag, srt_content
- POST /api/ai/transcribe
  - Request: media_path
  - Response: srt_content, cached
- POST /api/ai/tutor-chat
  - Request: question, context_subtitles, current_subtitle
  - Response: answer, cached
- POST /api/ai/analyze-mistakes
  - Request: mistakes array
  - Response: patterns, suggestions, cached
- POST /api/ai/generate-dictation
  - Request: source_sentences, weak_patterns, count
  - Response: sentences, cached

Provider fallback chain:
- Ollama -> MLX -> Gemini -> DeepSeek -> Groq
- Each provider call wrapped with timeouts and error logging.
- AI responses parsed to strict JSON structures; parse failures return 500.

Caching:
- Database-backed AiCache with TTL.
- Filesystem cache for transcription SRT outputs keyed by media metadata hash.

Error handling:
- 400 for input validation.
- 503 when AI service unavailable.
- 500 for response parse errors.

```mermaid
flowchart TD
Req["AI Endpoint"] --> Validate["Validate input"]
Validate --> CacheCheck["Check DB cache"]
CacheCheck --> Hit{"Cache hit?"}
Hit --> |Yes| ReturnCached["Return cached result"]
Hit --> |No| Fallback["Call AI fallback chain"]
Fallback --> Provider{"Any provider responds?"}
Provider --> |Yes| Parse["Parse JSON response"]
Parse --> WriteCache["Write to DB cache"]
WriteCache --> ReturnResult["Return result"]
Provider --> |No| Error503["Return 503"]
```

**Diagram sources**
- [ai.py:200-226](file://platform/server/routers/ai.py#L200-L226)
- [ai.py:355-376](file://platform/server/routers/ai.py#L355-L376)
- [ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)

**Section sources**
- [ai.py:28-128](file://platform/server/routers/ai.py#L28-L128)
- [ai.py:130-180](file://platform/server/routers/ai.py#L130-L180)
- [ai.py:183-352](file://platform/server/routers/ai.py#L183-L352)
- [ai.py:355-376](file://platform/server/routers/ai.py#L355-L376)
- [ai.py:379-655](file://platform/server/routers/ai.py#L379-L655)
- [ai.py:657-800](file://platform/server/routers/ai.py#L657-L800)

### Favorites Management API
Endpoints:
- GET /api/favorites?type=...&level=...
  - Filters by type and CEFR level
  - Response: list of favorites
- POST /api/favorites
  - Request: type, text, context, cefr_level, media_time, cue_id
  - Response: favorite object
  - Errors: 409 Conflict if duplicate cue_id
- DELETE /api/favorites/{favorite_id}
  - Response: 204 No Content
  - Errors: 404 Not found

Data model:
- Favorite includes user-scoped fields, optional cue linkage, and timestamps.

**Section sources**
- [favorites.py:15-38](file://platform/server/routers/favorites.py#L15-L38)
- [favorites.py:40-91](file://platform/server/routers/favorites.py#L40-L91)
- [favorites.py:94-111](file://platform/server/routers/favorites.py#L94-L111)
- [database.py:33-45](file://platform/server/database.py#L33-L45)

### Flashcards API
Endpoints:
- GET /api/flashcards?sort_by=...&tags=...
  - Sorting by next_review, created_at, or source
  - Tag filtering via contains
- GET /api/flashcards/due
  - Returns cards due now
- GET /api/flashcards/counts
  - Returns due_count and total_count
- POST /api/flashcards
  - Creates flashcard with optional media and tags
- PUT /api/flashcards/{card_id}
  - Partial update supported
- DELETE /api/flashcards/{card_id}
- POST /api/flashcards/{card_id}/review
  - Rating 0-3 updates interval and ease factor
  - Records review timestamp

Spaced repetition logic:
- Rating 0 resets interval and reduces ease factor.
- Rating 1 halves interval and reduces ease factor.
- Rating 2 increases interval based on ease factor.
- Rating 3 increases interval and increases ease factor.
- Next review scheduled at midnight plus computed days.

```mermaid
flowchart TD
Review["POST /{card_id}/review"] --> ValidateRating["Validate rating 0..3"]
ValidateRating --> LoadCard["Load card by id + user"]
LoadCard --> Compute["Compute new interval & ease_factor"]
Compute --> UpdateCard["Update card fields"]
UpdateCard --> RecordReview["Insert FlashcardReview"]
RecordReview --> Commit["Commit transaction"]
Commit --> ReturnReview["Return review record"]
```

**Diagram sources**
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

**Section sources**
- [flashcards.py:15-73](file://platform/server/routers/flashcards.py#L15-L73)
- [flashcards.py:77-136](file://platform/server/routers/flashcards.py#L77-L136)
- [flashcards.py:139-209](file://platform/server/routers/flashcards.py#L139-L209)
- [flashcards.py:211-277](file://platform/server/routers/flashcards.py#L211-L277)
- [database.py:62-94](file://platform/server/database.py#L62-L94)

### Songs API
Endpoints:
- GET /api/songs/search?q=...&limit=...
  - Searches iTunes and QQ Music; deduplicates by normalized key
- GET /api/songs/lyrics?artist=...&title=...
  - Tries lyrics.ovh then Netease; returns txt or lrc
- GET /api/songs/audio?artist=...&title=...
  - Returns direct audio URL from QQ Music or YouTube
- GET /api/songs/stream?artist=...&title=...
  - Streams cached MP3 or proxies Apple preview; supports byte ranges

Providers:
- iTunes search and previews
- QQ Music search and CDN URLs
- Netease lyrics
- YouTube audio via yt-dlp and ffmpeg

Caching:
- Local MP3 cache under media/songs_cache with Accept-Ranges headers.

**Section sources**
- [songs.py:25-47](file://platform/server/routers/songs.py#L25-L47)
- [songs.py:54-92](file://platform/server/routers/songs.py#L54-L92)
- [songs.py:95-141](file://platform/server/routers/songs.py#L95-L141)
- [songs.py:144-498](file://platform/server/routers/songs.py#L144-L498)

### Sync API
Endpoints:
- GET /api/sync/pull?since=...
  - Returns server_generation and lists of favorites, flashcards, reviews, collocations, typing_results, ab_history filtered by user and optionally since timestamp
- POST /api/sync/push
  - Upserts items into mapped tables; increments server_generation; records last_synced_at

Behavior:
- Table mapping to ORM models.
- Dict conversion helper serializes datetime fields.
- Supports incremental sync based on updated_at or created_at.

**Section sources**
- [sync.py:18-57](file://platform/server/routers/sync.py#L18-L57)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)
- [database.py:48-136](file://platform/server/database.py#L48-L136)

### Anki Import API
Endpoints:
- POST /api/flashcards/import/anki
  - Upload .apkg; returns deck_name, total_cards, preview, media_files
  - Errors: 400 unsupported format; 413 too large
- POST /api/flashcards/import/anki/confirm
  - Placeholder endpoint returning basic result
- POST /api/flashcards/import/csv
  - Bulk CSV cards; creates Flashcard rows; logs import
- GET /api/flashcards/import/history
  - Lists recent import logs per user

Notes:
- Uses services.anki_parser for parsing and mapping.
- Logs include imported/skipped counts and errors.

**Section sources**
- [anki_import.py:15-31](file://platform/server/routers/anki_import.py#L15-L31)
- [anki_import.py:32-73](file://platform/server/routers/anki_import.py#L32-L73)
- [anki_import.py:75-130](file://platform/server/routers/anki_import.py#L75-L130)
- [anki_import.py:133-159](file://platform/server/routers/anki_import.py#L133-L159)
- [database.py:154-167](file://platform/server/database.py#L154-L167)

## Dependency Analysis
Routers depend on:
- Shared configuration for secrets and provider URLs.
- Database session dependency for all write/read operations.
- Auth middleware for protected routes.
- External services: httpx clients for AI providers and music APIs; subprocess for yt-dlp and ffmpeg.

Coupling:
- High cohesion within routers; low coupling between feature modules.
- Centralized config and database reduce duplication.

Potential circular dependencies:
- None observed; routers import from database, config, and middleware.

External integration points:
- AI providers: Ollama, Gemini, DeepSeek, Groq, MLX (optional).
- Media providers: iTunes, QQ Music, Netease, YouTube via yt-dlp.

```mermaid
graph LR
Config["config.py"] --> AllRouters["All Routers"]
DB["database.py"] --> AllRouters
AuthMW["middleware/auth.py"] --> ProtectedRouters["Protected Routers"]
AllRouters --> External["External APIs & Processes"]
```

**Diagram sources**
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)

**Section sources**
- [main.py:30-37](file://platform/server/main.py#L30-L37)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)

## Performance Considerations
- Asynchronous I/O: FastAPI and async SQLAlchemy sessions improve concurrency.
- Subprocess timeouts: yt-dlp and ffmpeg commands have explicit timeouts to prevent hangs.
- Caching:
  - In-memory task registry for video downloads.
  - Persistent AI cache with TTL.
  - Filesystem caches for transcription and song streaming.
- Streaming:
  - SSE for progress events.
  - Byte-range streaming for audio/video.
- Rate limiting:
  - Not implemented in the current codebase; consider adding middleware for global and per-endpoint limits.
- Monitoring:
  - Add structured logging, metrics collection (Prometheus), and health checks beyond /api/health.
- Storage:
  - Ensure media directory has sufficient disk space and proper permissions.
  - Consider offloading large media to object storage (S3-compatible) and updating file paths accordingly.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Authentication failures:
  - Ensure Bearer token is present and valid; verify secret_key matches between login and protected endpoints.
  - For development, mock-token can be used to bypass real JWT validation.
- Video parsing/download errors:
  - Install yt-dlp and ensure it is accessible via configured Python interpreter.
  - Check stderr output for platform-specific restrictions or network issues.
- AI service unavailability:
  - Configure required API keys (GROQ_API_KEY, GEMINI_API_KEY, DEEPSEEK_API_KEY) and base URLs.
  - Verify provider endpoints are reachable and quotas are not exceeded.
- Transcription failures:
  - Ensure ffmpeg is installed and accessible.
  - Confirm media_path exists and is readable.
- Song streaming:
  - If local cache fails, fallback to Apple preview may be used; check network connectivity and headers.
- Sync inconsistencies:
  - Verify last_synced_at and server_generation values; re-push after resolving conflicts.

Operational tips:
- Log subprocess stdout/stderr for debugging external tool invocations.
- Monitor disk usage for media and ai_subtitles directories.
- Periodically clean expired AI cache entries and old media files.

**Section sources**
- [video.py:78-101](file://platform/server/routers/video.py#L78-L101)
- [ai.py:183-352](file://platform/server/routers/ai.py#L183-L352)
- [ai.py:615-655](file://platform/server/routers/ai.py#L615-L655)
- [songs.py:95-141](file://platform/server/routers/songs.py#L95-L141)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)

## Conclusion
Pixel Listen’s backend provides a robust set of APIs for authentication, media processing, AI-enhanced learning, favorites and flashcard management, song discovery, synchronization, and Anki imports. The architecture leverages FastAPI’s asynchronous capabilities, modular routers, and flexible configuration. To harden the system, implement rate limiting, comprehensive monitoring, secure storage backends, and stricter input validation. Clients should handle retries, respect rate limits, and manage tokens securely.

[No sources needed since this section summarizes without analyzing specific files]