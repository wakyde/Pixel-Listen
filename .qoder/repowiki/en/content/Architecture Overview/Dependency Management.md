# Dependency Management

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [platform/shell/pubspec.yaml](file://platform/shell/pubspec.yaml)
- [platform/plugins/english_listening/pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
- [platform/plugins/english_songs/pubspec.yaml](file://platform/plugins/english_songs/pubspec.yaml)
- [platform/plugins/flashcards/pubspec.yaml](file://platform/plugins/flashcards/pubspec.yaml)
- [platform/shared/shared_auth/pubspec.yaml](file://platform/shared/shared_auth/pubspec.yaml)
- [platform/shared/shared_db/pubspec.yaml](file://platform/shared/shared_db/pubspec.yaml)
- [platform/shared/shared_ui/pubspec.yaml](file://platform/shared/shared_ui/pubspec.yaml)
- [platform/server/requirements.txt](file://platform/server/requirements.txt)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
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
This document explains the dependency management strategy for Pixel Listen, a Flutter-based learning platform with multiple plugins and a FastAPI backend. It focuses on how packages are declared, resolved, and composed across the shell, plugins, shared libraries, and server.

## Project Structure
Pixel Listen is organized into:
- Shell: application entry point and plugin registry
- Plugins: feature modules (English Listening, English Songs, Flashcards)
- Shared: cross-cutting packages (UI, Auth, Database)
- Server: FastAPI backend services

```mermaid
graph TB
subgraph "Flutter Client"
shell["shell"]
el["english_listening"]
es["english_songs"]
fc["flashcards"]
su["shared_ui"]
sa["shared_auth"]
sd["shared_db"]
end
subgraph "Backend"
fastapi["FastAPI Server"]
end
shell --> el
shell --> es
shell --> fc
el --> su
el --> sa
el --> sd
es --> su
es --> sa
es --> sd
fc --> su
fc --> sa
fc --> sd
sd --> sa
sa --> su
shell --> fastapi
el --> fastapi
es --> fastapi
fc --> fastapi
```

**Diagram sources**
- [platform/shell/pubspec.yaml:9-28](file://platform/shell/pubspec.yaml#L9-L28)
- [platform/plugins/english_listening/pubspec.yaml:10-28](file://platform/plugins/english_listening/pubspec.yaml#L10-L28)
- [platform/plugins/english_songs/pubspec.yaml:10-28](file://platform/plugins/english_songs/pubspec.yaml#L10-L28)
- [platform/plugins/flashcards/pubspec.yaml:10-24](file://platform/plugins/flashcards/pubspec.yaml#L10-L24)
- [platform/shared/shared_auth/pubspec.yaml:10-17](file://platform/shared/shared_auth/pubspec.yaml#L10-L17)
- [platform/shared/shared_db/pubspec.yaml:10-21](file://platform/shared/shared_db/pubspec.yaml#L10-L21)
- [platform/shared/shared_ui/pubspec.yaml:10-17](file://platform/shared/shared_ui/pubspec.yaml#L10-L17)
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

**Section sources**
- [README.md:5-23](file://README.md#L5-L23)

## Core Components
The dependency graph centers around:
- Shell depends on all plugins and shared packages
- Plugins depend on shared packages and each other only through shared interfaces
- Shared packages provide UI, authentication, and data layer abstractions
- Backend uses FastAPI and related Python libraries

Key observations:
- All Flutter packages declare SDK constraints (^3.13.0), ensuring consistent Dart tooling
- Path dependencies are used for local packages to keep the monorepo cohesive
- The server is isolated from Flutter package resolution via requirements.txt

**Section sources**
- [platform/shell/pubspec.yaml:6-28](file://platform/shell/pubspec.yaml#L6-L28)
- [platform/plugins/english_listening/pubspec.yaml:6-28](file://platform/plugins/english_listening/pubspec.yaml#L6-L28)
- [platform/plugins/english_songs/pubspec.yaml:6-28](file://platform/plugins/english_songs/pubspec.yaml#L6-L28)
- [platform/plugins/flashcards/pubspec.yaml:6-24](file://platform/plugins/flashcards/pubspec.yaml#L6-L24)
- [platform/shared/shared_auth/pubspec.yaml:6-17](file://platform/shared/shared_auth/pubspec.yaml#L6-L17)
- [platform/shared/shared_db/pubspec.yaml:6-21](file://platform/shared/shared_db/pubspec.yaml#L6-L21)
- [platform/shared/shared_ui/pubspec.yaml:6-17](file://platform/shared/shared_ui/pubspec.yaml#L6-L17)
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

## Architecture Overview
At runtime, the shell discovers and registers plugins via a registry. Each plugin exposes metadata and a page builder that the shell renders.

```mermaid
sequenceDiagram
participant App as "Shell App"
participant Registry as "pluginRegistry"
participant EL as "EnglishListeningPlugin"
participant ES as "SongLearningPlugin"
participant FC as "FlashcardsPlugin"
App->>Registry : Read registered plugins
Registry-->>App : [EL, FC, ES]
App->>EL : Resolve route "/english-listening"
EL-->>App : WidgetBuilder -> ImportScreen
App->>FC : Resolve route "/flashcards"
FC-->>App : WidgetBuilder -> FlashcardsHomeScreen
App->>ES : Resolve route "/english-songs"
ES-->>App : WidgetBuilder -> SongListScreen
```

**Diagram sources**
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/plugins/english_listening/lib/plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)
- [platform/plugins/english_songs/lib/plugin.dart:5-25](file://platform/plugins/english_songs/lib/plugin.dart#L5-L25)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

## Detailed Component Analysis

### Shell Package Dependencies
The shell composes the application by depending on:
- Shared packages: shared_ui, shared_auth, shared_db
- Feature plugins: english_listening, flashcards, english_songs
- Platform features: media_kit, go_router, notifications

```mermaid
graph LR
shell["shell"] --> su["shared_ui"]
shell --> sa["shared_auth"]
shell --> sd["shared_db"]
shell --> el["english_listening"]
shell --> fc["flashcards"]
shell --> es["english_songs"]
```

**Diagram sources**
- [platform/shell/pubspec.yaml:9-28](file://platform/shell/pubspec.yaml#L9-L28)

**Section sources**
- [platform/shell/pubspec.yaml:9-28](file://platform/shell/pubspec.yaml#L9-L28)

### Plugin: English Listening
Dependencies include:
- Media playback: media_kit, media_kit_video, media_kit_libs_windows_video
- State and routing: flutter_riverpod, go_router
- Local storage: drift, shared_preferences
- Networking: http
- Shared packages: shared_ui, shared_auth, shared_db

```mermaid
graph LR
el["english_listening"] --> su["shared_ui"]
el --> sa["shared_auth"]
el --> sd["shared_db"]
el --> mk["media_kit + video"]
el --> dr["drift"]
el --> sp["shared_preferences"]
el --> hr["http"]
```

**Diagram sources**
- [platform/plugins/english_listening/pubspec.yaml:10-28](file://platform/plugins/english_listening/pubspec.yaml#L10-L28)

**Section sources**
- [platform/plugins/english_listening/pubspec.yaml:10-28](file://platform/plugins/english_listening/pubspec.yaml#L10-L28)

### Plugin: English Songs
Dependencies include:
- Audio playback: just_audio, just_audio_windows
- Local storage: sqflite, path_provider, path
- Recording: record
- File selection: file_picker
- Networking: http
- Shared packages: shared_ui, shared_auth, shared_db

```mermaid
graph LR
es["english_songs"] --> su["shared_ui"]
es --> sa["shared_auth"]
es --> sd["shared_db"]
es --> ja["just_audio + windows"]
es --> sq["sqflite"]
es --> pp["path_provider + path"]
es --> rc["record"]
es --> fp["file_picker"]
es --> hr["http"]
```

**Diagram sources**
- [platform/plugins/english_songs/pubspec.yaml:10-28](file://platform/plugins/english_songs/pubspec.yaml#L10-L28)

**Section sources**
- [platform/plugins/english_songs/pubspec.yaml:10-28](file://platform/plugins/english_songs/pubspec.yaml#L10-L28)

### Plugin: Flashcards
Dependencies include:
- Local storage: drift
- Routing: go_router
- File selection: file_picker
- Networking: http
- Notifications and scheduling: flutter_local_notifications, timezone
- Shared packages: shared_ui, shared_auth, shared_db

```mermaid
graph LR
fc["flashcards"] --> su["shared_ui"]
fc --> sa["shared_auth"]
fc --> sd["shared_db"]
fc --> dr["drift"]
fc --> hr["http"]
fc --> fln["flutter_local_notifications"]
fc --> tz["timezone"]
```

**Diagram sources**
- [platform/plugins/flashcards/pubspec.yaml:10-24](file://platform/plugins/flashcards/pubspec.yaml#L10-L24)

**Section sources**
- [platform/plugins/flashcards/pubspec.yaml:10-24](file://platform/plugins/flashcards/pubspec.yaml#L10-L24)

### Shared Packages

#### shared_ui
A minimal UI foundation package with no runtime dependencies beyond Flutter SDK.

```mermaid
graph LR
su["shared_ui"] --> flutter["flutter sdk"]
```

**Diagram sources**
- [platform/shared/shared_ui/pubspec.yaml:10-17](file://platform/shared/shared_ui/pubspec.yaml#L10-L17)

**Section sources**
- [platform/shared/shared_ui/pubspec.yaml:10-17](file://platform/shared/shared_ui/pubspec.yaml#L10-L17)

#### shared_auth
Provides unified authentication service, token interceptor, and API configuration.

```mermaid
graph LR
sa["shared_auth"] --> su["shared_ui"]
sa --> dio["dio"]
sa --> sp["shared_preferences"]
```

**Diagram sources**
- [platform/shared/shared_auth/pubspec.yaml:10-17](file://platform/shared/shared_auth/pubspec.yaml#L10-L17)

**Section sources**
- [platform/shared/shared_auth/pubspec.yaml:10-17](file://platform/shared/shared_auth/pubspec.yaml#L10-L17)

#### shared_db
Unified data layer using Drift with SQLite backend and sync support.

```mermaid
graph LR
sd["shared_db"] --> su["shared_ui"]
sd --> sa["shared_auth"]
sd --> drift["drift"]
sd --> sqlite["sqlite3"]
sd --> pp["path_provider + path"]
```

**Diagram sources**
- [platform/shared/shared_db/pubspec.yaml:10-21](file://platform/shared/shared_db/pubspec.yaml#L10-L21)

**Section sources**
- [platform/shared/shared_db/pubspec.yaml:10-21](file://platform/shared/shared_db/pubspec.yaml#L10-L21)

### Backend Dependencies
The FastAPI server declares its Python dependencies explicitly.

```mermaid
graph LR
server["FastAPI Server"] --> fastapi["fastapi"]
server --> uvicorn["uvicorn[standard]"]
server --> sqlalchemy["sqlalchemy[asyncio]"]
server --> aiosqlite["aiosqlite"]
server --> jose["python-jose[cryptography]"]
server --> passlib["passlib[bcrypt]"]
server --> pydantic["pydantic[email]"]
server --> settings["pydantic-settings"]
server --> multipart["python-multipart"]
server --> httpx["httpx"]
server --> dotenv["python-dotenv"]
server --> ytdlp["yt-dlp"]
server --> curlcffi["curl-cffi"]
```

**Diagram sources**
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

**Section sources**
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

## Dependency Analysis

### Cross-Cutting Relationships
- Plugins share common capabilities via shared_ui, shared_auth, and shared_db
- shared_db depends on shared_auth to attach auth context when syncing or accessing protected resources
- The shell orchestrates plugins without knowing their internal implementation details

```mermaid
graph TB
shell["shell"] --> el["english_listening"]
shell --> es["english_songs"]
shell --> fc["flashcards"]
el --> su["shared_ui"]
el --> sa["shared_auth"]
el --> sd["shared_db"]
es --> su
es --> sa
es --> sd
fc --> su
fc --> sa
fc --> sd
sd --> sa
```

**Diagram sources**
- [platform/shell/pubspec.yaml:17-28](file://platform/shell/pubspec.yaml#L17-L28)
- [platform/plugins/english_listening/pubspec.yaml:21-26](file://platform/plugins/english_listening/pubspec.yaml#L21-L26)
- [platform/plugins/english_songs/pubspec.yaml:23-28](file://platform/plugins/english_songs/pubspec.yaml#L23-L28)
- [platform/plugins/flashcards/pubspec.yaml:18-23](file://platform/plugins/flashcards/pubspec.yaml#L18-L23)
- [platform/shared/shared_db/pubspec.yaml:18-21](file://platform/shared/shared_db/pubspec.yaml#L18-L21)

### Plugin Registration Flow
The shell’s registry lists plugins; each plugin provides an id, name, description, icon, routePath, and pageBuilder.

```mermaid
classDiagram
class PlatformPlugin {
+string id
+string name
+string description
+IconData icon
+string routePath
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
- [platform/plugins/english_listening/lib/plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)
- [platform/plugins/english_songs/lib/plugin.dart:5-25](file://platform/plugins/english_songs/lib/plugin.dart#L5-L25)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

**Section sources**
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/plugins/english_listening/lib/plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)
- [platform/plugins/english_songs/lib/plugin.dart:5-25](file://platform/plugins/english_songs/lib/plugin.dart#L5-L25)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

## Performance Considerations
- Keep shared packages minimal to reduce transitive dependency overhead
- Prefer lazy loading for heavy plugins (e.g., media_kit) where possible
- Pin versions in pubspec.yaml and requirements.txt to avoid unexpected upgrades
- Use path dependencies for local packages to ensure deterministic builds

## Troubleshooting Guide
Common issues and resolutions:
- Dart SDK mismatch: Ensure all packages target ^3.13.0 as declared
- Missing native binaries: Install required system tools (ffmpeg, VS Build Tools) per README
- Backend environment: Configure .env and install Python dependencies from requirements.txt
- Plugin not appearing: Verify plugin is listed in shell’s registry and has a valid routePath

**Section sources**
- [README.md:25-56](file://README.md#L25-L56)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)

## Conclusion
Pixel Listen’s dependency management relies on a clear separation between shell, plugins, and shared packages, with explicit version pinning and path-based local dependencies. The FastAPI backend is isolated with its own requirements. This structure promotes modularity, testability, and maintainability while keeping the client and server ecosystems decoupled.