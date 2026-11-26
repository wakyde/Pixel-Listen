# API Architecture

<cite>
**Referenced Files in This Document**
- [main.py](file://platform/server/main.py)
- [config.py](file://platform/server/config.py)
- [database.py](file://platform/server/database.py)
- [auth middleware](file://platform/server/middleware/auth.py)
- [auth router](file://platform/server/routers/auth.py)
- [songs router](file://platform/server/routers/songs.py)
- [video router](file://platform/server/routers/video.py)
- [ai router](file://platform/server/routers/ai.py)
- [favorites router](file://platform/server/routers/favorites.py)
- [flashcards router](file://platform/server/routers/flashcards.py)
- [sync router](file://platform/server/routers/sync.py)
- [anki_import router](file://platform/server/routers/anki_import.py)
</cite>

## Table of Contents
1. Introduction
2. Project Structure
3. Core Components
4. Architecture Overview
5. Detailed Component Analysis
6. Dependency Analysis
7. Performance Considerations
8. Troubleshooting Guide
9. Conclusion

## Introduction
This document describes the FastAPI backend architecture for Pixel Listen’s server. It covers the application initialization, global configuration, dependency injection, security middleware (JWT and CORS), request/response flow, error handling, logging and monitoring approaches, API versioning strategy, rate limiting considerations, and performance optimizations. It also provides examples of custom middleware creation and integration patterns.

## Project Structure
The server is organized by feature routers under platform/server:
- Application entry point and middleware registration
- Configuration via environment-driven settings
- Database models and async session management
- Security middleware for JWT authentication
- Feature routers for auth, songs, video, AI, favorites, flashcards, sync, and Anki import

```mermaid
graph TB
A["FastAPI App<br/>main.py"] --> B["CORS Middleware<br/>main.py"]
A --> C["Routers<br/>routers/*"]
C --> D["Auth Router<br/>routers/auth.py"]
C --> E["Songs Router<br/>routers/songs.py"]
C --> F["Video Router<br/>routers/video.py"]
C --> G["AI Router<br/>routers/ai.py"]
C --> H["Favorites Router<br/>routers/favorites.py"]
C --> I["Flashcards Router<br/>routers/flashcards.py"]
C --> J["Sync Router<br/>routers/sync.py"]
C --> K["Anki Import Router<br/>routers/anki_import.py"]
A --> L["Config<br/>config.py"]
A --> M["Database Layer<br/>database.py"]
C --> N["Auth Middleware<br/>middleware/auth.py"]
```

**Diagram sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-176](file://platform/server/database.py#L10-L176)
- [auth middleware:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [auth router:14-157](file://platform/server/routers/auth.py#L14-L157)
- [songs router:14-498](file://platform/server/routers/songs.py#L14-L498)
- [video router:18-260](file://platform/server/routers/video.py#L18-L260)
- [ai router:20-800](file://platform/server/routers/ai.py#L20-L800)
- [favorites router:12-111](file://platform/server/routers/favorites.py#L12-L111)
- [flashcards router:12-277](file://platform/server/routers/flashcards.py#L12-L277)
- [sync router:15-146](file://platform/server/routers/sync.py#L15-L146)
- [anki_import router:12-159](file://platform/server/routers/anki_import.py#L12-L159)

**Section sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-176](file://platform/server/database.py#L10-L176)

## Core Components
- Application bootstrap and lifespan: initializes database on startup using an async context manager.
- Global configuration: pydantic-based Settings loaded from .env with defaults for secrets, token lifetimes, database URL, and AI provider endpoints.
- Database layer: SQLAlchemy async engine and session factory; declarative models for users, favorites, collocations, flashcards, reviews, AI cache, typing results, AB history, sync status, video sources, and import logs.
- Security middleware: HTTPBearer-based dependency that validates JWT tokens and optionally supports a mock token for development.
- Routers: feature-specific API groups with Pydantic request/response models and async handlers.

Key responsibilities:
- main.py: app instantiation, lifespan, CORS, router inclusion, health endpoint.
- config.py: centralized settings with env file support.
- database.py: DB connection, models, init_db, get_db dependency.
- middleware/auth.py: get_current_user and get_optional_user dependencies.
- routers/*: domain logic, external integrations, caching, streaming, and background tasks.

**Section sources**
- [main.py:10-42](file://platform/server/main.py#L10-L42)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:10-176](file://platform/server/database.py#L10-L176)
- [auth middleware:12-69](file://platform/server/middleware/auth.py#L12-L69)

## Architecture Overview
High-level request lifecycle:
- Request enters FastAPI
- CORS middleware processes preflight and headers
- Optional auth middleware validates JWT or allows anonymous access
- Router handler executes business logic
- Database dependency provides AsyncSession
- Response returned with Pydantic serialization

```mermaid
sequenceDiagram
participant Client as "Client"
participant App as "FastAPI App"
participant CORS as "CORS Middleware"
participant Auth as "Auth Dependency"
participant Router as "Feature Router"
participant DB as "Async Session"
Client->>App : HTTP Request
App->>CORS : Process headers/preflight
CORS-->>App : Headers allowed
App->>Auth : Validate JWT (optional)
Auth-->>App : user_id or None
App->>Router : Route to handler
Router->>DB : Inject AsyncSession
DB-->>Router : Session
Router-->>App : Response model
App-->>Client : JSON / File / Stream
```

**Diagram sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [auth middleware:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [database.py:174-176](file://platform/server/database.py#L174-L176)

## Detailed Component Analysis

### Application Initialization and Lifespan
- Uses FastAPI lifespan to initialize database tables before serving requests.
- Registers CORS middleware with permissive policy for development.
- Includes all feature routers and exposes a simple health check.

```mermaid
flowchart TD
Start(["Process Start"]) --> Lifespan["Lifespan Hook"]
Lifespan --> InitDB["init_db() creates tables"]
InitDB --> Ready["App Ready"]
Ready --> Health["GET /api/health"]
```

**Diagram sources**
- [main.py:10-20](file://platform/server/main.py#L10-L20)
- [main.py:40-42](file://platform/server/main.py#L40-L42)
- [database.py:169-172](file://platform/server/database.py#L169-L172)

**Section sources**
- [main.py:10-42](file://platform/server/main.py#L10-L42)
- [database.py:169-176](file://platform/server/database.py#L169-L176)

### Global Configuration Management
- Centralized Settings class with env_file support.
- Defaults include secret key, algorithm, token expirations, SQLite URL, and optional AI provider keys/URLs.

Best practices:
- Override values via .env in production.
- Keep secret_key strong and rotate periodically.

**Section sources**
- [config.py:6-23](file://platform/server/config.py#L6-L23)

### Security Middleware and Authentication
- HTTPBearer dependency decodes JWT using HS256 and settings.secret_key.
- Supports a mock-token for local development that auto-creates a mock user.
- Provides both required and optional user extraction dependencies.

```mermaid
flowchart TD
Req["Incoming Request"] --> CheckToken{"Has Authorization?"}
CheckToken --> |No| OptionalUser["get_optional_user -> None"]
CheckToken --> |Yes| Decode["Decode JWT"]
Decode --> Valid{"Valid Token?"}
Valid --> |No| Unauthorized["HTTP 401"]
Valid --> |Yes| Lookup["Lookup User by sub"]
Lookup --> Found{"User Found?"}
Found --> |No| Unauthorized
Found --> |Yes| ReturnUser["Return user_id"]
```

**Diagram sources**
- [auth middleware:15-52](file://platform/server/middleware/auth.py#L15-L52)

**Section sources**
- [auth middleware:12-69](file://platform/server/middleware/auth.py#L12-L69)

### Request Validation and Error Handling
- Pydantic models enforce input schemas across routers.
- HTTPException used consistently for validation failures, not found, conflicts, and service errors.
- External calls wrapped with timeouts and try/except to return safe error responses.

Examples:
- Auth login/register validate email/password and hash passwords securely.
- Songs router validates query parameters and returns 404 when media unavailable.
- Video router validates URLs and returns structured errors for unsupported formats.

**Section sources**
- [auth router:33-55](file://platform/server/routers/auth.py#L33-L55)
- [auth router:78-113](file://platform/server/routers/auth.py#L78-L113)
- [songs router:54-92](file://platform/server/routers/songs.py#L54-L92)
- [video router:104-140](file://platform/server/routers/video.py#L104-L140)

### Dependency Injection Setup
- Database sessions injected via get_db dependency.
- Current user injected via get_current_user or get_optional_user dependencies.
- Routers compose these dependencies to keep handlers focused on business logic.

```mermaid
classDiagram
class FastAPI {
+include_router()
+add_middleware()
}
class AuthMiddleware {
+get_current_user()
+get_optional_user()
}
class DatabaseLayer {
+engine
+async_session
+get_db()
}
class Routers {
+auth
+songs
+video
+ai
+favorites
+flashcards
+sync
+anki_import
}
FastAPI --> AuthMiddleware : "uses"
FastAPI --> Routers : "includes"
Routers --> DatabaseLayer : "Depends(get_db)"
Routers --> AuthMiddleware : "Depends(get_current_user)"
```

**Diagram sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [auth middleware:15-69](file://platform/server/middleware/auth.py#L15-L69)
- [database.py:174-176](file://platform/server/database.py#L174-L176)

**Section sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [auth middleware:15-69](file://platform/server/middleware/auth.py#L15-L69)
- [database.py:174-176](file://platform/server/database.py#L174-L176)

### API Versioning Strategy
- The FastAPI app declares version "1.0.0".
- Routers are grouped by tags and prefixed paths (e.g., /api/auth, /api/songs).
- Recommended approach: maintain backward compatibility and introduce new versions via path prefix (e.g., /v2/) when breaking changes occur.

**Section sources**
- [main.py:16-20](file://platform/server/main.py#L16-L20)

### Rate Limiting Configurations
- No built-in rate limiter is configured in the current codebase.
- Recommendation: integrate a FastAPI-compatible rate limiter (e.g., slowapi) and configure per-route limits based on sensitivity and expected traffic.

[No sources needed since this section provides general guidance]

### Performance Optimization Techniques
- Streaming audio and video responses reduce memory usage.
- Local filesystem caching for song previews and transcriptions.
- Asynchronous HTTP clients with timeouts for external services.
- Background task pattern for long-running downloads with progress polling.
- Database session reuse via async_sessionmaker.

```mermaid
flowchart TD
SReq["Song Stream Request"] --> CacheCheck{"Local Cache Exists?"}
CacheCheck --> |Yes| ServeCache["FileResponse cached MP3"]
CacheCheck --> |No| DownloadYT["Download & Transcode to MP3"]
DownloadYT --> SaveCache["Save to disk"]
SaveCache --> ServeCache
DownloadYT --> Fallback["Fallback to iTunes preview stream"]
Fallback --> StreamResp["StreamingResponse"]
```

**Diagram sources**
- [songs router:95-141](file://platform/server/routers/songs.py#L95-L141)

**Section sources**
- [songs router:95-141](file://platform/server/routers/songs.py#L95-L141)
- [ai router:130-140](file://platform/server/routers/ai.py#L130-L140)
- [ai router:601-644](file://platform/server/routers/ai.py#L601-L644)
- [video router:136-213](file://platform/server/routers/video.py#L136-L213)

### Logging Mechanisms and Monitoring Approaches
- Minimal logging present (print statements in AI providers).
- Recommendations:
  - Configure structured logging (e.g., structlog or Python logging with JSON formatter).
  - Add request ID propagation and correlation IDs.
  - Integrate metrics collection (Prometheus client) for latency, throughput, and error rates.
  - Use health and readiness endpoints beyond /api/health (e.g., DB connectivity checks).

**Section sources**
- [ai router:252-255](file://platform/server/routers/ai.py#L252-L255)
- [ai router:348-351](file://platform/server/routers/ai.py#L348-L351)
- [main.py:40-42](file://platform/server/main.py#L40-L42)

### Custom Middleware Creation and Integration Patterns
- Example: JWT authentication dependency implemented as a reusable dependency function rather than a full ASGI middleware, enabling fine-grained control and easy testing.
- Integration pattern:
  - Define dependency functions in middleware/auth.py.
  - Apply via Depends() in route handlers where authentication is required.
  - For cross-cutting concerns (logging, tracing, rate limiting), implement FastAPI middleware classes and register them in main.py.

```mermaid
sequenceDiagram
participant Handler as "Route Handler"
participant Dep as "Depends(get_current_user)"
participant Sec as "HTTPBearer"
participant DB as "AsyncSession"
Handler->>Dep : Resolve dependency
Dep->>Sec : Extract Authorization header
Sec-->>Dep : Credentials
Dep->>DB : Query user by sub
DB-->>Dep : User record
Dep-->>Handler : user_id
```

**Diagram sources**
- [auth middleware:15-52](file://platform/server/middleware/auth.py#L15-L52)

**Section sources**
- [auth middleware:12-69](file://platform/server/middleware/auth.py#L12-L69)

### Feature Routers Overview

#### Auth Router
- Endpoints: register, login, refresh, me.
- Password hashing uses bcrypt with length truncation to mitigate DoS.
- Tokens: access and refresh JWTs with configurable expiration.

**Section sources**
- [auth router:14-157](file://platform/server/routers/auth.py#L14-L157)

#### Songs Router
- Endpoints: search, lyrics, audio, stream.
- Integrates multiple music providers and caches results locally.
- Streams audio via FileResponse or StreamingResponse.

**Section sources**
- [songs router:14-498](file://platform/server/routers/songs.py#L14-L498)

#### Video Router
- Endpoints: parse, download, progress, stream, subtitle retrieval.
- Uses yt-dlp subprocess for metadata and downloads.
- In-memory task tracking with SSE progress streaming.

**Section sources**
- [video router:18-260](file://platform/server/routers/video.py#L18-L260)

#### AI Router
- Endpoints: translate, detect-collocations, generate-cloze, generate-examples, lookup-word, subtitle-cache, transcribe, tutor-chat, analyze-mistakes.
- Multi-provider fallback chain (Ollama, MLX, Gemini, DeepSeek, Groq).
- Database-backed AI response cache with TTL.

**Section sources**
- [ai router:20-800](file://platform/server/routers/ai.py#L20-L800)

#### Favorites Router
- CRUD operations for user favorites with filtering and conflict detection.

**Section sources**
- [favorites router:12-111](file://platform/server/routers/favorites.py#L12-L111)

#### Flashcards Router
- CRUD operations, due list, counts, spaced repetition review updates.

**Section sources**
- [flashcards router:12-277](file://platform/server/routers/flashcards.py#L12-L277)

#### Sync Router
- Pull/push synchronization between client and server with generation counters.

**Section sources**
- [sync router:15-146](file://platform/server/routers/sync.py#L15-L146)

#### Anki Import Router
- Preview and import from Anki packages and CSV with logging.

**Section sources**
- [anki_import router:12-159](file://platform/server/routers/anki_import.py#L12-L159)

## Dependency Analysis
Component relationships:
- main.py orchestrates CORS and includes routers.
- All routers depend on database.get_db for data access.
- Protected routes depend on middleware.auth.get_current_user.
- AI router depends on config.settings for provider credentials and database for caching.
- Video and songs routers depend on external tools (yt-dlp, ffmpeg) and HTTP clients.

```mermaid
graph LR
Main["main.py"] --> CORS["CORS"]
Main --> Routers["Routers"]
Routers --> AuthMW["middleware/auth.py"]
Routers --> DB["database.py"]
AI["routers/ai.py"] --> CFG["config.py"]
Videos["routers/video.py"] --> Ext["yt-dlp/ffmpeg"]
Songs["routers/songs.py"] --> Ext
```

**Diagram sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [auth middleware:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [database.py:10-176](file://platform/server/database.py#L10-L176)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [ai router:20-800](file://platform/server/routers/ai.py#L20-L800)
- [video router:18-260](file://platform/server/routers/video.py#L18-L260)
- [songs router:14-498](file://platform/server/routers/songs.py#L14-L498)

**Section sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [database.py:10-176](file://platform/server/database.py#L10-L176)
- [config.py:6-23](file://platform/server/config.py#L6-L23)

## Performance Considerations
- Prefer streaming over buffering for large files.
- Cache expensive computations and external API responses.
- Use asynchronous I/O for network and database operations.
- Tune timeouts for external services to prevent resource exhaustion.
- Consider adding connection pooling and query optimization at the database layer.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Invalid or missing JWT: ensure Authorization header contains a valid bearer token; verify secret_key matches between issuer and validator.
- Mock token behavior: using 'mock-token' will create/use a mock user for development.
- External tool availability: yt-dlp and ffmpeg must be installed and accessible; otherwise, video/audio features will fail.
- AI provider configuration: missing API keys result in service unavailable responses; set appropriate keys in .env.
- Database connectivity: verify database_url and ensure the database file exists and is writable.

**Section sources**
- [auth middleware:21-52](file://platform/server/middleware/auth.py#L21-L52)
- [video router:79-101](file://platform/server/routers/video.py#L79-L101)
- [ai router:183-197](file://platform/server/routers/ai.py#L183-L197)
- [config.py:6-23](file://platform/server/config.py#L6-L23)

## Conclusion
Pixel Listen’s FastAPI backend follows a clear separation of concerns with modular routers, centralized configuration, and robust dependency injection. Security is enforced via JWT middleware, while CORS is configured for development flexibility. Performance is addressed through streaming, caching, and asynchronous I/O. To further harden the system, consider adding structured logging, metrics, rate limiting, and stricter CORS policies for production environments.