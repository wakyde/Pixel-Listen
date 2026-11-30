# English Listening Plugin

<cite>
**Referenced Files in This Document**
- [pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
- [plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
- [import_screen.dart](file://platform/plugins/english_listening/lib/screens/import_screen.dart)
- [player_screen.dart](file://platform/plugins/english_listening/lib/screens/player_screen.dart)
- [subtitle.dart](file://platform/plugins/english_listening/lib/models/subtitle.dart)
- [dictation_session.dart](file://platform/plugins/english_listening/lib/models/dictation_session.dart)
- [player_provider.dart](file://platform/plugins/english_listening/lib/providers/player_provider.dart)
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
This document describes the English Listening plugin, a Flutter-based learning tool that supports synchronized video playback with subtitles, AB looping, vocabulary and collocation detection, flashcard integration, dictation practice, and optional AI-assisted analysis. It integrates with shared platform services for authentication, database, and UI theming, and can run as an embedded plugin or standalone app.

## Project Structure
The plugin is organized by feature layers:
- Entry points: plugin registration and standalone app bootstrap
- Screens: import workflow and player experience
- Models: data structures for subtitles, dictation sessions, and player state
- Providers: Riverpod state management for player and related features
- Services: media handling, subtitle parsing, AI/TTS, caching, and scanning utilities
- Widgets: reusable UI components for player controls and panels

```mermaid
graph TB
subgraph "Plugin Entry"
P["plugin.dart"]
S["standalone.dart"]
end
subgraph "Screens"
I["screens/import_screen.dart"]
PL["screens/player_screen.dart"]
end
subgraph "Models"
M1["models/subtitle.dart"]
M2["models/dictation_session.dart"]
end
subgraph "Providers"
PR["providers/player_provider.dart"]
end
P --> I
S --> PL
I --> PL
PL --> PR
PL --> M1
PL --> M2
```

**Diagram sources**
- [plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)
- [import_screen.dart:25-30](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L25-L30)
- [player_screen.dart:39-57](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L39-L57)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [dictation_session.dart:43-106](file://platform/plugins/english_listening/lib/models/dictation_session.dart#L43-L106)
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)

**Section sources**
- [pubspec.yaml:1-38](file://platform/plugins/english_listening/pubspec.yaml#L1-L38)
- [plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)

## Core Components
- Plugin Registration: Declares plugin identity, route, icon, and page builder to integrate with the host shell.
- Standalone App Bootstrap: Initializes media engine, auth, database, and runs the player screen.
- Import Screen: Handles local file selection, online URL parsing/download, history, and navigation to the player.
- Player Screen: Orchestrates playback, subtitles, AB loop, silent skip, vocabulary/collocation detection, favorites, flashcards, and dictation flows.
- Player Provider: Centralized state for position, duration, looping, active cue index, and display modes.
- Data Models: Subtitle cues with CEFR and collocation tokens; dictation session tracking and summaries.

**Section sources**
- [plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)
- [import_screen.dart:25-30](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L25-L30)
- [player_screen.dart:39-57](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L39-L57)
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [dictation_session.dart:43-106](file://platform/plugins/english_listening/lib/models/dictation_session.dart#L43-L106)

## Architecture Overview
High-level flow from user action to playback and learning features:

```mermaid
sequenceDiagram
participant User as "User"
participant Shell as "Host Shell"
participant Plugin as "EnglishListeningPlugin"
participant Import as "ImportScreen"
participant Player as "PlayerScreen"
participant Provider as "PlayerProvider"
participant Media as "Media Engine"
User->>Shell : Open plugin
Shell->>Plugin : Resolve route and pageBuilder
Plugin-->>Shell : Return ImportScreen widget
User->>Import : Pick local file or paste URL
Import->>Import : Parse URL / Download (optional)
Import->>Player : Navigate with mediaPath + subtitles
Player->>Media : Initialize controller and play
Media-->>Player : Playback events
Player->>Provider : Update position, loops, cues
Provider-->>Player : State updates
Player-->>User : Subtitles, panels, controls
```

**Diagram sources**
- [plugin.dart:15-22](file://platform/plugins/english_listening/lib/plugin.dart#L15-L22)
- [import_screen.dart:50-99](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L50-L99)
- [player_screen.dart:124-133](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L124-L133)
- [player_provider.dart:33-37](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L33-L37)

## Detailed Component Analysis

### Plugin Registration and Standalone Entry
- Plugin Registration: Provides id, name, description, icon, route path, and page builder returning the import screen.
- Standalone Entry: Ensures Flutter and media engine initialization, configures auth and database, then launches the player screen with theme settings.

```mermaid
flowchart TD
Start(["App Start"]) --> InitMedia["Initialize Media Engine"]
InitMedia --> InitAuth["Initialize Auth Service"]
InitAuth --> InitDB["Initialize Database"]
InitDB --> RunApp["Run MaterialApp with PlayerScreen"]
```

**Diagram sources**
- [standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)

**Section sources**
- [plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)

### Import Workflow
Key responsibilities:
- Local file picking and folder scanning
- Online URL parsing and download with progress streaming
- Saving media records and navigating to the player
- Handling blob URLs and IndexedDB restoration on web

```mermaid
flowchart TD
A["User Action"] --> B{"Local File or URL?"}
B --> |Local| C["Pick Media"]
C --> D["Scan Folder"]
D --> E["Save Record (if category exists)"]
E --> F["Navigate to Player"]
B --> |URL| G["Parse URL"]
G --> H["Start Download with Progress Stream"]
H --> I{"Download Complete?"}
I --> |Yes| J["Fetch Subtitles (merge bilingual if needed)"]
J --> K["Save Record with stream URL + subtitles"]
K --> F
I --> |No| L["Show Error / Retry"]
```

**Diagram sources**
- [import_screen.dart:50-99](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L50-L99)
- [import_screen.dart:170-256](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L170-L256)
- [import_screen.dart:266-341](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L266-L341)

**Section sources**
- [import_screen.dart:50-99](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L50-L99)
- [import_screen.dart:170-256](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L170-L256)
- [import_screen.dart:266-341](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L266-L341)

### Player Screen Orchestration
Responsibilities:
- Initialize media controller and subtitle sources (local, imported, or AI-generated)
- Track playback position and update provider state
- Manage AB looping and silent-skip behavior
- Detect CEFR levels and collocations; show vocabulary and collocation panels
- Integrate favorites and flashcards; support dictation and AI translation

```mermaid
classDiagram
class PlayerScreen {
+initState()
+dispose()
+_initAll()
+_onVideoUpdate()
+_handlePlayPause()
+_handleSeek()
+_detectCefr(cues)
+_detectCollocations()
+_switchToSource(source)
+_importSubtitle()
+_translateCurrentCue()
}
class PlayerProvider {
+loadSubtitles(cues)
+updatePosition(position)
+play()
+pause()
+setLoopStart(pos)
+setLoopEnd(pos)
+toggleLoop()
+clearLoop()
+toggleSkipSilent()
}
class SubtitleCue {
+id
+start
+end
+text
+nativeTranslation
+cefrTokens
+collocationTokens
+memorizationMeta
}
PlayerScreen --> PlayerProvider : "updates state"
PlayerScreen --> SubtitleCue : "creates/enriches"
```

**Diagram sources**
- [player_screen.dart:84-179](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L84-L179)
- [player_screen.dart:347-419](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L347-L419)
- [player_screen.dart:421-456](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L421-L456)
- [player_screen.dart:674-717](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L674-L717)
- [player_provider.dart:16-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L16-L107)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)

**Section sources**
- [player_screen.dart:84-179](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L84-L179)
- [player_screen.dart:347-419](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L347-L419)
- [player_screen.dart:421-456](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L421-L456)
- [player_screen.dart:674-717](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L674-L717)
- [player_provider.dart:16-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L16-L107)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)

### Player State Management
The player provider centralizes playback state:
- Position and duration updates
- Active cue index computation based on current position
- Loop start/end and toggle behavior
- Silent-skip toggle

```mermaid
stateDiagram-v2
[*] --> Idle
Idle --> Loading : "setLoading()"
Loading --> Playing : "play()"
Playing --> Paused : "pause()"
Paused --> Playing : "play()"
Playing --> Error : "setError()"
Error --> Idle : "reset"
```

**Diagram sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)

**Section sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)

### Data Models
- SubtitleCue: Represents a timed subtitle with optional CEFR and collocation tokens and memorization metadata.
- DictationSessionTracker: Tracks attempts per cue, computes summaries including first-attempt accuracy and retry counts.

```mermaid
classDiagram
class SubtitleCue {
+string id
+Duration start
+Duration end
+string text
+string? nativeTranslation
+CefrToken[]? cefrTokens
+CollocationToken[]? collocationTokens
+MemorizationMeta? memorizationMeta
}
class DictationSessionTracker {
+record(cueId, expected, typed, accuracy, isCorrect, recordedAt)
+attemptsFor(cueId) DictationAttempt[]
+summarize(totalCues) DictationSessionSummary
+reset()
}
class DictationAttempt {
+string cueId
+string expected
+string typed
+double accuracy
+bool isCorrect
+int attemptNumber
+DateTime recordedAt
+bool isFirstAttempt
}
class DictationSessionSummary {
+int totalCues
+int attemptedCues
+int unattemptedCues
+int firstAttemptCorrect
+int retryCount
+double? averageFirstAttemptAccuracy
}
DictationSessionTracker --> DictationAttempt : "stores"
DictationSessionTracker --> DictationSessionSummary : "produces"
```

**Diagram sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [dictation_session.dart:1-106](file://platform/plugins/english_listening/lib/models/dictation_session.dart#L1-L106)

**Section sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [dictation_session.dart:1-106](file://platform/plugins/english_listening/lib/models/dictation_session.dart#L1-L106)

## Dependency Analysis
External dependencies and their roles:
- flutter_riverpod: Reactive state management for player and other stores
- media_kit and media_kit_video: Cross-platform media playback
- go_router: Navigation between screens
- drift: Local database persistence
- shared_ui, shared_auth, shared_db: Shared platform capabilities
- http: Network requests for AI and video services

```mermaid
graph LR
EL["english_listening"] --> FR["flutter_riverpod"]
EL --> MK["media_kit / media_kit_video"]
EL --> GR["go_router"]
EL --> DR["drift"]
EL --> SU["shared_ui"]
EL --> SA["shared_auth"]
EL --> SD["shared_db"]
EL --> HTTP["http"]
```

**Diagram sources**
- [pubspec.yaml:10-27](file://platform/plugins/english_listening/pubspec.yaml#L10-L27)

**Section sources**
- [pubspec.yaml:10-27](file://platform/plugins/english_listening/pubspec.yaml#L10-L27)

## Performance Considerations
- Position updates: The provider uses a periodic timer to poll position; ensure timers are canceled on dispose to avoid leaks.
- Subtitle processing: CEFR and collocation detection run over all cues; consider lazy or incremental detection for large files.
- Silent skip: Uses a short timer to debounce movement checks; tune thresholds to balance responsiveness and CPU usage.
- AB loop: Enforces boundary checks before seeking; keep lead time reasonable to avoid oscillation near loop edges.
- History saving: Periodic save interval should be balanced against write frequency to storage.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Playback errors: The player sets error state via provider; verify media source validity and network connectivity.
- Subtitle parsing failures: Ensure correct extension and format; check parser outputs and fallbacks.
- Online download failures: Inspect progress stream errors and status messages; confirm server availability and token validity.
- Blob URL restoration on web: If media path is a blob URL, ensure IndexedDB contains the resource or re-import the file.

**Section sources**
- [player_screen.dart:135-137](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L135-L137)
- [import_screen.dart:140-149](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L140-L149)
- [import_screen.dart:213-256](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L213-L256)

## Conclusion
The English Listening plugin provides a comprehensive learning environment around video playback and subtitles, integrating vocabulary and collocation detection, flashcards, dictation, and optional AI assistance. Its modular structure separates concerns across screens, providers, models, and services, enabling maintainability and extensibility while leveraging shared platform capabilities.