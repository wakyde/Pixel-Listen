# System Architecture

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [platform/shell/pubspec.yaml](file://platform/shell/pubspec.yaml)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/plugins/english_listening/pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_listening/lib/screens/import_screen.dart](file://platform/plugins/english_listening/lib/screens/import_screen.dart)
- [platform/plugins/english_listening/lib/services/media_player_adapter.dart](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart)
- [platform/shared/shared_db/lib/database.dart](file://platform/shared/shared_db/lib/database.dart)
- [platform/shared/shared_auth/lib/auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [platform/server/main.py](file://platform/server/main.py)
- [platform/server/config.py](file://platform/server/config.py)
- [platform/server/routers/auth.py](file://platform/server/routers/auth.py)
- [platform/server/routers/ai.py](file://platform/server/routers/ai.py)
- [platform/server/routers/songs.py](file://platform/server/routers/songs.py)
- [platform/server/database.py](file://platform/server/database.py)
- [platform/shell/windows/runner/main.cpp](file://platform/shell/windows/runner/main.cpp)
- [platform/shell/windows/runner/flutter_window.cpp](file://platform/shell/windows/runner/flutter_window.cpp)
</cite>

## Update Summary
**Changes Made**
- Added Windows platform adaptation section with native runner implementation details
- Updated media player abstraction layer documentation with MediaController adapter
- Enhanced configuration management section with centralized Settings class
- Updated architecture diagrams to reflect new infrastructure components
- Added media player abstraction layer as a core architectural component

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
Pixel Listen is a cross-platform language listening practice application with a plugin architecture. The system combines:
- A Flutter shell that hosts multiple learning plugins (English Listening, Flashcards, English Songs).
- Shared Dart libraries for authentication, UI theming, and local SQLite persistence via Drift.
- A Python FastAPI backend providing REST APIs for authentication, media handling, AI processing, and song discovery.
- External AI services (Whisper transcription via Groq, translation and analysis via Ollama, Gemini, DeepSeek, MLX, and Groq chat models).

The app supports media import, subtitle management, playback controls, favorites, typing practice, shadowing, Anki export, and AI-powered features such as transcription, translation, collocation detection, example generation, word lookup, dictation analysis, and tutoring chat.

**Updated** Added Windows platform support with native runner implementation and enhanced media player abstraction layer for cross-platform compatibility.

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)

## Project Structure
At a high level, the repository is organized into:
- platform/shell: Flutter shell application hosting plugins and shared dependencies.
- platform/plugins: Feature plugins (english_listening, flashcards, english_songs).
- platform/shared: Shared Dart packages (shared_ui, shared_auth, shared_db).
- platform/server: Python FastAPI backend with routers, middleware, database models, and configuration.

```mermaid
graph TB
subgraph "Flutter Shell"
SHELL_MAIN["shell/lib/main.dart"]
SHELL_APP["shell/lib/app.dart"]
SHELL_REGISTRY["shell/lib/registry.dart"]
WINDOWS_RUNNER["windows/runner/main.cpp"]
end
subgraph "Plugins"
ENGLISH_LISTENING_PLUGIN["plugins/english_listening/lib/plugin.dart"]
MEDIA_ADAPTER["plugins/english_listening/lib/services/media_player_adapter.dart"]
ENGLISH_IMPORT_SCREEN["plugins/english_listening/lib/screens/import_screen.dart"]
end
subgraph "Shared Libraries"
SHARED_AUTH["shared/shared_auth/lib/auth_service.dart"]
SHARED_DB["shared/shared_db/lib/database.dart"]
end
subgraph "Backend"
SERVER_MAIN["server/main.py"]
CONFIG["server/config.py"]
AUTH_ROUTER["server/routers/auth.py"]
AI_ROUTER["server/routers/ai.py"]
SONGS_ROUTER["server/routers/songs.py"]
SERVER_DB["server/database.py"]
end
SHELL_MAIN --> SHELL_APP
SHELL_APP --> SHELL_REGISTRY
WINDOWS_RUNNER --> SHELL_MAIN
SHELL_REGISTRY --> ENGLISH_LISTENING_PLUGIN
ENGLISH_LISTENING_PLUGIN --> MEDIA_ADAPTER
ENGLISH_LISTENING_PLUGIN --> ENGLISH_IMPORT_SCREEN
ENGLISH_IMPORT_SCREEN --> SHARED_AUTH
ENGLISH_IMPORT_SCREEN --> SHARED_DB
SHARED_AUTH --> SERVER_MAIN
SHARED_DB --> SERVER_MAIN
SERVER_MAIN --> CONFIG
SERVER_MAIN --> AUTH_ROUTER
SERVER_MAIN --> AI_ROUTER
SERVER_MAIN --> SONGS_ROUTER
AUTH_ROUTER --> SERVER_DB
AI_ROUTER --> SERVER_DB
SONGS_ROUTER --> SERVER_DB
```

**Diagram sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/shell/windows/runner/main.cpp:8-44](file://platform/shell/windows/runner/main.cpp#L8-L44)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/english_listening/lib/services/media_player_adapter.dart:28-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L28-L138)
- [platform/plugins/english_listening/lib/screens/import_screen.dart:69-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L69-L98)
- [platform/shared/shared_auth/lib/auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)
- [platform/shared/shared_db/lib/database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)
- [platform/server/config.py:6-23](file://platform/server/config.py#L6-L23)
- [platform/server/routers/auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [platform/server/routers/ai.py:20-655](file://platform/server/routers/ai.py#L20-L655)
- [platform/server/routers/songs.py:14-141](file://platform/server/routers/songs.py#L14-L141)
- [platform/server/database.py:14-176](file://platform/server/database.py#L14-L176)

**Section sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/plugins/english_listening/pubspec.yaml:1-36](file://platform/plugins/english_listening/pubspec.yaml#L1-L36)

## Core Components
- Flutter Shell: Bootstraps providers, initializes auth and DB, configures routing, and hosts plugins.
- Windows Platform Adapter: Native Windows runner with COM initialization, console attachment, and Flutter window management.
- Plugins: Feature modules exposing routes and UI; English Listening includes import, player, favorites, typing, and settings.
- Media Player Abstraction Layer: Cross-platform media controller adapter using media_kit for consistent playback API.
- Shared Libraries:
  - shared_auth: HTTP client setup, token storage, login/register/refresh flows.
  - shared_db: Drift ORM schema and migrations for local SQLite.
- Backend:
  - FastAPI app with CORS, lifespan initialization, and router registration.
  - Centralized configuration management using Pydantic Settings.
  - Auth router: register/login/refresh/me endpoints using JWT and bcrypt.
  - AI router: translation, collocation detection, cloze generation, examples, word lookup, tutor chat, mistake analysis, transcription, and caching.
  - Songs router: search, lyrics, audio streaming, and integration with external music platforms.
  - Server database: SQLAlchemy models for users, favorites, collocations, flashcards, reviews, AI cache, typing results, AB history, sync status, video sources, and Anki logs.

Key technology stack:
- Flutter/Dart for cross-platform UI.
- Riverpod for reactive state management.
- Drift ORM for SQLite operations.
- Python/FastAPI for REST API services.
- Pydantic Settings for centralized configuration management.
- External AI integrations: Whisper transcription via Groq; translation and analysis via Ollama, Gemini, DeepSeek, MLX, and Groq chat models.

**Updated** Added Windows platform adapter and media player abstraction layer as core architectural components.

**Section sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/windows/runner/main.cpp:8-44](file://platform/shell/windows/runner/main.cpp#L8-L44)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/english_listening/lib/services/media_player_adapter.dart:28-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L28-L138)
- [platform/shared/shared_auth/lib/auth_service.dart:29-168](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L168)
- [platform/shared/shared_db/lib/database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [platform/server/main.py:10-42](file://platform/server/main.py#L10-L42)
- [platform/server/config.py:6-23](file://platform/server/config.py#L6-L23)
- [platform/server/routers/auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [platform/server/routers/ai.py:20-800](file://platform/server/routers/ai.py#L20-L800)
- [platform/server/routers/songs.py:14-498](file://platform/server/routers/songs.py#L14-L498)
- [platform/server/database.py:14-176](file://platform/server/database.py#L14-L176)

## Architecture Overview
The system follows a client-server architecture with a plugin-based frontend:
- The Flutter shell initializes shared services and registers plugin routes.
- Windows platform provides native runner with COM initialization and console management.
- Plugins use shared_auth to call backend APIs and shared_db for local persistence.
- The backend exposes REST endpoints grouped by feature (auth, ai, songs, etc.).
- AI services are integrated through HTTP clients with fallback strategies and caching.

```mermaid
graph TB
Client["Flutter Shell + Plugins"]
WindowsRunner["Windows Native Runner<br/>COM Init + Console Mgmt"]
Auth["Auth Service (Dio)"]
LocalDB["Drift SQLite (shared_db)"]
MediaAdapter["Media Player Abstraction<br/>media_kit adapter"]
Backend["FastAPI App"]
Config["Centralized Settings<br/>Pydantic BaseSettings"]
AuthRouter["Auth Router"]
AIRouter["AI Router"]
SongsRouter["Songs Router"]
ServerDB["SQLAlchemy Models"]
ExternalAI["External AI Services<br/>Groq Whisper / Ollama / Gemini / DeepSeek / MLX"]
MusicServices["Music Platforms<br/>iTunes / QQ Music / YouTube / Lyrics.ovh / Netease"]
Client --> WindowsRunner
Client --> Auth
Client --> LocalDB
Client --> MediaAdapter
Auth --> Backend
MediaAdapter --> Client
Backend --> Config
Backend --> AuthRouter
Backend --> AIRouter
Backend --> SongsRouter
AuthRouter --> ServerDB
AIRouter --> ServerDB
AIRouter --> ExternalAI
SongsRouter --> MusicServices
```

**Diagram sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/windows/runner/main.cpp:8-44](file://platform/shell/windows/runner/main.cpp#L8-L44)
- [platform/plugins/english_listening/lib/services/media_player_adapter.dart:28-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L28-L138)
- [platform/shared/shared_auth/lib/auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)
- [platform/shared/shared_db/lib/database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)
- [platform/server/config.py:6-23](file://platform/server/config.py#L6-L23)
- [platform/server/routers/auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [platform/server/routers/ai.py:20-800](file://platform/server/routers/ai.py#L20-L800)
- [platform/server/routers/songs.py:14-498](file://platform/server/routers/songs.py#L14-L498)
- [platform/server/database.py:14-176](file://platform/server/database.py#L14-L176)

## Detailed Component Analysis

### Flutter Shell, Windows Platform, and Plugin Registry
- The shell bootstraps providers, initializes AuthService and AppDatabase, then runs the root app with GoRouter.
- Windows runner handles COM initialization, console attachment, and Flutter window lifecycle management.
- The registry lists all plugins; each plugin declares id, name, description, icon, routePath, pageBuilder, and sortOrder.
- Routes include home, login, import, player, settings, typing, favorites, anki-import, and dynamic plugin routes.

```mermaid
sequenceDiagram
participant Main as "main.dart"
participant WindowsRunner as "Windows Runner"
participant App as "app.dart"
participant Registry as "registry.dart"
participant Plugin as "EnglishListeningPlugin"
participant Screen as "ImportScreen"
WindowsRunner->>WindowsRunner : Initialize COM & Console
WindowsRunner->>Main : Launch Flutter Engine
Main->>Main : Initialize AuthService and AppDatabase
Main->>App : Run ProviderScope(ShellApp)
App->>Registry : Read pluginRegistry
Registry-->>App : List of PlatformPlugin
App->>Plugin : Resolve routePath and pageBuilder
Plugin-->>App : PageBuilder returns ImportScreen
App->>Screen : Render ImportScreen
```

**Diagram sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/windows/runner/main.cpp:8-44](file://platform/shell/windows/runner/main.cpp#L8-L44)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)

**Section sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/windows/runner/main.cpp:8-44](file://platform/shell/windows/runner/main.cpp#L8-L44)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)

### Media Player Abstraction Layer
- The MediaController provides a unified interface for media playback across platforms using media_kit.
- Supports both file-based and network URL sources with consistent API surface.
- Exposes playback state through MediaControllerValue with position, duration, and aspect ratio tracking.
- Integrates with video rendering through VideoController for visual content display.

```mermaid
classDiagram
class MediaController {
+initialize() Future~void~
+play() Future~void~
+pause() Future~void~
+seekTo(Duration) Future~void~
+setPlaybackSpeed(double) Future~void~
+value MediaControllerValue
+videoController VideoController
}
class MediaControllerValue {
+bool isInitialized
+bool isPlaying
+Duration position
+Duration duration
+double aspectRatio
}
class Player {
+open(Media)
+play()
+pause()
+seek(Duration)
+setRate(double)
}
MediaController --> Player : uses
MediaController --> MediaControllerValue : exposes
```

**Diagram sources**
- [platform/plugins/english_listening/lib/services/media_player_adapter.dart:28-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L28-L138)

**Section sources**
- [platform/plugins/english_listening/lib/services/media_player_adapter.dart:28-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L28-L138)

### Media Import Flow (English Listening Plugin)
- Users pick media files or parse URLs.
- The screen saves media records locally and navigates to the player with parameters including media path, subtitle path/content, and extension.
- History playback resolves blob paths and passes subtitle metadata to the player.

```mermaid
flowchart TD
Start(["User selects media"]) --> Pick["Pick media file"]
Pick --> SaveRecord["Save media record locally"]
SaveRecord --> Navigate["Navigate to Player with params"]
Navigate --> Player["Player renders media and subtitles"]
Start --> ParseURL["Parse URL and download"]
ParseURL --> Download["Download progress/status"]
Download --> SaveRecord
```

**Diagram sources**
- [platform/plugins/english_listening/lib/screens/import_screen.dart:49-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L49-L98)
- [platform/plugins/english_listening/lib/screens/import_screen.dart:108-149](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L108-L149)

**Section sources**
- [platform/plugins/english_listening/lib/screens/import_screen.dart:49-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L49-L98)
- [platform/plugins/english_listening/lib/screens/import_screen.dart:108-149](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L108-L149)

### Authentication Flow (Client-Server)
- The Dart AuthService initializes Dio with base URL and interceptors, supports mock mode, persists tokens, and handles refresh.
- The backend auth router provides register, login, refresh, and me endpoints using JWT and bcrypt.

```mermaid
sequenceDiagram
participant Client as "AuthService (Dart)"
participant Backend as "FastAPI Auth Router"
participant DB as "SQLAlchemy User Model"
Client->>Backend : POST /api/auth/register
Backend->>DB : Create user and hash password
DB-->>Backend : Persisted user
Backend-->>Client : TokenResponse(access_token, refresh_token)
Client->>Backend : POST /api/auth/login
Backend->>DB : Lookup user by email
DB-->>Backend : User record
Backend-->>Client : TokenResponse
Client->>Backend : GET /api/auth/me
Backend->>DB : Fetch user by ID
DB-->>Backend : User details
Backend-->>Client : UserResponse
```

**Diagram sources**
- [platform/shared/shared_auth/lib/auth_service.dart:29-168](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L168)
- [platform/server/routers/auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [platform/server/database.py:22-31](file://platform/server/database.py#L22-L31)

**Section sources**
- [platform/shared/shared_auth/lib/auth_service.dart:29-168](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L168)
- [platform/server/routers/auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [platform/server/database.py:22-31](file://platform/server/database.py#L22-L31)

### Centralized Configuration Management
- The backend uses Pydantic Settings for centralized configuration management with environment variable support.
- Configuration includes database connections, AI service endpoints, API keys, and security settings.
- Settings are loaded from .env files with UTF-8 encoding support.

```mermaid
graph TB
ConfigFile[".env File"]
Settings["Pydantic Settings Class"]
SecretKey["secret_key"]
Algorithm["algorithm"]
TokenExpiry["access_token_expire_hours"]
RefreshExpiry["refresh_token_expire_days"]
DatabaseURL["database_url"]
OllamaConfig["ollama_base_url/model"]
GeminiKey["gemini_api_key"]
DeepSeekKey["deepseek_api_key"]
GroqKey["groq_api_key"]
MLXConfig["mlx_base_url/model"]
ConfigFile --> Settings
Settings --> SecretKey
Settings --> Algorithm
Settings --> TokenExpiry
Settings --> RefreshExpiry
Settings --> DatabaseURL
Settings --> OllamaConfig
Settings --> GeminiKey
Settings --> DeepSeekKey
Settings --> GroqKey
Settings --> MLXConfig
```

**Diagram sources**
- [platform/server/config.py:6-23](file://platform/server/config.py#L6-L23)

**Section sources**
- [platform/server/config.py:6-23](file://platform/server/config.py#L6-L23)

### AI Processing Pipeline
- The AI router exposes endpoints for translation, collocation detection, cloze generation, examples, word lookup, tutor chat, mistake analysis, and transcription.
- It uses a fallback chain across multiple AI providers and caches responses in both local SQLite and server-side AI cache tables.
- Transcription extracts audio via ffmpeg and calls Groq Whisper, returning SRT content.

```mermaid
sequenceDiagram
participant Client as "Flutter Plugin"
participant Backend as "FastAPI AI Router"
participant Cache as "AI Cache (SQLite/DB)"
participant Providers as "AI Providers<br/>Ollama/Gemini/DeepSeek/MLX/Groq"
Client->>Backend : POST /api/ai/translate
Backend->>Cache : Check cache
alt Cached
Cache-->>Backend : Response
Backend-->>Client : TranslateResponse(cached=true)
else Not cached
Backend->>Providers : Fallback chain
Providers-->>Backend : LLM response
Backend->>Cache : Write cache
Backend-->>Client : TranslateResponse(cached=false)
end
Client->>Backend : POST /api/ai/transcribe
Backend->>Backend : Extract audio (ffmpeg)
Backend->>Providers : Groq Whisper
Providers-->>Backend : Segments JSON
Backend->>Backend : Parse to SRT
Backend-->>Client : TranscribeResponse(srt_content)
```

**Diagram sources**
- [platform/server/routers/ai.py:20-800](file://platform/server/routers/ai.py#L20-L800)
- [platform/shared/shared_db/lib/database.dart:116-126](file://platform/shared/shared_db/lib/database.dart#L116-L126)
- [platform/server/database.py:96-105](file://platform/server/database.py#L96-L105)

**Section sources**
- [platform/server/routers/ai.py:20-800](file://platform/server/routers/ai.py#L20-L800)

### Song Discovery and Streaming
- The songs router searches iTunes and QQ Music, fetches lyrics from lyrics.ovh and Netease, and streams audio from YouTube or iTunes previews.
- It caches downloaded audio locally and supports byte-range requests.

```mermaid
sequenceDiagram
participant Client as "Flutter Plugin"
participant Backend as "FastAPI Songs Router"
participant iTunes as "iTunes Search"
participant QQ as "QQ Music API"
participant YT as "YouTube Audio"
participant Lyrics as "Lyrics.ovh / Netease"
Client->>Backend : GET /api/songs/search?q=...
Backend->>iTunes : Search songs
Backend->>QQ : Search songs
Backend-->>Client : SearchResponse(results)
Client->>Backend : GET /api/songs/stream?artist=&title=
Backend->>YT : Find audio URL
YT-->>Backend : Audio URL
Backend-->>Client : FileResponse(Streaming MP3/M4A)
Client->>Backend : GET /api/songs/lyrics?artist=&title=
Backend->>Lyrics : Fetch lyrics
Lyrics-->>Backend : Lyrics data
Backend-->>Client : Lyrics object
```

**Diagram sources**
- [platform/server/routers/songs.py:14-498](file://platform/server/routers/songs.py#L14-L498)

**Section sources**
- [platform/server/routers/songs.py:14-498](file://platform/server/routers/songs.py#L14-L498)

### Data Models and Persistence
- Client-side Drift schema defines tables for users, favorites, collocations, flashcards, flashcard reviews, sync status, listening history, AI cache, media categories, and media records.
- Server-side SQLAlchemy models define corresponding entities for persistence and synchronization.

```mermaid
erDiagram
USERS {
string id PK
string username UK
string email UK
string password_hash
datetime created_at
datetime updated_at
}
FAVORITES {
string id PK
string user_id FK
string type
string content_text
string context
string cefr_level
float media_time
string cue_id
datetime created_at
datetime updated_at
}
COLLOCATIONS {
string id PK
string user_id FK
string type
string collocation_text
string meaning
string source_cue_id
string source_text
boolean ai_detected
datetime created_at
}
FLASHCARDS {
string id PK
string user_id FK
string front_text
string front_hint
string back_answer
string back_meaning
string back_original
string media_file_path
string media_file_id
float media_time
string cue_id
string source_title
string tags
int review_count
datetime next_review_at
float ease_factor
float interval
boolean ai_generated
string examples
datetime created_at
datetime updated_at
}
FLASHCARD_REVIEWS {
string id PK
string flashcard_id FK
int rating
datetime reviewed_at
}
SYNC_STATUS {
string user_id PK
datetime last_synced_at
int server_generation
}
LISTENING_HISTORY {
string id PK
string user_id FK
string media_path
string media_name
string subtitle_path
string subtitle_content
float progress
float duration
string episode_index
string episode_title
datetime last_played_at
datetime created_at
}
AI_CACHE {
string cache_key PK
string task_type
string input_hash
string response
datetime created_at
datetime expires_at
}
MEDIA_CATEGORIES {
string id PK
string name
string icon_name
string type
string platform
int sort_order
datetime created_at
}
MEDIA_RECORDS {
string id PK
string user_id FK
string category_id FK
string name
string path
string subtitle_path
string subtitle_content
string thumbnail_url
float duration
datetime created_at
datetime updated_at
}
USERS ||--o{ FAVORITES : owns
USERS ||--o{ COLLOCATIONS : owns
USERS ||--o{ FLASHCARDS : owns
FLASHCARDS ||--o{ FLASHCARD_REVIEWS : has_reviews
USERS ||--o{ LISTENING_HISTORY : tracks
USERS ||--o{ MEDIA_RECORDS : contains
```

**Diagram sources**
- [platform/shared/shared_db/lib/database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [platform/server/database.py:22-166](file://platform/server/database.py#L22-L166)

**Section sources**
- [platform/shared/shared_db/lib/database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [platform/server/database.py:22-166](file://platform/server/database.py#L22-L166)

## Dependency Analysis
- Shell depends on shared_ui, shared_auth, shared_db, and plugins.
- English Listening plugin depends on flutter_riverpod, drift, http, and shared libraries.
- Backend FastAPI app includes routers for auth, songs, video, ai, favorites, flashcards, sync, and anki_import.
- AI router integrates multiple external providers with fallback logic and caching.

```mermaid
graph LR
Shell["Shell (pubspec.yaml)"] --> SharedUI["shared_ui"]
Shell --> SharedAuth["shared_auth"]
Shell --> SharedDB["shared_db"]
Shell --> EnglishListening["english_listening"]
Shell --> Flashcards["flashcards"]
Shell --> EnglishSongs["english_songs"]
EnglishListening --> SharedAuth
EnglishListening --> SharedDB
EnglishListening --> Drift["drift"]
EnglishListening --> Riverpod["flutter_riverpod"]
EnglishListening --> MediaKit["media_kit"]
Backend["FastAPI main.py"] --> Config["config.py"]
Backend --> AuthRouter["routers/auth.py"]
Backend --> AIRouter["routers/ai.py"]
Backend --> SongsRouter["routers/songs.py"]
AIRouter --> ExternalAI["External AI Providers"]
```

**Diagram sources**
- [platform/shell/pubspec.yaml:9-27](file://platform/shell/pubspec.yaml#L9-L27)
- [platform/plugins/english_listening/pubspec.yaml:10-26](file://platform/plugins/english_listening/pubspec.yaml#L10-L26)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)
- [platform/server/config.py:6-23](file://platform/server/config.py#L6-L23)
- [platform/server/routers/ai.py:20-800](file://platform/server/routers/ai.py#L20-L800)

**Section sources**
- [platform/shell/pubspec.yaml:9-27](file://platform/shell/pubspec.yaml#L9-L27)
- [platform/plugins/english_listening/pubspec.yaml:10-26](file://platform/plugins/english_listening/pubspec.yaml#L10-L26)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)

## Performance Considerations
- Use local Drift SQLite for fast reads/writes and offline support.
- Cache AI responses to reduce latency and external API costs.
- Stream audio where possible to minimize memory usage.
- Leverage server-side caching for transcription outputs and song downloads.
- Avoid unnecessary network calls by checking local cache before remote requests.
- Utilize media_kit for efficient cross-platform media playback with proper resource cleanup.

**Updated** Added media_kit performance considerations for efficient cross-platform media playback.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- If AI features return unavailable errors, verify provider configuration and API keys.
- For transcription failures, ensure ffmpeg is installed and accessible.
- When authentication fails, check token persistence and refresh flow.
- For media import issues, confirm file paths and blob resolution logic.
- For Windows-specific issues, verify COM initialization and console attachment.
- For media playback problems, check media_kit installation and platform-specific dependencies.

**Updated** Added Windows platform and media player troubleshooting guidance.

**Section sources**
- [platform/server/routers/ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [platform/server/routers/ai.py:615-655](file://platform/server/routers/ai.py#L615-L655)
- [platform/shared/shared_auth/lib/auth_service.dart:111-140](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L140)
- [platform/plugins/english_listening/lib/screens/import_screen.dart:139-149](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L139-L149)
- [platform/shell/windows/runner/main.cpp:12-18](file://platform/shell/windows/runner/main.cpp#L12-L18)
- [platform/plugins/english_listening/lib/services/media_player_adapter.dart:85-87](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L85-L87)

## Conclusion
Pixel Listen's architecture combines a modular Flutter shell with feature plugins, shared Dart libraries for auth and persistence, and a robust FastAPI backend integrating multiple AI services. The design emphasizes reusability, scalability, and performance through caching, streaming, and local-first data management. Recent enhancements include Windows platform adaptation with native runner support, a media player abstraction layer for cross-platform compatibility, and centralized configuration management using Pydantic Settings. This documentation outlines component boundaries, integration points, and data pathways to guide development and deployment.

**Updated** Added coverage of recent infrastructure enhancements including Windows platform support, media player abstraction, and centralized configuration management.

[No sources needed since this section summarizes without analyzing specific files]