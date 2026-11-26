# Architecture Overview

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/shared/shared_ui/lib/plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/plugins/english_listening/pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
- [platform/shell/pubspec.yaml](file://platform/shell/pubspec.yaml)
- [platform/shared/shared_db/lib/database.dart](file://platform/shared/shared_db/lib/database.dart)
- [platform/server/main.py](file://platform/server/main.py)
- [platform/server/config.py](file://platform/server/config.py)
- [platform/server/database.py](file://platform/server/database.py)
- [platform/server/routers/ai.py](file://platform/server/routers/ai.py)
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
Pixel Listen is a cross-platform language listening practice application with a modular plugin architecture. The system combines:
- A Flutter/Dart frontend for cross-platform UI and state management using Riverpod.
- A Python/FastAPI backend exposing REST APIs for authentication, media handling, flashcards, favorites, sync, and AI features.
- A shared library layer providing common UI components, authentication utilities, and Drift-based local database models.
- A plugin system that isolates feature domains (English Listening, English Songs, Flashcards) while sharing platform capabilities.

The project emphasizes multi-platform support, reactive state management, service-oriented backend design, and extensibility through plugins.

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)

## Project Structure
The repository follows a layered structure:
- platform/shell: Flutter shell application hosting navigation, theme, and plugin registration.
- platform/shared: Shared Dart packages for UI, authentication, and local database schema.
- platform/plugins: Feature-specific Flutter plugins implementing domain screens and logic.
- platform/server: FastAPI backend with routers, services, configuration, and SQLAlchemy models.

```mermaid
graph TB
subgraph "Flutter Shell"
SHELL_MAIN["shell/main.dart"]
SHELL_APP["shell/app.dart"]
SHELL_REGISTRY["shell/registry.dart"]
end
subgraph "Shared Libraries"
SHARED_UI["shared/shared_ui/plugin.dart"]
SHARED_DB["shared/shared_db/database.dart"]
SHARED_AUTH["shared/shared_auth/*"]
end
subgraph "Plugins"
PL_ENGLISH_LISTENING["plugins/english_listening/plugin.dart"]
PL_ENGLISH_SONGS["plugins/english_songs/plugin.dart"]
PL_FLASHCARDS["plugins/flashcards/plugin.dart"]
end
subgraph "Backend"
SERVER_MAIN["server/main.py"]
SERVER_CONFIG["server/config.py"]
SERVER_DB["server/database.py"]
SERVER_AI["server/routers/ai.py"]
end
SHELL_MAIN --> SHELL_APP
SHELL_APP --> SHELL_REGISTRY
SHELL_REGISTRY --> PL_ENGLISH_LISTENING
SHELL_REGISTRY --> PL_ENGLISH_SONGS
SHELL_REGISTRY --> PL_FLASHCARDS
SHELL_APP --> SHARED_UI
SHELL_APP --> SHARED_DB
SHELL_APP --> SHARED_AUTH
SHELL_APP --> SERVER_MAIN
SERVER_MAIN --> SERVER_CONFIG
SERVER_MAIN --> SERVER_DB
SERVER_MAIN --> SERVER_AI
```

**Diagram sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shared/shared_db/lib/database.dart:163-176](file://platform/shared/shared_db/lib/database.dart#L163-L176)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:14-176](file://platform/server/database.py#L14-L176)
- [platform/server/routers/ai.py:20-25](file://platform/server/routers/ai.py#L20-L25)

**Section sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)

## Core Components
- Shell Application: Initializes auth and DB, sets up Riverpod ProviderScope, and configures GoRouter routes. It hosts shared UI and integrates plugins via a registry.
- Plugin System: Abstract PlatformPlugin defines the contract; concrete plugins register metadata and page builders. The shell registers plugins and maps them to routes.
- Shared Libraries:
  - shared_ui provides the PlatformPlugin interface and reusable UI components.
  - shared_db defines Drift tables and migration strategy for local persistence.
  - shared_auth provides authentication utilities and interceptors.
- Backend Services: FastAPI app with CORS middleware, routers for auth, songs, video, AI, favorites, flashcards, sync, and Anki import. Configuration loaded from environment variables. Database initialized asynchronously with SQLAlchemy models.

Key responsibilities:
- Shell orchestrates UI, routing, and plugin discovery.
- Plugins encapsulate feature logic and UI.
- Shared libraries provide cross-cutting concerns.
- Backend exposes APIs and handles AI integrations.

**Section sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shared/shared_db/lib/database.dart:163-176](file://platform/shared/shared_db/lib/database.dart#L163-L176)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:14-176](file://platform/server/database.py#L14-L176)

## Architecture Overview
The system uses a service-oriented backend and a modular Flutter frontend. Data flows from media import through playback to AI processing:
- Media Import: User imports MP4/MKV/MP3 files via the English Listening plugin.
- Playback: Player screen manages subtitles, AB loop, speed control, and typing mode.
- AI Processing: Backend endpoints handle transcription, translation, collocation detection, cloze generation, examples, word lookup, tutor chat, mistake analysis, and dictation generation. Caching reduces external API calls.

```mermaid
sequenceDiagram
participant User as "User"
participant Shell as "Shell App"
participant Plugin as "English Listening Plugin"
participant LocalDB as "Drift Local DB"
participant Backend as "FastAPI Server"
participant AI as "AI Providers"
User->>Plugin : "Import media file"
Plugin->>LocalDB : "Persist media record"
User->>Plugin : "Open player"
Plugin->>Backend : "Check subtitle cache"
alt Cache hit
Backend-->>Plugin : "Cached SRT content"
else No cache
Plugin->>Backend : "Transcribe audio"
Backend->>AI : "Call Whisper via Groq"
AI-->>Backend : "Segments JSON"
Backend->>Backend : "Parse to SRT and cache"
Backend-->>Plugin : "SRT content"
end
Plugin->>LocalDB : "Store subtitle content"
User->>Plugin : "Use AI features (translate, collocations, examples)"
Plugin->>Backend : "AI endpoint request"
Backend->>AI : "Fallback chain (Ollama/MLX/Gemini/DeepSeek/Groq)"
AI-->>Backend : "Response or error"
Backend-->>Plugin : "Structured response"
Plugin->>LocalDB : "Cache AI results"
```

**Diagram sources**
- [platform/plugins/english_listening/lib/plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)
- [platform/shared/shared_db/lib/database.dart:141-156](file://platform/shared/shared_db/lib/database.dart#L141-L156)
- [platform/server/routers/ai.py:602-645](file://platform/server/routers/ai.py#L602-L645)
- [platform/server/routers/ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)
- [platform/server/routers/ai.py:403-438](file://platform/server/routers/ai.py#L403-L438)
- [platform/server/routers/ai.py:478-519](file://platform/server/routers/ai.py#L478-L519)
- [platform/server/routers/ai.py:522-599](file://platform/server/routers/ai.py#L522-L599)

## Detailed Component Analysis

### Shell Application and Routing
The shell initializes services and configures global routing. It wraps the app in ProviderScope for Riverpod and sets up GoRouter routes for core screens and plugin pages.

```mermaid
flowchart TD
Start(["App Start"]) --> InitAuth["Initialize AuthService"]
InitAuth --> InitDB["Initialize AppDatabase"]
InitDB --> SetDB["Set AppDatabase globally"]
SetDB --> RunApp["Run runApp(ProviderScope(ShellApp))"]
RunApp --> RouterConfig["Configure GoRouter routes"]
RouterConfig --> RegisterPlugins["Register plugin routes"]
RegisterPlugins --> End(["Ready"])
```

**Diagram sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)

**Section sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)

### Plugin Architecture Pattern
The plugin system enforces a consistent contract via PlatformPlugin. Each plugin declares identity, display metadata, route path, and page builder. The shell maintains a registry and dynamically maps routes to plugin pages.

```mermaid
classDiagram
class PlatformPlugin {
+String id
+String name
+String description
+IconData icon
+String routePath
+WidgetBuilder pageBuilder
+int sortOrder
}
class EnglishListeningPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
class SongLearningPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
class FlashcardsPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
PlatformPlugin <|-- EnglishListeningPlugin
PlatformPlugin <|-- SongLearningPlugin
PlatformPlugin <|-- FlashcardsPlugin
```

**Diagram sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)
- [platform/plugins/english_songs/lib/plugin.dart:5-25](file://platform/plugins/english_songs/lib/plugin.dart#L5-L25)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)
- [platform/plugins/english_songs/lib/plugin.dart:5-25](file://platform/plugins/english_songs/lib/plugin.dart#L5-L25)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

### Shared Libraries
- shared_ui: Defines PlatformPlugin interface and reusable UI components.
- shared_db: Defines Drift tables for users, favorites, collocations, flashcards, reviews, sync status, listening history, AI cache, categories, and media records. Includes migration strategy and initialization helper.
- shared_auth: Provides authentication utilities and interceptors used by plugins and shell.

```mermaid
graph LR
SHARED_UI["shared_ui/plugin.dart"] --> SHELL["shell/app.dart"]
SHARED_DB["shared_db/database.dart"] --> SHELL
SHARED_DB --> PLUGINS["plugins/*"]
SHARED_AUTH["shared_auth/*"] --> SHELL
SHARED_AUTH --> PLUGINS
```

**Diagram sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shared/shared_db/lib/database.dart:163-176](file://platform/shared/shared_db/lib/database.dart#L163-L176)

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shared/shared_db/lib/database.dart:163-176](file://platform/shared/shared_db/lib/database.dart#L163-L176)

### Backend Services
FastAPI application lifecycle initializes the database and includes CORS middleware. Routers are registered for various features. Configuration is loaded from environment variables.

```mermaid
graph TB
APP["FastAPI App"] --> LIFESPAN["Lifespan init_db()"]
APP --> CORS["CORS Middleware"]
APP --> ROUTERS["Routers: auth, songs, video, ai, favorites, flashcards, sync, anki_import"]
ROUTERS --> AI_ROUTER["ai.py"]
CONFIG["config.py"] --> APP
DB["database.py"] --> APP
```

**Diagram sources**
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:14-176](file://platform/server/database.py#L14-L176)

**Section sources**
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:14-176](file://platform/server/database.py#L14-L176)

### AI Processing Pipeline
The AI router implements multiple endpoints with caching and fallback chains across providers. Transcription extracts audio, calls Whisper via Groq, parses segments to SRT, and caches results. Other endpoints perform translation, collocation detection, cloze generation, example generation, word lookup, tutor chat, mistake analysis, and dictation generation.

```mermaid
flowchart TD
Req["AI Request"] --> CheckCache["Check DB Cache"]
CheckCache --> |Hit| ReturnCached["Return Cached Response"]
CheckCache --> |Miss| CallProviders["Call AI Providers Fallback Chain"]
CallProviders --> Ollama["Ollama"]
CallProviders --> MLX["MLX"]
CallProviders --> Gemini["Gemini"]
CallProviders --> DeepSeek["DeepSeek"]
CallProviders --> Groq["Groq"]
Ollama --> Result{"Response?"}
MLX --> Result
Gemini --> Result
DeepSeek --> Result
Groq --> Result
Result --> |Yes| WriteCache["Write DB Cache"]
Result --> |No| Error["Return Service Unavailable"]
WriteCache --> ReturnResult["Return Structured Response"]
```

**Diagram sources**
- [platform/server/routers/ai.py:204-226](file://platform/server/routers/ai.py#L204-L226)
- [platform/server/routers/ai.py:228-376](file://platform/server/routers/ai.py#L228-L376)
- [platform/server/routers/ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)
- [platform/server/routers/ai.py:403-438](file://platform/server/routers/ai.py#L403-L438)
- [platform/server/routers/ai.py:478-519](file://platform/server/routers/ai.py#L478-L519)
- [platform/server/routers/ai.py:522-599](file://platform/server/routers/ai.py#L522-L599)

**Section sources**
- [platform/server/routers/ai.py:204-226](file://platform/server/routers/ai.py#L204-L226)
- [platform/server/routers/ai.py:228-376](file://platform/server/routers/ai.py#L228-L376)
- [platform/server/routers/ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)
- [platform/server/routers/ai.py:403-438](file://platform/server/routers/ai.py#L403-L438)
- [platform/server/routers/ai.py:478-519](file://platform/server/routers/ai.py#L478-L519)
- [platform/server/routers/ai.py:522-599](file://platform/server/routers/ai.py#L522-L599)

## Dependency Analysis
The shell depends on shared libraries and plugins. Plugins depend on shared libraries and may call backend APIs. The backend depends on configuration and database modules.

```mermaid
graph TB
SHELL["shell/pubspec.yaml"] --> SHARED_UI["shared/shared_ui"]
SHELL --> SHARED_AUTH["shared/shared_auth"]
SHELL --> SHARED_DB["shared/shared_db"]
SHELL --> PL_ENGLISH_LISTENING["plugins/english_listening"]
SHELL --> PL_ENGLISH_SONGS["plugins/english_songs"]
SHELL --> PL_FLASHCARDS["plugins/flashcards"]
PL_ENGLISH_LISTENING --> SHARED_UI
PL_ENGLISH_LISTENING --> SHARED_AUTH
PL_ENGLISH_LISTENING --> SHARED_DB
SERVER["server/main.py"] --> SERVER_CONFIG["server/config.py"]
SERVER --> SERVER_DB["server/database.py"]
SERVER --> SERVER_AI["server/routers/ai.py"]
```

**Diagram sources**
- [platform/shell/pubspec.yaml:9-27](file://platform/shell/pubspec.yaml#L9-L27)
- [platform/plugins/english_listening/pubspec.yaml:10-25](file://platform/plugins/english_listening/pubspec.yaml#L10-L25)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)

**Section sources**
- [platform/shell/pubspec.yaml:9-27](file://platform/shell/pubspec.yaml#L9-L27)
- [platform/plugins/english_listening/pubspec.yaml:10-25](file://platform/plugins/english_listening/pubspec.yaml#L10-L25)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)

## Performance Considerations
- Local Persistence: Drift ORM provides efficient local storage with migrations and indexes.
- AI Caching: Backend caches AI responses and SRT transcripts to reduce external API calls and improve responsiveness.
- Async I/O: Backend uses async sessions and HTTP clients for non-blocking operations.
- Media Handling: Audio extraction and transcription are isolated to avoid blocking the main thread.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Missing AI Keys: If GROQ_API_KEY is not configured, transcription endpoints return service unavailable errors. Configure environment variables accordingly.
- External Provider Failures: The fallback chain tries multiple providers; if all fail, endpoints return 503 SERVICE_UNAVAILABLE.
- Parse Errors: AI responses must be valid JSON; parse failures result in 500 errors. Validate provider outputs and prompts.
- Database Initialization: Ensure the backend’s lifespan initializes the database before serving requests.

**Section sources**
- [platform/server/routers/ai.py:632-647](file://platform/server/routers/ai.py#L632-L647)
- [platform/server/routers/ai.py:379-400](file://platform/server/routers/ai.py#L379-L400)
- [platform/server/routers/ai.py:403-438](file://platform/server/routers/ai.py#L403-L438)
- [platform/server/routers/ai.py:478-519](file://platform/server/routers/ai.py#L478-L519)
- [platform/server/routers/ai.py:522-599](file://platform/server/routers/ai.py#L522-L599)
- [platform/server/main.py:10-13](file://platform/server/main.py#L10-L13)

## Conclusion
Pixel Listen’s architecture combines a modular Flutter frontend with a service-oriented FastAPI backend. The plugin system enables feature isolation and extensibility, while shared libraries provide cross-cutting concerns. Reactive state management via Riverpod and local persistence via Drift ensure responsive user experiences. The backend’s AI pipeline leverages multiple providers with caching for robustness and performance. Multi-platform support is achieved through Flutter’s cross-platform capabilities, and deployment relies on standard backend infrastructure with environment-driven configuration.

[No sources needed since this section summarizes without analyzing specific files]