# Data Flow Architecture

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [subtitle.dart](file://platform/plugins/english_listening/lib/models/subtitle.dart)
- [player_provider.dart](file://platform/plugins/english_listening/lib/providers/player_provider.dart)
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
- [auth.py](file://platform/server/routers/auth.py)
- [sync.py](file://platform/server/routers/sync.py)
- [flashcards.py](file://platform/server/routers/flashcards.py)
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
This document explains the complete data flow architecture for Pixel Listen, covering user interactions, reactive state management with Riverpod, local persistence via Drift ORM, and server-side synchronization. It details authentication flows, media subtitle processing, flashcard scheduling algorithms, caching strategies, offline-first patterns, data consistency, conflict resolution, and performance optimizations.

The application is a Flutter-based learning tool that supports media import, subtitles, AB looping, playback speed control, favorites, typing practice, shadowing, and Anki export. The tech stack includes Riverpod for state, Drift for local storage, and a FastAPI backend for authentication, sync, and flashcard operations.

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)

## Project Structure
Pixel Listen is organized into:
- Flutter plugins for features (e.g., english_listening, flashcards, english_songs)
- Shared libraries for database models and sync scaffolding
- A Python FastAPI server providing auth, sync, and flashcard APIs

```mermaid
graph TB
subgraph "Flutter Client"
UI["UI Screens"]
Providers["Riverpod Providers"]
Models["Data Models"]
LocalDB["Drift Database"]
end
subgraph "Server"
Auth["Auth Router"]
Sync["Sync Router"]
Flashcards["Flashcards Router"]
end
UI --> Providers
Providers --> Models
Providers --> LocalDB
Providers --> Auth
Providers --> Sync
Providers --> Flashcards
```

[No sources needed since this diagram shows conceptual workflow, not actual code structure]

## Core Components
- Reactive player state and subtitle synchronization using Riverpod
- Local schema and migrations using Drift ORM
- Server-side authentication and token management
- Incremental sync endpoints for client-server data alignment
- Flashcard scheduling algorithm on the server

Key responsibilities:
- PlayerNotifier manages playback state, loop boundaries, position updates, and active subtitle cue selection
- AppDatabase defines persistent tables and migration strategy
- Auth router handles registration, login, token refresh, and current user retrieval
- Sync router implements pull/push incremental synchronization
- Flashcards router implements CRUD and spaced repetition scheduling

**Section sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)
- [database.dart:9-174](file://platform/shared/shared_db/lib/database.dart#L9-L174)
- [auth.py:19-157](file://platform/server/routers/auth.py#L19-L157)
- [sync.py:18-146](file://platform/server/routers/sync.py#L18-L146)
- [flashcards.py:15-277](file://platform/server/routers/flashcards.py#L15-L277)

## Architecture Overview
The system follows an offline-first pattern:
- UI triggers actions
- Riverpod providers update reactive state
- Local Drift database persists changes immediately
- Background or on-demand sync pushes/pulls changes to the server
- Server enforces business rules (auth, scheduling, conflict handling)

```mermaid
sequenceDiagram
participant UI as "UI"
participant Provider as "Riverpod Provider"
participant DB as "Drift Database"
participant Auth as "Auth API"
participant Sync as "Sync API"
participant Cards as "Flashcards API"
UI->>Provider : User action (play, loop, favorite)
Provider->>DB : Persist change
Provider-->>UI : Reactive update
Provider->>Auth : Authenticate / refresh token
Provider->>Sync : Push local changes
Sync-->>Provider : Acknowledge + server generation
Provider->>Sync : Pull remote changes
Sync-->>Provider : Changes + server generation
Provider->>Cards : Review card / schedule next review
Cards-->>Provider : Updated interval/ease_factor
Provider->>DB : Update local flashcard state
```

**Diagram sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)
- [sync.py:60-146](file://platform/server/routers/sync.py#L60-L146)
- [flashcards.py:211-277](file://platform/server/routers/flashcards.py#L211-L277)

## Detailed Component Analysis

### Reactive Player State and Subtitle Synchronization
PlayerNotifier encapsulates playback state, loop configuration, and subtitle cue tracking. It:
- Loads subtitle cues and computes the active cue based on current position
- Updates position periodically and reflects state changes reactively
- Manages AB loop start/end with validation constraints
- Supports playback modes (play, pause, loading, error) and skip-silent toggle

```mermaid
classDiagram
class PlayerNotifier {
-Timer _positionTimer
-SubtitleCue[] _cues
+loadSubtitles(cues) void
+setDuration(duration) void
+startPositionTimer(onTick) void
+updatePosition(position) void
+play() void
+pause() void
+setLoading() void
+setError() void
+setLoopStart(position) void
+setLoopEnd(position) void
+toggleLoop() bool
+setLeadTime(leadTime) void
+clearLoop() void
+toggleSkipSilent() void
-_updateActiveCue() void
}
class PlayerStatus {
+state
+position
+duration
+isLooping
+loopStart
+loopEnd
+leadTime
+activeCueIndex
+skipSilent
+copyWith(...)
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
PlayerNotifier --> PlayerStatus : "manages"
PlayerNotifier --> SubtitleCue : "uses"
```

**Diagram sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [subtitle.dart:433-485](file://platform/plugins/english_listening/lib/models/subtitle.dart#L433-L485)

Processing logic for active cue selection:
```mermaid
flowchart TD
Start(["Update Position"]) --> CheckMounted{"Provider mounted?"}
CheckMounted --> |No| End(["Exit"])
CheckMounted --> |Yes| SetState["Set new position in state"]
SetState --> ComputeActive["Compute active cue index by scanning cues"]
ComputeActive --> ActiveChanged{"Active cue changed?"}
ActiveChanged --> |Yes| UpdateActive["Update activeCueIndex in state"]
ActiveChanged --> |No| End
UpdateActive --> End
```

**Diagram sources**
- [player_provider.dart:33-37](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L33-L37)
- [player_provider.dart:95-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L95-L107)

**Section sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [subtitle.dart:433-485](file://platform/plugins/english_listening/lib/models/subtitle.dart#L433-L485)

### Local Persistence with Drift ORM
AppDatabase defines core entities and migration strategy:
- Users, Favorites, Collocations, Flashcards, FlashcardReviews, SyncStatus, ListeningHistory, AiCache, MediaCategories, MediaRecords
- Migration adds indexes and columns across versions
- Provides initialization helper

```mermaid
erDiagram
USERS {
uuid id PK
string username UK
string email UK
string password_hash
datetime created_at
datetime updated_at
}
FAVORITES {
uuid id PK
string user_id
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
uuid id PK
string user_id
string type
string collocation_text
string meaning
string source_cue_id
string source_text
boolean ai_detected
datetime created_at
}
FLASHCARDS {
uuid id PK
string user_id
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
uuid id PK
string flashcard_id
int rating
datetime reviewed_at
}
SYNC_STATUS {
string user_id PK
datetime last_synced_at
int server_generation
}
LISTENING_HISTORY {
uuid id PK
string user_id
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
uuid id PK
string name
string icon_name
string type
string platform
int sort_order
datetime created_at
}
MEDIA_RECORDS {
uuid id PK
string user_id
string category_id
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
- [database.dart:9-174](file://platform/shared/shared_db/lib/database.dart#L9-L174)

Migration highlights:
- Adds indexes for performance (favorites, flashcards, reviews, listening history, media records)
- Adds examples column to flashcards

**Section sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)

### Authentication Flow
The server provides:
- Registration with unique username/email checks
- Login with bcrypt password verification
- Token refresh endpoint validating refresh tokens
- Current user resolver for protected routes

```mermaid
sequenceDiagram
participant Client as "Client"
participant Auth as "Auth API"
participant DB as "Server DB"
Client->>Auth : POST /api/auth/register
Auth->>DB : Check uniqueness
DB-->>Auth : Result
Auth->>DB : Create user + hash password
Auth-->>Client : access_token, refresh_token
Client->>Auth : POST /api/auth/login
Auth->>DB : Find user by email
DB-->>Auth : User record
Auth->>Auth : Verify password
Auth-->>Client : access_token, refresh_token
Client->>Auth : POST /api/auth/refresh
Auth->>Auth : Decode refresh token
Auth->>DB : Validate user exists
Auth-->>Client : New tokens
```

**Diagram sources**
- [auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)

**Section sources**
- [auth.py:19-157](file://platform/server/routers/auth.py#L19-L157)

### Media File Processing Pipeline and Subtitle Synchronization
While media ingestion and transcription are part of the broader feature set, the client-side pipeline focuses on:
- Loading subtitle cues
- Mapping cues to playback position
- Highlighting active cues during playback
- Supporting display modes and metadata (CEFR tokens, collocations, memorization hints)

```mermaid
flowchart TD
LoadMedia["Load media file"] --> ParseSubtitles["Parse SRT/VTT or AI transcript"]
ParseSubtitles --> BuildCues["Build SubtitleCue list"]
BuildCues --> LoadIntoPlayer["Load cues into PlayerNotifier"]
LoadIntoPlayer --> Playback["Playback starts"]
Playback --> Tick["Periodic position tick"]
Tick --> MatchCue["Match current position to cue range"]
MatchCue --> UpdateUI["Update active cue highlight"]
```

[No sources needed since this diagram shows conceptual workflow, not actual code structure]

**Section sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [player_provider.dart:16-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L16-L20)
- [player_provider.dart:95-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L95-L107)

### Flashcard Scheduling Algorithm
The server implements a spaced repetition algorithm:
- Ratings map to interval and ease factor adjustments
- Next review date is computed based on interval
- Reviews are recorded and counts incremented

```mermaid
flowchart TD
Start(["Review Card"]) --> ValidateRating{"Rating in {0,1,2,3}?"}
ValidateRating --> |No| Error["Return bad request"]
ValidateRating --> |Yes| LoadCard["Load card interval & ease_factor"]
LoadCard --> ApplyRules{"Apply rating rules"}
ApplyRules --> |0| Reset["interval=0<br/>ease_factor -= 0.2"]
ApplyRules --> |1| Reduce["interval=max(1, interval*0.5)<br/>ease_factor -= 0.15"]
ApplyRules --> |2| Grow["if interval==0 -> 1<br/>else if interval==1 -> 3<br/>else interval *= ease_factor"]
ApplyRules --> |3| Boost["if interval==0 -> 1<br/>else interval = (interval+1)*ease_factor*1.3<br/>ease_factor += 0.15"]
Reset --> UpdateNext["next_review_at = now + interval days"]
Reduce --> UpdateNext
Grow --> UpdateNext
Boost --> UpdateNext
UpdateNext --> RecordReview["Create FlashcardReview"]
RecordReview --> Commit["Commit transaction"]
Commit --> Return["Return review response"]
```

**Diagram sources**
- [flashcards.py:211-277](file://platform/server/routers/flashcards.py#L211-L277)

**Section sources**
- [flashcards.py:211-277](file://platform/server/routers/flashcards.py#L211-L277)

### Caching Strategies and Offline-First Patterns
- Local caching:
  - AiCache table stores AI responses keyed by task type and input hash with expiration
  - ListeningHistory tracks recent sessions and progress
- Offline-first:
  - All writes go to local Drift DB first
  - SyncService scaffolds periodic sync tasks
  - Server maintains SyncStatus per user to track last synced timestamp and server generation

```mermaid
sequenceDiagram
participant Client as "Client"
participant Local as "Local DB"
participant Sync as "Sync Service"
participant Server as "Server"
Client->>Local : Write change (favorite, flashcard, history)
Sync->>Server : POST /api/sync/push (items, last_synced_at)
Server-->>Sync : OK + increment server_generation
Sync->>Server : GET /api/sync/pull?since=last_synced_at
Server-->>Sync : Changes + server_generation
Sync->>Local : Merge remote changes
Local-->>Client : Reactive updates
```

**Diagram sources**
- [database.dart:116-126](file://platform/shared/shared_db/lib/database.dart#L116-L126)
- [database.dart:89-96](file://platform/shared/shared_db/lib/database.dart#L89-L96)
- [sync_service.dart:23-43](file://platform/shared/shared_db/lib/sync_service.dart#L23-L43)
- [sync.py:60-146](file://platform/server/routers/sync.py#L60-L146)

**Section sources**
- [database.dart:116-126](file://platform/shared/shared_db/lib/database.dart#L116-L126)
- [database.dart:89-96](file://platform/shared/shared_db/lib/database.dart#L89-L96)
- [sync_service.dart:23-43](file://platform/shared/shared_db/lib/sync_service.dart#L23-L43)
- [sync.py:60-146](file://platform/server/routers/sync.py#L60-L146)

## Dependency Analysis
High-level dependencies:
- Flutter plugin components depend on Riverpod providers and shared Drift database
- Server routers depend on SQLAlchemy models and authentication middleware
- Sync router maps client table names to server models for incremental sync

```mermaid
graph LR
PlayerProvider["PlayerNotifier"] --> SubtitleModel["SubtitleCue"]
PlayerProvider --> PlayerStatus["PlayerStatus"]
AppDatabase["AppDatabase"] --> Tables["Users/Favorites/Collocations/Flashcards/..."]
AuthRouter["Auth Router"] --> UserModel["User"]
SyncRouter["Sync Router"] --> ServerModels["Favorite/Flashcard/FlashcardReview/Collocation/..."]
FlashcardsRouter["Flashcards Router"] --> FlashcardModel["Flashcard"]
```

**Diagram sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)
- [sync.py:40-47](file://platform/server/routers/sync.py#L40-L47)
- [flashcards.py:15-63](file://platform/server/routers/flashcards.py#L15-L63)

**Section sources**
- [player_provider.dart:8-118](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L118)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [sync.py:40-47](file://platform/server/routers/sync.py#L40-L47)

## Performance Considerations
- Database indexing:
  - Indexes on user-scoped tables (favorites, flashcards, reviews, listening history, media records) improve query performance
- Efficient playback updates:
  - Periodic timer at 100ms intervals balances responsiveness and CPU usage
- Sync efficiency:
  - Incremental pull/push reduces payload size and network overhead
- AI caching:
  - AiCache prevents redundant AI calls by storing responses keyed by input hash and expiring entries

Recommendations:
- Batch write operations where possible
- Use pagination for large lists (flashcards, favorites)
- Debounce frequent UI-triggered writes (e.g., position updates)
- Monitor sync conflicts and implement merge strategies

**Section sources**
- [database.dart:182-217](file://platform/shared/shared_db/lib/database.dart#L182-L217)
- [player_provider.dart:26-31](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L26-L31)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [database.dart:116-126](file://platform/shared/shared_db/lib/database.dart#L116-L126)

## Troubleshooting Guide
Common issues and resolutions:
- Authentication failures:
  - Invalid credentials or expired tokens; ensure proper refresh flow
- Sync inconsistencies:
  - Verify last_synced_at and server_generation; re-run push/pull cycles
- Flashcard scheduling anomalies:
  - Confirm rating values and interval calculations; check next_review_at updates
- Subtitle desynchronization:
  - Ensure cues are loaded before playback; verify position updates trigger active cue recomputation

Operational tips:
- Log provider state transitions and timer ticks
- Inspect Drift queries and indexes for slow operations
- Validate server model mappings in sync router

**Section sources**
- [auth.py:102-157](file://platform/server/routers/auth.py#L102-L157)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)
- [flashcards.py:211-277](file://platform/server/routers/flashcards.py#L211-L277)
- [player_provider.dart:95-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L95-L107)

## Conclusion
Pixel Listen’s data flow combines reactive state management, robust local persistence, and reliable server synchronization. The architecture emphasizes offline-first operation, efficient playback and subtitle synchronization, and scalable spaced repetition for flashcards. With indexed databases, incremental sync, and AI caching, the system delivers responsive user experiences while maintaining data consistency and performance.