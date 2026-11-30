# English Learning Features Documentation

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [ENGLISH_LEARNING_FEATURES.md](file://ENGLISH_LEARNING_FEATURES.md)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/server/main.py](file://platform/server/main.py)
- [platform/plugins/flashcards/lib/screens/review_screen.dart](file://platform/plugins/flashcards/lib/screens/review_screen.dart)
- [platform/shared/shared_db/lib/database.dart](file://platform/shared/shared_db/lib/database.dart)
- [platform/plugins/english_listening/lib/models/subtitle.dart](file://platform/plugins/english_listening/lib/models/subtitle.dart)
- [platform/plugins/english_listening/lib/widgets/player/control_bar.dart](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart)
- [platform/plugins/english_listening/lib/screens/typing_screen.dart](file://platform/plugins/english_listening/lib/screens/typing_screen.dart)
- [platform/plugins/english_songs/lib/screens/player_screen.dart](file://platform/plugins/english_songs/lib/screens/player_screen.dart)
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
This document explains the English learning features in Pixel Listen from a learner-focused perspective. It summarizes how listening, dictation, flashcards, songs, and shared data services work together, what is already implemented, where gaps remain, and which improvements deliver the most value to learners.

Pixel Listen is a Flutter multi-plugin desktop/mobile client with a FastAPI backend. The current codebase provides:
- English listening with subtitle modes, CEFR highlighting, AB loops, speed control, and dictation practice.
- English song playback with lyrics, liaison annotations, recording, and saved results.
- Flashcard review using SM-2 scheduling, examples, source metadata, and Anki import.
- Shared local database tables for favorites, collocations, flashcards, reviews, listening history, media records, and sync status.
- A FastAPI server that registers routers for authentication, songs, video, AI, favorites, flashcards, sync, and Anki import.

The feature recommendations emphasize trustworthy feedback, durable practice-and-review cycles, and clear next actions rather than adding more isolated tools.

**Section sources**
- [README.md:1-24](file://README.md#L1-L24)
- [ENGLISH_LEARNING_FEATURES.md:1-20](file://ENGLISH_LEARNING_FEATURES.md#L1-L20)

## Project Structure
At a high level, the project separates platform shell, feature plugins, shared libraries, and the backend server.

```mermaid
graph TB
Shell["Shell App<br/>Plugin launcher and navigation"] --> Listening["English Listening Plugin"]
Shell --> Songs["English Songs Plugin"]
Shell --> Flashcards["Flashcards Plugin"]
Listening --> SharedDB["Shared Drift Database"]
Songs --> SharedDB
Flashcards --> SharedDB
Listening --> Server["FastAPI Backend"]
Songs --> Server
Flashcards --> Server
```

**Diagram sources**
- [README.md:5-24](file://README.md#L5-L24)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)

**Section sources**
- [README.md:5-24](file://README.md#L5-L24)

## Core Components
The main learner-facing components are:
- English Listening plugin: imports media, plays video/audio, highlights subtitles, supports AB loops, and runs guided dictation sessions.
- English Songs plugin: plays lyrics-aligned audio, detects liaisons, records user singing, and saves recordings.
- Flashcards plugin: loads due cards, flips text cards, rates recall, updates SM-2 intervals, and schedules notifications.
- Shared database: stores users, favorites, collocations, flashcards, reviews, sync status, listening history, AI cache, categories, and media records.
- Backend server: initializes the database, enables CORS, and mounts API routers.

These components share common UI and theme utilities through the shared UI package, while state and persistence are handled by Riverpod and Drift.

**Section sources**
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [platform/shared/shared_db/lib/database.dart:9-225](file://platform/shared/shared_db/lib/database.dart#L9-L225)
- [platform/server/main.py:10-42](file://platform/server/main.py#L10-L42)

## Architecture Overview
The system follows a local-first architecture with optional backend integration.

```mermaid
sequenceDiagram
participant User as "Learner"
participant Shell as "Shell App"
participant Listening as "English Listening"
participant Songs as "English Songs"
participant Flashcards as "Flashcards"
participant DB as "Drift Local Database"
participant Server as "FastAPI Backend"
User->>Shell : Open app
Shell->>Listening : Launch listening plugin
Shell->>Songs : Launch songs plugin
Shell->>Flashcards : Launch flashcards plugin
Listening->>DB : Read/write favorites, history, cues
Songs->>DB : Read/write media references
Flashcards->>DB : Load due cards, save reviews
Listening->>Server : Optional AI or API calls
Songs->>Server : Optional stream or upload
Flashcards->>Server : Optional sync endpoints
```

**Diagram sources**
- [platform/server/main.py:10-42](file://platform/server/main.py#L10-L42)
- [platform/shared/shared_db/lib/database.dart:163-225](file://platform/shared/shared_db/lib/database.dart#L163-L225)

## Detailed Component Analysis

### English Listening Plugin
The English listening plugin exposes an entry point that maps to an import screen and provides subtitle-aware playback, AB looping, and dictation practice.

Key responsibilities:
- Register plugin identity, name, description, icon, route, and page builder.
- Provide models for subtitles, CEFR tokens, collocations, memorization metadata, grammar analysis, word lookup, tutor chat messages, mistake records, and dictation sentences.
- Offer a control bar with seek, play/pause, AB loop markers, loop history, skip-silent toggle, cue navigation, and speed selection.
- Run a typing/dictation session that plays cues, accepts typed answers, computes accuracy, tracks mistakes, and optionally analyzes patterns with AI.

```mermaid
classDiagram
class SubtitleCue {
+string id
+Duration start
+Duration end
+string text
+CefrToken[] cefrTokens
+CollocationToken[] collocationTokens
+MemorizationMeta memorizationMeta
}
class CefrToken {
+string word
+string level
+string meaning
+int startIndex
+int endIndex
}
class CollocationToken {
+string text
+string type
+string meaning
+int startIndex
+int endIndex
+bool aiDetected
}
class MemorizationMeta {
+int index
+double score
+string reason
+string[] highlights
+string scenario
+bool isAiEnhanced
}
SubtitleCue --> CefrToken : "contains"
SubtitleCue --> CollocationToken : "contains"
SubtitleCue --> MemorizationMeta : "optional"
```

**Diagram sources**
- [platform/plugins/english_listening/lib/models/subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [platform/plugins/english_listening/lib/models/subtitle.dart:175-207](file://platform/plugins/english_listening/lib/models/subtitle.dart#L175-L207)
- [platform/plugins/english_listening/lib/models/subtitle.dart:1-40](file://platform/plugins/english_listening/lib/models/subtitle.dart#L1-L40)

Dictation flow:

```mermaid
flowchart TD
Start(["Start Dictation Session"]) --> LoadCues["Load Subtitle Cues"]
LoadCues --> DetectCEFR["Detect CEFR Tokens"]
DetectCEFR --> PlayCue["Play Current Cue"]
PlayCue --> TypeAnswer["User Types Answer"]
TypeAnswer --> Submit["Submit Answer"]
Submit --> ComputeAccuracy["Compute Accuracy and Diffs"]
ComputeAccuracy --> RecordAttempt["Record Attempt in Session Tracker"]
RecordAttempt --> IsPerfect{"Is Perfect?"}
IsPerfect --> |Yes| NextCue["Advance to Next Cue"]
IsPerfect --> |No| AddMistake["Add Mistake Record"]
AddMistake --> NextCue
NextCue --> MoreCues{"More Cues?"}
MoreCues --> |Yes| PlayCue
MoreCues --> |No| ShowReport["Show Session Report"]
ShowReport --> OptionalAI["Optional AI Mistake Analysis"]
OptionalAI --> End(["End or Restart"])
```

**Diagram sources**
- [platform/plugins/english_listening/lib/screens/typing_screen.dart:108-148](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L108-L148)
- [platform/plugins/english_listening/lib/screens/typing_screen.dart:172-198](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L172-L198)
- [platform/plugins/english_listening/lib/screens/typing_screen.dart:200-244](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L200-L244)
- [platform/plugins/english_listening/lib/screens/typing_screen.dart:272-305](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L272-L305)

Important implementation notes:
- The plugin entry point returns an import screen as its page builder.
- Subtitle models carry CEFR tokens, collocation tokens, and memorization metadata.
- Control bar supports AB loop markers, loop history, cue navigation, and speed selection.
- Typing screen initializes video, loads cues, plays cues with lead time, submits answers, tracks attempts, and shows a session report with optional AI analysis.

**Section sources**
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_listening/lib/models/subtitle.dart:1-485](file://platform/plugins/english_listening/lib/models/subtitle.dart#L1-L485)
- [platform/plugins/english_listening/lib/widgets/player/control_bar.dart:7-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L74)
- [platform/plugins/english_listening/lib/screens/typing_screen.dart:19-55](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L19-L55)

### English Songs Plugin
The English songs plugin provides lyric-aligned playback, liaison detection, recording, and result saving.

Key responsibilities:
- Register plugin identity, name, description, icon, route, and page builder.
- Load audio from backend stream or local file path.
- Highlight active lyric lines and support per-line loop.
- Detect liaisons and display pronunciation hints.
- Record user singing, detect signal presence, save recording locally, and attempt to persist it via the backend.

```mermaid
sequenceDiagram
participant Player as "SongPlayerScreen"
participant Audio as "AudioPlaybackService"
participant Liaison as "LiaisonDetector"
participant Recording as "RecordingService"
participant Server as "Backend API"
Player->>Liaison : Detect liaisons for lyrics
Player->>Audio : Load best available audio
Audio-->>Player : Playback state and position streams
Player->>Player : Update active line by currentTime
Player->>Recording : Start recording when user sings
Recording-->>Player : Amplitude signal and file path
Player->>Server : Save recording if songId exists
```

**Diagram sources**
- [platform/plugins/english_songs/lib/screens/player_screen.dart:79-134](file://platform/plugins/english_songs/lib/screens/player_screen.dart#L79-L134)
- [platform/plugins/english_songs/lib/screens/player_screen.dart:149-172](file://platform/plugins/english_songs/lib/screens/player_screen.dart#L149-L172)
- [platform/plugins/english_songs/lib/screens/player_screen.dart:244-341](file://platform/plugins/english_songs/lib/screens/player_screen.dart#L244-L341)

Important implementation notes:
- The plugin entry point returns the song list screen.
- Playback uses streams for state, position, duration, and amplitude.
- Recording checks microphone permission, detects usable audio signal, and displays honest feedback when automatic scoring is unavailable.
- Backend streaming is attempted first; local file path is used as fallback.

**Section sources**
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/screens/player_screen.dart:15-87](file://platform/plugins/english_songs/lib/screens/player_screen.dart#L15-L87)

### Flashcards Plugin
The flashcards plugin implements spaced repetition review, card management, statistics, and notification scheduling.

Key responsibilities:
- Register plugin identity, name, description, icon, route, and home screen.
- Load due cards ordered by next review time.
- Flip text cards, show front hint, back answer, meaning, original context, examples, and source title.
- Rate recall, compute SM-2 interval/ease factor, insert review record, update card schedule, and schedule daily review notifications.

```mermaid
flowchart TD
LoadDue["Load Due Cards from Database"] --> HasCards{"Any Due Cards?"}
HasCards --> |No| EmptyState["Show No Due Cards State"]
HasCards --> |Yes| ShowCard["Display Front of Card"]
ShowCard --> Flip["Tap to Flip"]
Flip --> BackCard["Display Back Answer and Context"]
BackCard --> Rate["Select Recall Rating"]
Rate --> ComputeSM2["Compute SM-2 Interval and Ease Factor"]
ComputeSM2 --> SaveReview["Insert Review Record"]
SaveReview --> UpdateCard["Update Flashcard Schedule"]
UpdateCard --> NextCard["Move to Next Card"]
```

**Diagram sources**
- [platform/plugins/flashcards/lib/screens/review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [platform/plugins/flashcards/lib/screens/review_screen.dart:198-336](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L198-L336)
- [platform/plugins/flashcards/lib/screens/review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)

Important implementation notes:
- The plugin home screen initializes notification service and hosts review, list, and stats tabs.
- Due cards are loaded from the shared Drift database.
- Ratings map to labels, icons, and colors, and trigger persistence of both review and card schedule.

**Section sources**
- [platform/plugins/flashcards/lib/plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [platform/plugins/flashcards/lib/screens/review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [platform/plugins/flashcards/lib/screens/review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)

### Shared Database Schema
The shared database defines core tables for learning data.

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
string id PK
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
string id PK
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
string id PK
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
string id PK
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
- [platform/shared/shared_db/lib/database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [platform/shared/shared_db/lib/database.dart:163-225](file://platform/shared/shared_db/lib/database.dart#L163-L225)

**Section sources**
- [platform/shared/shared_db/lib/database.dart:9-225](file://platform/shared/shared_db/lib/database.dart#L9-L225)

### Backend Server
The FastAPI server initializes the database, adds CORS middleware, includes routers, and exposes a health endpoint.

```mermaid
flowchart TD
Start(["Server Startup"]) --> InitDB["Initialize Database"]
InitDB --> CreateApp["Create FastAPI App"]
CreateApp --> AddCORS["Add CORS Middleware"]
AddCORS --> IncludeRouters["Include Auth, Songs, Video, AI, Favorites, Flashcards, Sync, Anki Import"]
IncludeRouters --> Health["Expose /api/health"]
Health --> Ready(["Server Ready"])
```

**Diagram sources**
- [platform/server/main.py:10-42](file://platform/server/main.py#L10-L42)

**Section sources**
- [platform/server/main.py:10-42](file://platform/server/main.py#L10-L42)

## Dependency Analysis
Component relationships and coupling:
- Shell depends on plugins for feature pages and navigation.
- Plugins depend on shared UI for consistent theming and on shared DB for persistence.
- Listening and songs plugins may call backend APIs for AI, streaming, favorites, and sync.
- Flashcards rely heavily on local Drift tables for due-card loading and review persistence.
- Shared DB schema connects learning artifacts across features through user IDs, cue IDs, media paths, and source titles.

Potential risks:
- Backend-dependent flows should degrade gracefully when offline.
- Media path references must be relinkable when files move.
- Simulated or AI-generated content should not be presented as validated assessment evidence.

```mermaid
graph LR
Shell["Shell"] --> Listening["English Listening"]
Shell --> Songs["English Songs"]
Shell --> Flashcards["Flashcards"]
Listening --> SharedUI["Shared UI"]
Songs --> SharedUI
Flashcards --> SharedUI
Listening --> SharedDB["Shared DB"]
Songs --> SharedDB
Flashcards --> SharedDB
Listening --> Server["Backend"]
Songs --> Server
Flashcards --> Server
```

**Diagram sources**
- [README.md:5-24](file://README.md#L5-L24)
- [platform/server/main.py:10-42](file://platform/server/main.py#L10-L42)
- [platform/shared/shared_db/lib/database.dart:163-225](file://platform/shared/shared_db/lib/database.dart#L163-L225)

**Section sources**
- [README.md:5-24](file://README.md#L5-L24)
- [platform/server/main.py:10-42](file://platform/server/main.py#L10-L42)
- [platform/shared/shared_db/lib/database.dart:163-225](file://platform/shared/shared_db/lib/database.dart#L163-L225)

## Performance Considerations
- Prefer local-first operations for playback, dictation comparison, and flashcard review to keep sessions responsive without network latency.
- Cache or precompute subtitle enrichment such as CEFR tokens and collocation marks where possible.
- Avoid unnecessary AI requests during routine playback; gate expensive generation behind explicit user actions.
- Use bounded review sessions and new-card limits to prevent overwhelming the user or the scheduler.
- Stream audio efficiently and fall back to local files when backend streaming fails.
- Keep recording and playback separate so one does not block the other.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and recommended handling:
- Video or media load failure: show a retry action and preserve the current draft answer when possible.
- Microphone permission denied: display “no assessable recording” instead of fabricating a score.
- Missing or moved media: offer relinking without deleting associated favorites, cards, or practice history.
- Unavailable AI: allow local dictation comparison, local subtitle aids, and local reviews; do not imply offline AI availability.
- Failed recording save: retain local recording and provide manual comparison until cloud storage succeeds.
- Flashcard persistence error: surface a retry message and keep the current card visible for correction.

Recommended acceptance criteria:
- Closing and reopening a session should resume the same step with preserved draft.
- Disconnecting the backend should still allow a complete local practice-and-review cycle.
- Relocated media should recover its source-linked exercises.
- Unsupported platforms should receive a clear in-app fallback.

**Section sources**
- [platform/plugins/english_listening/lib/screens/typing_screen.dart:144-147](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L144-L147)
- [platform/plugins/english_songs/lib/screens/player_screen.dart:244-341](file://platform/plugins/english_songs/lib/screens/player_screen.dart#L244-L341)
- [platform/plugins/flashcards/lib/screens/review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)
- [ENGLISH_LEARNING_FEATURES.md:115-126](file://ENGLISH_LEARNING_FEATURES.md#L115-L126)

## Conclusion
Pixel Listen already provides strong building blocks for English learning: subtitle-aware listening, dictation, flashcards, songs, and shared persistence. The highest-value next steps are to make feedback honest, connect listening to durable targeted review, and guide the next useful action. Before expanding into more AI panels or import sources, prioritize trust, continuity, and a connected practice-and-review cycle that works reliably offline.

[No sources needed since this section summarizes without analyzing specific files]