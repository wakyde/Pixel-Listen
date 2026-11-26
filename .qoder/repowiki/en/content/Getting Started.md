# Getting Started

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [platform/server/main.py](file://platform/server/main.py)
- [platform/server/config.py](file://platform/server/config.py)
- [platform/server/requirements.txt](file://platform/server/requirements.txt)
- [platform/shell/pubspec.yaml](file://platform/shell/pubspec.yaml)
- [platform/plugins/english_listening/pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/plugins/english_listening/lib/standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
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
Pixel Listen is a pixel-art styled language listening practice tool designed for immersive English learning. It supports importing media files, synchronizing subtitles, looping segments (AB loop), adjusting playback speed, saving favorites, typing and shadowing modes, Anki export, and AI-powered features such as transcription, translation, grammar analysis, and flashcard generation.

Key capabilities:
- Media import: MP4, MKV, MP3
- Subtitles: SRT/VTT import, AI transcription, visibility toggle, translation, grammar analysis
- AB Loop: persistent segment history
- Playback Speed: 0.5x to 2x
- Favorites: words, collocations, phrases, sentences
- Typing Mode: type along with audio
- Shadowing Mode: record voice for pronunciation practice
- Anki Export: custom and AI-recommended decks with embedded audio clips

AI features require an OpenAI API key in Settings to enable Whisper transcription, subtitle translation, grammar analysis, and AI Anki card generation.

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)

## Project Structure
The repository includes:
- Frontend shell app (Flutter): platform/shell
- Feature plugin (English Listening): platform/plugins/english_listening
- Backend server (FastAPI): platform/server
- Shared packages: platform/shared

```mermaid
graph TB
subgraph "Frontend"
Shell["Shell App<br/>platform/shell"]
Plugin["English Listening Plugin<br/>platform/plugins/english_listening"]
end
subgraph "Backend"
Server["FastAPI Server<br/>platform/server"]
end
subgraph "Shared"
SharedUI["shared_ui"]
SharedAuth["shared_auth"]
SharedDB["shared_db"]
end
Shell --> Plugin
Shell --> SharedUI
Shell --> SharedAuth
Shell --> SharedDB
Plugin --> SharedUI
Plugin --> SharedAuth
Plugin --> SharedDB
Shell --> Server
Plugin --> Server
```

**Diagram sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/plugins/english_listening/pubspec.yaml:1-36](file://platform/plugins/english_listening/pubspec.yaml#L1-L36)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)

**Section sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/plugins/english_listening/pubspec.yaml:1-36](file://platform/plugins/english_listening/pubspec.yaml#L1-L36)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)

## Core Components
- Flutter Shell App: entry point, routing, theme, and integration of plugins and shared services.
- English Listening Plugin: core player, import flow, subtitles, AB loop, favorites, typing, and AI panels.
- FastAPI Server: REST endpoints for authentication, media, video, AI, favorites, flashcards, sync, and Anki import.

Quick start summary:
- Install Flutter SDK and dependencies for the shell and plugin.
- Set up Python environment and install backend dependencies.
- Start the FastAPI server.
- Run the Flutter shell app and navigate to Import and Player screens.

**Section sources**
- [platform/shell/lib/main.dart:1-20](file://platform/shell/lib/main.dart#L1-L20)
- [platform/shell/lib/app.dart:1-128](file://platform/shell/lib/app.dart#L1-L128)
- [platform/plugins/english_listening/lib/standalone.dart:1-24](file://platform/plugins/english_listening/lib/standalone.dart#L1-L24)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)

## Architecture Overview
High-level architecture:
- The Flutter shell initializes shared auth and database, then runs the app with GoRouter-based navigation.
- The English Listening plugin provides the main user flows (import, player, settings, favorites, typing).
- The FastAPI server exposes APIs for authentication, media/video handling, AI features, favorites, flashcards, sync, and Anki import.

```mermaid
sequenceDiagram
participant User as "User"
participant Flutter as "Flutter Shell App"
participant Plugin as "English Listening Plugin"
participant Server as "FastAPI Server"
User->>Flutter : Launch app
Flutter->>Flutter : Initialize AuthService and Database
Flutter->>Plugin : Navigate to Import/Player
Plugin->>Server : Request media/subtitles/AI
Server-->>Plugin : JSON responses
Plugin-->>User : Display media, subtitles, controls
```

**Diagram sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)

**Section sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/server/main.py:10-37](file://platform/server/main.py#L10-L37)

## Detailed Component Analysis

### Installation and Setup

#### Prerequisites
- Flutter SDK installed and available in PATH.
- Dart SDK compatible with the project’s constraints.
- Python 3.x environment with pip.

#### Backend (FastAPI Server)
1. Create a virtual environment in platform/server.
2. Install dependencies from requirements.txt.
3. Configure environment variables via .env if needed (see config).
4. Start the server using uvicorn on the default port.

Notes:
- CORS is enabled for all origins in development.
- Health check endpoint is available at /api/health.

**Section sources**
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)
- [platform/server/main.py:22-28](file://platform/server/main.py#L22-L28)
- [platform/server/main.py:40-42](file://platform/server/main.py#L40-L42)

#### Frontend (Flutter Shell App)
1. Ensure Flutter SDK is installed and devices are configured.
2. In platform/shell, run dependency resolution.
3. Run the shell app on your preferred target (desktop/mobile/web).

Notes:
- The shell depends on shared_ui, shared_auth, shared_db, and the english_listening plugin.
- The plugin depends on video_player, file_picker, go_router, drift, shared_preferences, http, and shared packages.

**Section sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/plugins/english_listening/pubspec.yaml:1-36](file://platform/plugins/english_listening/pubspec.yaml#L1-L36)

### Quick Start Tutorial

#### Step-by-step
1. Start the backend server.
2. Launch the Flutter shell app.
3. Import media:
   - Use the Import screen to select MP4/MKV/MP3 files.
   - Optionally import SRT/VTT subtitles or generate them via AI transcription.
4. Play with subtitles:
   - Toggle subtitle visibility.
   - Translate or analyze grammar using AI features (requires API keys in Settings).
5. Use AB Loop:
   - Set A and B points to repeat a segment.
   - History persists across sessions.
6. Explore other features:
   - Adjust playback speed (0.5x–2x).
   - Save favorites (words, collocations, phrases, sentences).
   - Try Typing Mode and Shadowing Mode.
   - Export to Anki with embedded audio clips.

**Section sources**
- [README.md:5-14](file://README.md#L5-L14)
- [platform/shell/lib/app.dart:32-50](file://platform/shell/lib/app.dart#L32-L50)

### Development Environment Setup

#### Running the Flutter Shell App
- Entry point initializes shared auth and database, then runs the shell app with ProviderScope and GoRouter.
- Routes include Home, Login, Import, Player, Settings, Typing, Favorites, Anki Import, and Song Player.

```mermaid
flowchart TD
Start(["App Start"]) --> Init["Initialize AuthService and Database"]
Init --> Router["Configure GoRouter routes"]
Router --> Import["Import Screen"]
Router --> Player["Player Screen"]
Router --> Settings["Settings Screen"]
Router --> Typing["Typing Screen"]
Router --> Favorites["Favorites Screen"]
Router --> Anki["Anki Import Screen"]
Router --> Songs["Song Player Screen"]
```

**Diagram sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)

**Section sources**
- [platform/shell/lib/main.dart:8-19](file://platform/shell/lib/main.dart#L8-L19)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)

#### Running the English Listening Plugin Standalone
- The plugin can be launched standalone to test the player UI and features independently.

**Section sources**
- [platform/plugins/english_listening/lib/standalone.dart:8-23](file://platform/plugins/english_listening/lib/standalone.dart#L8-L23)

### Initial Configuration Steps
- Backend configuration:
  - JWT secret key, token expiration, database URL, Ollama base URL/model, Gemini/DeepSeek/Groq API keys.
  - Environment variables loaded from .env.
- Frontend configuration:
  - Ensure network access to the backend server.
  - Provide OpenAI API key in Settings for AI features.

**Section sources**
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [README.md:25-31](file://README.md#L25-L31)

## Dependency Analysis

```mermaid
graph LR
Shell["Shell App"] --> SharedUI["shared_ui"]
Shell --> SharedAuth["shared_auth"]
Shell --> SharedDB["shared_db"]
Shell --> PluginEL["english_listening"]
PluginEL --> SharedUI
PluginEL --> SharedAuth
PluginEL --> SharedDB
Shell --> Server["FastAPI Server"]
PluginEL --> Server
```

**Diagram sources**
- [platform/shell/pubspec.yaml:16-27](file://platform/shell/pubspec.yaml#L16-L27)
- [platform/plugins/english_listening/pubspec.yaml:19-25](file://platform/plugins/english_listening/pubspec.yaml#L19-L25)
- [platform/server/main.py:30-37](file://platform/server/main.py#L30-L37)

**Section sources**
- [platform/shell/pubspec.yaml:16-27](file://platform/shell/pubspec.yaml#L16-L27)
- [platform/plugins/english_listening/pubspec.yaml:19-25](file://platform/plugins/english_listening/pubspec.yaml#L19-L25)
- [platform/server/main.py:30-37](file://platform/server/main.py#L30-L37)

## Performance Considerations
- Prefer local media storage and efficient subtitle parsing to reduce latency.
- Cache AI-generated content where appropriate to minimize repeated calls.
- Limit concurrent requests to AI providers to avoid rate limits.
- Optimize video playback by selecting appropriate codecs and resolutions.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide

Common issues and resolutions:
- Backend not reachable:
  - Verify the server is running and CORS allows your frontend origin.
  - Check health endpoint availability.
- Missing dependencies:
  - Ensure Python virtual environment has all packages from requirements.txt.
  - Ensure Flutter dependencies are resolved for both shell and plugin.
- AI features not working:
  - Confirm API keys are set in Settings (OpenAI) and any additional provider keys in backend config.
- Database initialization errors:
  - Verify database_url and file permissions for SQLite data.db.

**Section sources**
- [platform/server/main.py:22-28](file://platform/server/main.py#L22-L28)
- [platform/server/main.py:40-42](file://platform/server/main.py#L40-L42)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

## Conclusion
You now have the essentials to install, configure, and run Pixel Listen. Start by setting up the backend and frontend environments, then follow the quick start tutorial to import media, play with subtitles, use AB loop, and explore AI features. For deeper exploration, review the component diagrams and dependency maps to understand how the Flutter shell, English Listening plugin, and FastAPI server collaborate.

[No sources needed since this section summarizes without analyzing specific files]