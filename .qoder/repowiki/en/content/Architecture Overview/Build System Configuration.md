# Build System Configuration

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [DEVELOPMENT_DOCS.md](file://DEVELOPMENT_DOCS.md)
- [platform/shell/pubspec.yaml](file://platform/shell/pubspec.yaml)
- [platform/plugins/english_listening/pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
- [platform/plugins/english_songs/pubspec.yaml](file://platform/plugins/english_songs/pubspec.yaml)
- [platform/plugins/flashcards/pubspec.yaml](file://platform/plugins/flashcards/pubspec.yaml)
- [platform/shared/shared_auth/pubspec.yaml](file://platform/shared/shared_auth/pubspec.yaml)
- [platform/shared/shared_db/pubspec.yaml](file://platform/shared/shared_db/pubspec.yaml)
- [platform/shared/shared_ui/pubspec.yaml](file://platform/shared/shared_ui/pubspec.yaml)
- [platform/server/requirements.txt](file://platform/server/requirements.txt)
- [scripts/check_all.ps1](file://scripts/check_all.ps1)
- [scripts/run_windows.ps1](file://scripts/run_windows.ps1)
- [scripts/start_server.ps1](file://scripts/start_server.ps1)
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
This document explains the build system configuration for Pixel Listen, a monorepo that combines:
- A Flutter shell application that hosts multiple plugins
- Three feature plugins (English Listening, English Songs, Flashcards)
- Shared packages for authentication, database, and UI
- A FastAPI backend with SQLite and AI integrations

The goal is to help developers understand how the project is structured, how dependencies are declared, and how to run, analyze, test, and extend the build system safely.

## Project Structure
Pixel Listen uses a monorepo layout under platform/:
- shell: Flutter app entry point and plugin host
- plugins: Feature packages (english_listening, english_songs, flashcards)
- shared: Cross-cutting packages (shared_auth, shared_db, shared_ui)
- server: Python FastAPI backend
- scripts: PowerShell automation for development workflows

```mermaid
graph TB
subgraph "Flutter Monorepo"
Shell["shell<br/>Host App"]
Plugins["plugins<br/>Feature Packages"]
Shared["shared<br/>Cross-cutting Packages"]
end
subgraph "Backend"
Server["server<br/>FastAPI + SQLAlchemy + SQLite"]
end
Shell --> Plugins
Shell --> Shared
Plugins --> Shared
Server --> |"HTTP API"| Shell
```

**Diagram sources**
- [README.md:7-23](file://README.md#L7-L23)
- [DEVELOPMENT_DOCS.md:51-113](file://DEVELOPMENT_DOCS.md#L51-L113)

**Section sources**
- [README.md:7-23](file://README.md#L7-L23)
- [DEVELOPMENT_DOCS.md:51-113](file://DEVELOPMENT_DOCS.md#L51-L113)

## Core Components
This section documents the key build-related components:
- Flutter SDK and environment constraints
- Package dependency declarations (pubspec.yaml)
- Backend dependency management (requirements.txt)
- Development automation scripts

Key responsibilities:
- Enforce consistent Dart/Flutter SDK versions across packages
- Centralize shared dependencies to reduce duplication
- Provide one-click commands for analysis, testing, and running targets
- Standardize backend environment setup

**Section sources**
- [platform/shell/pubspec.yaml:1-37](file://platform/shell/pubspec.yaml#L1-L37)
- [platform/plugins/english_listening/pubspec.yaml:1-38](file://platform/plugins/english_listening/pubspec.yaml#L1-L38)
- [platform/plugins/english_songs/pubspec.yaml:1-35](file://platform/plugins/english_songs/pubspec.yaml#L1-L35)
- [platform/plugins/flashcards/pubspec.yaml:1-30](file://platform/plugins/flashcards/pubspec.yaml#L1-L30)
- [platform/shared/shared_auth/pubspec.yaml:1-22](file://platform/shared/shared_auth/pubspec.yaml#L1-L22)
- [platform/shared/shared_db/pubspec.yaml:1-28](file://platform/shared/shared_db/pubspec.yaml#L1-L28)
- [platform/shared/shared_ui/pubspec.yaml:1-55](file://platform/shared/shared_ui/pubspec.yaml#L1-L55)
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)
- [scripts/run_windows.ps1:1-6](file://scripts/run_windows.ps1#L1-L6)
- [scripts/start_server.ps1:1-12](file://scripts/start_server.ps1#L1-L12)

## Architecture Overview
The build architecture ties together:
- Flutter package manager (pub) for dependency resolution and asset bundling
- Dart analyzer and Flutter test runner for quality and correctness
- Python virtual environment and uvicorn for backend execution
- PowerShell scripts orchestrating common tasks

```mermaid
flowchart TD
Dev["Developer"] --> Scripts["PowerShell Scripts"]
Scripts --> |check_all.ps1| PubGet["flutter pub get"]
Scripts --> |check_all.ps1| Analyze["dart analyze"]
Scripts --> |check_all.ps1| Test["flutter test"]
Scripts --> |run_windows.ps1| RunWin["flutter run -d windows"]
Scripts --> |start_server.ps1| VenvCheck["Check .venv"]
VenvCheck --> Uvicorn["uvicorn main:app"]
RunWin --> ShellApp["Shell App (Flutter)"]
ShellApp --> Plugins["Plugins"]
ShellApp --> Shared["Shared Packages"]
ShellApp --> |"HTTP"| Server["FastAPI Backend"]
```

**Diagram sources**
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)
- [scripts/run_windows.ps1:1-6](file://scripts/run_windows.ps1#L1-L6)
- [scripts/start_server.ps1:1-12](file://scripts/start_server.ps1#L1-L12)
- [platform/shell/pubspec.yaml:1-37](file://platform/shell/pubspec.yaml#L1-L37)
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

## Detailed Component Analysis

### Flutter Environment and SDK Constraints
All Flutter packages declare an SDK constraint to ensure compatibility:
- SDK: ^3.13.0
- Flutter: >=1.17.0 (where specified)

This prevents accidental upgrades to incompatible toolchains and keeps builds reproducible.

**Section sources**
- [platform/shell/pubspec.yaml:6-8](file://platform/shell/pubspec.yaml#L6-L8)
- [platform/plugins/english_listening/pubspec.yaml:6-8](file://platform/plugins/english_listening/pubspec.yaml#L6-L8)
- [platform/plugins/english_songs/pubspec.yaml:6-8](file://platform/plugins/english_songs/pubspec.yaml#L6-L8)
- [platform/plugins/flashcards/pubspec.yaml:6-8](file://platform/plugins/flashcards/pubspec.yaml#L6-L8)
- [platform/shared/shared_auth/pubspec.yaml:6-8](file://platform/shared/shared_auth/pubspec.yaml#L6-L8)
- [platform/shared/shared_db/pubspec.yaml:6-8](file://platform/shared/shared_db/pubspec.yaml#L6-L8)
- [platform/shared/shared_ui/pubspec.yaml:6-8](file://platform/shared/shared_ui/pubspec.yaml#L6-L8)

### Shell Application Dependencies
The shell aggregates all plugins and shared packages via path dependencies. It also includes runtime features like media playback, routing, notifications, and preferences.

Highlights:
- Hosts plugins: english_listening, flashcards, english_songs
- Integrates shared packages: shared_ui, shared_auth, shared_db
- Uses go_router for navigation and flutter_riverpod for state management
- Declares dev_dependencies for linting and tests

```mermaid
graph LR
Shell["shell/pubspec.yaml"] --> SharedUI["shared_ui"]
Shell --> SharedAuth["shared_auth"]
Shell --> SharedDB["shared_db"]
Shell --> PluginEL["english_listening"]
Shell --> PluginFC["flashcards"]
Shell --> PluginES["english_songs"]
```

**Diagram sources**
- [platform/shell/pubspec.yaml:9-28](file://platform/shell/pubspec.yaml#L9-L28)

**Section sources**
- [platform/shell/pubspec.yaml:1-37](file://platform/shell/pubspec.yaml#L1-L37)

### Plugin Dependencies

#### English Listening Plugin
- Media playback via media_kit and media_kit_video
- Local storage via drift
- File selection via file_picker
- Assets: CEFR vocabulary and collocations JSON files
- Shared packages integration

```mermaid
graph LR
EL["english_listening/pubspec.yaml"] --> SharedUI
EL --> SharedAuth
EL --> SharedDB
EL --> MediaKit["media_kit / media_kit_video"]
EL --> Drift["drift"]
EL --> Assets["assets/*.json"]
```

**Diagram sources**
- [platform/plugins/english_listening/pubspec.yaml:10-33](file://platform/plugins/english_listening/pubspec.yaml#L10-L33)

**Section sources**
- [platform/plugins/english_listening/pubspec.yaml:1-38](file://platform/plugins/english_listening/pubspec.yaml#L1-L38)

#### English Songs Plugin
- Audio playback via just_audio and just_audio_windows
- Recording support via record
- Local storage via sqflite
- Shared packages integration

```mermaid
graph LR
ES["english_songs/pubspec.yaml"] --> JustAudio["just_audio / just_audio_windows"]
ES --> Record["record"]
ES --> Sqflite["sqflite"]
ES --> SharedUI
ES --> SharedAuth
ES --> SharedDB
```

**Diagram sources**
- [platform/plugins/english_songs/pubspec.yaml:10-28](file://platform/plugins/english_songs/pubspec.yaml#L10-L28)

**Section sources**
- [platform/plugins/english_songs/pubspec.yaml:1-35](file://platform/plugins/english_songs/pubspec.yaml#L1-L35)

#### Flashcards Plugin
- Local storage via drift
- Notifications via flutter_local_notifications
- Timezone handling via timezone
- Shared packages integration

```mermaid
graph LR
FC["flashcards/pubspec.yaml"] --> Drift
FC --> Notifications["flutter_local_notifications"]
FC --> Timezone["timezone"]
FC --> SharedUI
FC --> SharedAuth
FC --> SharedDB
```

**Diagram sources**
- [platform/plugins/flashcards/pubspec.yaml:10-25](file://platform/plugins/flashcards/pubspec.yaml#L10-L25)

**Section sources**
- [platform/plugins/flashcards/pubspec.yaml:1-30](file://platform/plugins/flashcards/pubspec.yaml#L1-L30)

### Shared Packages

#### shared_auth
- Provides unified authentication service and token interception
- Depends on dio for HTTP requests and shared_preferences for local storage
- Reuses shared_ui for consistent styling

```mermaid
graph LR
SA["shared_auth/pubspec.yaml"] --> Dio["dio"]
SA --> Pref["shared_preferences"]
SA --> SharedUI
```

**Diagram sources**
- [platform/shared/shared_auth/pubspec.yaml:10-17](file://platform/shared/shared_auth/pubspec.yaml#L10-L17)

**Section sources**
- [platform/shared/shared_auth/pubspec.yaml:1-22](file://platform/shared/shared_auth/pubspec.yaml#L1-L22)

#### shared_db
- Unified data layer using drift and sqlite3
- Path utilities via path_provider and path
- Depends on shared_auth and shared_ui

```mermaid
graph LR
SD["shared_db/pubspec.yaml"] --> Drift
SD --> Sqlite3["sqlite3"]
SD --> PathProv["path_provider"]
SD --> PathLib["path"]
SD --> SharedAuth
SD --> SharedUI
```

**Diagram sources**
- [platform/shared/shared_db/pubspec.yaml:10-21](file://platform/shared/shared_db/pubspec.yaml#L10-L21)

**Section sources**
- [platform/shared/shared_db/pubspec.yaml:1-28](file://platform/shared/shared_db/pubspec.yaml#L1-L28)

#### shared_ui
- Minimal Flutter package template for shared UI assets and styles
- No runtime dependencies beyond Flutter SDK

**Section sources**
- [platform/shared/shared_ui/pubspec.yaml:1-55](file://platform/shared/shared_ui/pubspec.yaml#L1-L55)

### Backend Dependencies
The backend uses FastAPI with async SQLAlchemy and SQLite, JWT-based auth, Pydantic models, and tools for video processing and external API calls.

```mermaid
graph TB
Req["requirements.txt"] --> FastAPI["fastapi"]
Req --> Uvicorn["uvicorn[standard]"]
Req --> SQLAlchemy["sqlalchemy[asyncio]"]
Req --> AioSQLite["aiosqlite"]
Req --> Jose["python-jose[cryptography]"]
Req --> Passlib["passlib[bcrypt]"]
Req --> Pydantic["pydantic[email]"]
Req --> Settings["pydantic-settings"]
Req --> Multipart["python-multipart"]
Req --> HTTPX["httpx"]
Req --> DotEnv["python-dotenv"]
Req --> YtDlp["yt-dlp>=2024.0.0"]
Req --> CurlCffi["curl-cffi>=0.7.0"]
```

**Diagram sources**
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

**Section sources**
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

### Development Automation Scripts

#### check_all.ps1
- Iterates over shell and three plugins
- Runs flutter pub get, dart analyze, and flutter test for each
- Exits non-zero if any step fails

```mermaid
flowchart TD
Start(["Start"]) --> ForEach["For each package"]
ForEach --> PubGet["flutter pub get"]
PubGet --> Analyze["dart analyze"]
Analyze --> Test["flutter test"]
Test --> Next{"More packages?"}
Next --> |Yes| ForEach
Next --> |No| End(["Exit 0"])
```

**Diagram sources**
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)

**Section sources**
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)

#### run_windows.ps1
- Changes to the shell directory
- Launches Flutter Windows target

**Section sources**
- [scripts/run_windows.ps1:1-6](file://scripts/run_windows.ps1#L1-L6)

#### start_server.ps1
- Validates virtual environment existence
- Starts uvicorn on 0.0.0.0:8000

**Section sources**
- [scripts/start_server.ps1:1-12](file://scripts/start_server.ps1#L1-L12)

## Dependency Analysis
This section maps direct and transitive relationships among packages and the backend.

```mermaid
graph TB
Shell["shell"] --> EL["english_listening"]
Shell --> ES["english_songs"]
Shell --> FC["flashcards"]
EL --> SharedUI["shared_ui"]
EL --> SharedAuth["shared_auth"]
EL --> SharedDB["shared_db"]
ES --> SharedUI
ES --> SharedAuth
ES --> SharedDB
FC --> SharedUI
FC --> SharedAuth
FC --> SharedDB
SharedDB --> SharedAuth
SharedAuth --> SharedUI
```

**Diagram sources**
- [platform/shell/pubspec.yaml:9-28](file://platform/shell/pubspec.yaml#L9-L28)
- [platform/plugins/english_listening/pubspec.yaml:21-26](file://platform/plugins/english_listening/pubspec.yaml#L21-L26)
- [platform/plugins/english_songs/pubspec.yaml:23-28](file://platform/plugins/english_songs/pubspec.yaml#L23-L28)
- [platform/plugins/flashcards/pubspec.yaml:18-23](file://platform/plugins/flashcards/pubspec.yaml#L18-L23)
- [platform/shared/shared_db/pubspec.yaml:18-21](file://platform/shared/shared_db/pubspec.yaml#L18-L21)
- [platform/shared/shared_auth/pubspec.yaml:16-17](file://platform/shared/shared_auth/pubspec.yaml#L16-L17)

**Section sources**
- [platform/shell/pubspec.yaml:9-28](file://platform/shell/pubspec.yaml#L9-L28)
- [platform/plugins/english_listening/pubspec.yaml:21-26](file://platform/plugins/english_listening/pubspec.yaml#L21-L26)
- [platform/plugins/english_songs/pubspec.yaml:23-28](file://platform/plugins/english_songs/pubspec.yaml#L23-L28)
- [platform/plugins/flashcards/pubspec.yaml:18-23](file://platform/plugins/flashcards/pubspec.yaml#L18-L23)
- [platform/shared/shared_db/pubspec.yaml:18-21](file://platform/shared/shared_db/pubspec.yaml#L18-L21)
- [platform/shared/shared_auth/pubspec.yaml:16-17](file://platform/shared/shared_auth/pubspec.yaml#L16-L17)

## Performance Considerations
- Keep Flutter SDK and package versions pinned to avoid unexpected rebuilds or performance regressions.
- Prefer path dependencies for internal packages to minimize resolution overhead during development.
- Use shared packages to consolidate common logic and reduce code duplication across plugins.
- Ensure backend dependencies are installed in a virtual environment to avoid global conflicts and speed up installation.

## Troubleshooting Guide
Common issues and resolutions:
- Missing virtual environment for backend:
  - Symptom: start_server.ps1 cannot find .venv\Scripts\python.exe
  - Resolution: Create and populate the virtual environment as instructed by the script message
- Flutter toolchain not configured:
  - Symptom: flutter doctor reports missing Windows toolchain or VS Build Tools
  - Resolution: Install required components per README instructions
- Package resolution failures:
  - Symptom: flutter pub get fails in a plugin or shell
  - Resolution: Verify SDK constraints and path dependencies; re-run check_all.ps1 to isolate failing packages
- Analyzer or test failures:
  - Symptom: check_all.ps1 reports failures for analyze or test
  - Resolution: Fix reported issues in the failing package; rerun the script

**Section sources**
- [scripts/start_server.ps1:6-10](file://scripts/start_server.ps1#L6-L10)
- [scripts/check_all.ps1:14-27](file://scripts/check_all.ps1#L14-L27)
- [README.md:25-56](file://README.md#L25-L56)

## Conclusion
Pixel Listen’s build system is a cohesive monorepo setup that standardizes Flutter and Python environments, centralizes shared dependencies, and provides automation for analysis, testing, and launching targets. By following the documented structure and scripts, developers can reliably build, test, and extend the platform while maintaining consistency across plugins and shared services.