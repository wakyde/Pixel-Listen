# Component Interactions

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/shared/shared_auth/lib/auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [platform/shared/shared_db/lib/database.dart](file://platform/shared/shared_db/lib/database.dart)
- [platform/shared/shared_db/lib/sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
- [platform/server/main.py](file://platform/server/main.py)
- [platform/server/routers/songs.py](file://platform/server/routers/songs.py)
- [platform/server/routers/flashcards.py](file://platform/server/routers/flashcards.py)
- [platform/plugins/english_listening/lib/services/subtitle_parser.dart](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart)
- [platform/plugins/flashcards/lib/services/notification_service.dart](file://platform/plugins/flashcards/lib/services/notification_service.dart)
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
This document explains how Pixel Listen’s major components interact: the shell application coordinates with plugins, shared libraries provide common functionality, and frontend components communicate with backend services. It focuses on event-driven communication patterns, API call flows, state synchronization mechanisms, error propagation strategies, and cross-cutting concerns such as logging, error handling, and monitoring across component boundaries.

Pixel Listen is a language listening practice tool that supports media import, subtitles, AB loop, playback speed control, favorites, typing mode, shadowing, and Anki export. The tech stack includes React 18 + TypeScript + Vite for the web client, Zustand for state management, IndexedDB persistence, and Web Audio API for clip extraction. The Flutter-based platform provides a shell app, plugin packages, shared libraries (auth, database, UI), and a Python FastAPI server.

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)

## Project Structure
The project is organized into:
- Shell application: Flutter app that hosts plugins and routes to them.
- Plugins: Independent Flutter packages implementing a plugin interface.
- Shared libraries: Common auth, database, and UI capabilities.
- Backend server: FastAPI service exposing REST endpoints for authentication, songs, video, AI, favorites, flashcards, sync, and Anki import.

```mermaid
graph TB
subgraph "Shell App"
ShellMain["Shell main<br/>initializes services"]
ShellApp["Shell app<br/>GoRouter + theme"]
Registry["Plugin registry<br/>list of PlatformPlugin"]
end
subgraph "Plugins"
EL["English Listening Plugin"]
FC["Flashcards Plugin"]
ES["English Songs Plugin"]
end
subgraph "Shared Libraries"
Auth["shared_auth<br/>AuthService"]
DB["shared_db<br/>AppDatabase + SyncService"]
UI["shared_ui<br/>theme & responsive"]
end
subgraph "Backend Server"
ServerMain["FastAPI main<br/>routers mounted"]
RSongs["songs router"]
RFlashcards["flashcards router"]
end
ShellMain --> ShellApp
ShellApp --> Registry
Registry --> EL
Registry --> FC
Registry --> ES
EL --> Auth
FC --> Auth
ES --> Auth
EL --> DB
FC --> DB
ES --> DB
EL --> UI
FC --> UI
ES --> UI
EL --> ServerMain
FC --> ServerMain
ES --> ServerMain
ServerMain --> RSongs
ServerMain --> RFlashcards
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)
- [platform/shared/shared_db/lib/sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [platform/server/main.py:16-37](file://platform/server/main.py#L16-L37)
- [platform/server/routers/songs.py:14-141](file://platform/server/routers/songs.py#L14-L141)
- [platform/server/routers/flashcards.py:12-277](file://platform/server/routers/flashcards.py#L12-L277)

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/server/main.py:16-37](file://platform/server/main.py#L16-L37)

## Core Components
- Shell application: Initializes shared services (authentication, database), configures routing, and renders plugin pages via a registry.
- Plugins: Implement a standard interface providing metadata, route path, and page builder; they can run standalone or inside the shell.
- Shared libraries: Provide authentication (token management, Dio instance), local database schema and migrations, and UI themes/responsive layout.
- Backend server: Exposes REST APIs for songs, flashcards, and other features; uses CORS middleware and mounts routers.

Key responsibilities:
- Shell coordinates plugin discovery and navigation.
- Plugins encapsulate feature logic and UI while sharing infrastructure.
- Shared libraries ensure consistent auth, data access, and UI.
- Backend serves data and integrates external services (e.g., music platforms).

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)
- [platform/server/main.py:16-37](file://platform/server/main.py#L16-L37)

## Architecture Overview
The architecture follows an event-driven and layered design:
- Shell initializes services and sets up routing.
- Plugins register themselves via a registry and expose pages through a standardized interface.
- Frontend components use shared auth and database layers to interact with the backend.
- Backend exposes REST endpoints; some endpoints stream media or proxy to external services.

```mermaid
sequenceDiagram
participant User as "User"
participant Shell as "Shell App"
participant Router as "GoRouter"
participant Plugin as "PlatformPlugin"
participant SharedAuth as "AuthService"
participant SharedDB as "AppDatabase"
participant Server as "FastAPI Server"
User->>Shell : Launch app
Shell->>SharedAuth : initialize(baseUrl, mockMode)
Shell->>SharedDB : initialize()
Shell->>Router : configure routes
User->>Router : Navigate to plugin route
Router->>Plugin : pageBuilder(context)
Plugin->>SharedAuth : Access user/token
Plugin->>SharedDB : Read/write shared tables
Plugin->>Server : HTTP requests (REST)
Server-->>Plugin : JSON responses / streams
Plugin-->>User : Render UI updates
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)
- [platform/server/main.py:16-37](file://platform/server/main.py#L16-L37)

## Detailed Component Analysis

### Shell Application Coordination with Plugins
- Initialization: The shell initializes MediaKit, AuthService, and AppDatabase, then runs the shell app within a ProviderScope.
- Routing: GoRouter defines core routes and dynamically adds plugin routes from the registry. Each plugin supplies its own routePath and pageBuilder.
- Registry: A list of PlatformPlugin implementations is maintained centrally; adding a new plugin requires registering it here.

```mermaid
flowchart TD
Start(["Shell main"]) --> InitAuth["Initialize AuthService"]
InitAuth --> InitDB["Initialize AppDatabase"]
InitDB --> RunApp["Run ShellApp with ProviderScope"]
RunApp --> ConfigureRouter["Configure GoRouter"]
ConfigureRouter --> AddPluginRoutes["Add routes from pluginRegistry"]
AddPluginRoutes --> End(["Ready to navigate to plugins"])
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)

### Plugin Interface and Examples
- English Listening Plugin: Implements PlatformPlugin with id, name, description, icon, routePath, pageBuilder, and sortOrder.
- Flashcards Plugin: Implements PlatformPlugin and includes a home screen with tabs for review, list, and stats; initializes notification service.
- English Songs Plugin: Implements PlatformPlugin for song learning features.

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
class FlashcardsPlugin {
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
PlatformPlugin <|.. EnglishListeningPlugin
PlatformPlugin <|.. FlashcardsPlugin
PlatformPlugin <|.. SongLearningPlugin
```

**Diagram sources**
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

**Section sources**
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

### Shared Libraries: Authentication and Database
- AuthService: Manages Dio instance, token storage, current user stream, login/register/logout, and token refresh. Supports mock mode for development.
- AppDatabase: Defines shared tables (users, favorites, collocations, flashcards, etc.), migration strategy, and initialization modes (shared/isolated).
- SyncService: Registers tables for periodic sync with backend APIs; currently logs sync progress.

```mermaid
classDiagram
class AuthService {
-Dio _dio
-User? _currentUser
-bool _mockMode
-String? _accessToken
+initialize(mockMode, baseUrl)
+register(username, email, password)
+login(email, password)
+logout()
+userStream
+dio
+isLoggedIn
}
class AppDatabase {
+schemaVersion
+migration
+initialize(mode)
}
class SyncService {
+registerTable(tableName, dao, apiPath)
+startPeriodicSync(interval)
+stopPeriodicSync()
+sync()
}
AuthService --> AppDatabase : "uses shared DB"
SyncService --> AppDatabase : "registers tables"
```

**Diagram sources**
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)
- [platform/shared/shared_db/lib/sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

**Section sources**
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)
- [platform/shared/shared_db/lib/sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

### Backend Services: Songs and Flashcards
- Songs Router: Provides search, lyrics, audio retrieval, streaming, and caching; integrates external services (iTunes, QQ Music, Netease, YouTube).
- Flashcards Router: CRUD operations for flashcards, due card queries, counts, and spaced repetition review logic.

```mermaid
sequenceDiagram
participant Plugin as "Plugin UI"
participant Server as "FastAPI Server"
participant Songs as "songs router"
participant Flashcards as "flashcards router"
Plugin->>Server : GET /api/songs/search?q=...
Server->>Songs : search_songs(q, limit)
Songs-->>Plugin : SearchResponse
Plugin->>Server : GET /api/songs/stream?artist=...&title=...
Server->>Songs : stream_audio(artist, title)
Songs-->>Plugin : StreamingResponse (audio)
Plugin->>Server : POST /api/flashcards
Server->>Flashcards : create_flashcard(item)
Flashcards-->>Plugin : FlashcardResponse
Plugin->>Server : GET /api/flashcards/due
Server->>Flashcards : list_due_cards(user_id)
Flashcards-->>Plugin : List[FlashcardResponse]
```

**Diagram sources**
- [platform/server/routers/songs.py:54-141](file://platform/server/routers/songs.py#L54-L141)
- [platform/server/routers/flashcards.py:77-164](file://platform/server/routers/flashcards.py#L77-L164)
- [platform/server/routers/flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

**Section sources**
- [platform/server/routers/songs.py:54-141](file://platform/server/routers/songs.py#L54-L141)
- [platform/server/routers/flashcards.py:77-164](file://platform/server/routers/flashcards.py#L77-L164)
- [platform/server/routers/flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

### Subtitle Parsing Flow (English Listening Plugin)
SubtitleParser handles SRT, VTT, ASS formats, bilingual text splitting, duplicate removal, progressive cue merging, and post-processing.

```mermaid
flowchart TD
Start(["parseFromContent(content, extension)"]) --> Detect["Detect format (.srt/.vtt/.ass)"]
Detect --> ParseSRT{"Is .srt?"}
ParseSRT --> |Yes| DoParseSRT["parseSrt()"]
ParseSRT --> |No| ParseVTT{"Is .vtt?"}
ParseVTT --> |Yes| DoParseVTT["parseVtt()"]
ParseVTT --> |No| ParseASS{"Is .ass/.ssa?"}
ParseASS --> |Yes| DoParseASS["parseAss()"]
ParseASS --> |No| AutoDetect["Auto-detect content"]
AutoDetect --> PostProcess["Post-process cues"]
DoParseSRT --> PostProcess
DoParseVTT --> PostProcess
DoParseASS --> PostProcess
PostProcess --> Sort["Sort by start time"]
Sort --> RemoveShortDuplicates["Remove short duplicates"]
RemoveShortDuplicates --> MergeProgressive["Merge progressive cues"]
MergeProgressive --> Return["Return cleaned cues"]
```

**Diagram sources**
- [platform/plugins/english_listening/lib/services/subtitle_parser.dart:320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [platform/plugins/english_listening/lib/services/subtitle_parser.dart:345-378](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L378)
- [platform/plugins/english_listening/lib/services/subtitle_parser.dart:380-434](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L380-L434)

**Section sources**
- [platform/plugins/english_listening/lib/services/subtitle_parser.dart:320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [platform/plugins/english_listening/lib/services/subtitle_parser.dart:345-378](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L378)
- [platform/plugins/english_listening/lib/services/subtitle_parser.dart:380-434](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L380-L434)

### Notification Service (Flashcards Plugin)
ReviewNotificationService schedules daily review notifications based on due cards, manages permissions, and handles taps.

```mermaid
sequenceDiagram
participant Plugin as "Flashcards Plugin"
participant Notif as "ReviewNotificationService"
participant DB as "AppDatabase"
participant OS as "OS Notifications"
Plugin->>Notif : initialize()
Notif->>OS : request permissions
OS-->>Notif : granted
Notif->>DB : select flashcards
Notif->>Notif : scheduleDailyReview(hour, minute)
Notif->>OS : zonedSchedule(daily reminder)
OS-->>Plugin : notification tapped
```

**Diagram sources**
- [platform/plugins/flashcards/lib/services/notification_service.dart:14-37](file://platform/plugins/flashcards/lib/services/notification_service.dart#L14-L37)
- [platform/plugins/flashcards/lib/services/notification_service.dart:60-101](file://platform/plugins/flashcards/lib/services/notification_service.dart#L60-L101)

**Section sources**
- [platform/plugins/flashcards/lib/services/notification_service.dart:14-37](file://platform/plugins/flashcards/lib/services/notification_service.dart#L14-L37)
- [platform/plugins/flashcards/lib/services/notification_service.dart:60-101](file://platform/plugins/flashcards/lib/services/notification_service.dart#L60-L101)

## Dependency Analysis
- Shell depends on shared libraries (auth, db, ui) and plugin packages.
- Plugins depend on shared libraries but not on each other; data sharing occurs via shared_db tables.
- Backend servers mount routers for different features; CORS is enabled for cross-origin requests.

```mermaid
graph LR
Shell["Shell App"] --> SharedAuth["shared_auth"]
Shell --> SharedDB["shared_db"]
Shell --> SharedUI["shared_ui"]
Shell --> Plugins["Plugins"]
Plugins --> SharedAuth
Plugins --> SharedDB
Plugins --> SharedUI
Plugins --> Server["FastAPI Server"]
Server --> Routers["Routers (songs, flashcards, ...)"]
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/server/main.py:16-37](file://platform/server/main.py#L16-L37)

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/server/main.py:16-37](file://platform/server/main.py#L16-L37)

## Performance Considerations
- Caching: Backend caches audio files locally and streams previews when needed; this reduces network overhead and improves playback responsiveness.
- Streaming: Large media assets are streamed rather than fully downloaded, reducing memory pressure on clients.
- Database indexing: Migration strategy creates indexes for frequently queried fields (e.g., user_id, next_review_at), improving query performance.
- Periodic sync: SyncService allows background synchronization; intervals should be tuned to balance freshness and battery/network usage.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Authentication issues: Verify AuthService initialization parameters (baseUrl, mockMode); check token persistence and refresh flow.
- Database schema mismatches: Ensure AppDatabase.schemaVersion aligns with migrations; add migrations for schema changes following compatibility rules.
- Plugin registration errors: Confirm plugin is added to registry and implements PlatformPlugin correctly; verify route paths do not conflict.
- Backend connectivity: Check CORS settings and router mounting; validate API endpoints return expected status codes and payloads.
- Notification scheduling: Ensure permissions are granted and timezone initialization is correct; handle exceptions during scheduling.

**Section sources**
- [platform/shared/shared_auth/lib/auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)
- [platform/shared/shared_db/lib/database.dart:178-218](file://platform/shared/shared_db/lib/database.dart#L178-L218)
- [platform/server/main.py:22-37](file://platform/server/main.py#L22-L37)
- [platform/plugins/flashcards/lib/services/notification_service.dart:14-37](file://platform/plugins/flashcards/lib/services/notification_service.dart#L14-L37)

## Conclusion
Pixel Listen’s architecture separates concerns across shell, plugins, shared libraries, and backend services. The shell coordinates plugin discovery and routing; plugins encapsulate feature logic while leveraging shared auth, database, and UI capabilities. Event-driven patterns (streams, periodic sync) and REST APIs enable loose coupling and clear boundaries. Error handling and logging are present at multiple layers, supporting robust operation and maintainability. Following the plugin spec and using shared libraries ensures consistency and scalability as new features are added.

[No sources needed since this section summarizes without analyzing specific files]