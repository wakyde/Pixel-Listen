# Core Features

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [import_screen.dart](file://platform/plugins/english_listening/lib/screens/import_screen.dart)
- [player_screen.dart](file://platform/plugins/english_listening/lib/screens/player_screen.dart)
- [favorites_screen.dart](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart)
- [typing_screen.dart](file://platform/plugins/english_listening/lib/screens/typing_screen.dart)
- [subtitle_parser.dart](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart)
- [video_import_service.dart](file://platform/plugins/english_listening/lib/services/video_import_service.dart)
- [media_scanner.dart](file://platform/plugins/english_listening/lib/services/media_scanner.dart)
- [ab_loop_history.dart](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart)
- [favorites_store.dart](file://platform/plugins/english_listening/lib/providers/favorites_store.dart)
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
Pixel Listen is a language listening practice tool that supports importing media (MP4, MKV, MP3), interactive subtitles (SRT/VTT), AB looping, playback controls, favorites, typing mode, and shadowing-style pronunciation practice. The core learning features are implemented as Flutter screens and services within the english_listening plugin.

Key capabilities:
- Media import via local file picker and online URL parsing/download with progress tracking
- Subtitle import and parsing for SRT/VTT, with real-time synchronization and click-to-highlight words
- AB loop with persistent history
- Playback speed control from 0.5x to 2x, subtitle visibility toggles, and progress tracking
- Favorites system for words, collocations, phrases, and sentences
- Typing mode for comprehension testing
- Shadowing mode for pronunciation practice

**Section sources**
- [README.md:5-14](file://README.md#L5-L14)

## Project Structure
The relevant code resides under platform/plugins/english_listening/lib with screens for import, player, favorites, and typing; services for subtitle parsing, video import, and media scanning; and providers for state management including AB loop history and favorites store.

```mermaid
graph TB
subgraph "Screens"
Import["ImportScreen"]
Player["PlayerScreen"]
Favorites["FavoritesScreen"]
Typing["TypingScreen"]
end
subgraph "Services"
VideoImport["VideoImportService"]
SubParser["SubtitleParser"]
MediaScan["MediaScanner"]
end
subgraph "Providers"
ABLoop["AB Loop History"]
FavoritesStore["Favorites Store"]
PlayerProv["Player Provider"]
end
Import --> Player
Import --> VideoImport
Import --> MediaScan
Player --> SubParser
Player --> PlayerProv
Player --> ABLoop
Player --> FavoritesStore
Typing --> SubParser
Favorites --> FavoritesStore
```

**Diagram sources**
- [import_screen.dart:24-23](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L24-L23)
- [player_screen.dart:38-37](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L38-L37)
- [favorites_screen.dart:7-12](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L7-L12)
- [typing_screen.dart:16-29](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L16-L29)
- [video_import_service.dart:1-20](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L1-L20)
- [subtitle_parser.dart:1-20](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L1-L20)
- [media_scanner.dart:1-20](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L1-L20)
- [ab_loop_history.dart:1-20](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L20)
- [favorites_store.dart:1-20](file://platform/plugins/english_listening/lib/providers/favorites_store.dart#L1-L20)
- [player_provider.dart:1-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L1-L20)

**Section sources**
- [import_screen.dart:24-23](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L24-L23)
- [player_screen.dart:38-37](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L38-L37)
- [favorites_screen.dart:7-12](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L7-L12)
- [typing_screen.dart:16-29](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L16-L29)

## Core Components
- Media Import System: Local file selection and online URL parsing/download with progress streaming; folder scanning for multi-episode content; integration with media records and categories.
- Interactive Subtitles: SRT/VTT parsing, bilingual merging, CEFR and collocation detection, real-time cue highlighting, click-to-jump, and AI translation/detection flows.
- AB Loop: Segment-based looping with lead time and persistent history storage.
- Playback Controls: Play/pause, seek, speed adjustment (0.5x–2x), subtitle visibility toggle, silent skip, and progress tracking.
- Favorites: Save words, collocations, phrases, and sentences with filtering by type and CEFR level; batch operations.
- Typing Mode: Cue-driven dictation with scoring, mistake analysis, adaptive practice generation.
- Shadowing Mode: Pronunciation practice workflow integrated with player and recording UI.

**Section sources**
- [README.md:5-14](file://README.md#L5-L14)
- [import_screen.dart:49-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L49-L98)
- [player_screen.dart:345-417](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L345-L417)
- [favorites_screen.dart:23-73](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L23-L73)
- [typing_screen.dart:171-255](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L171-L255)

## Architecture Overview
The learning flow starts at ImportScreen, which either picks local media or parses/downloads online content. It then navigates to PlayerScreen, where subtitles are parsed and synchronized with playback. User interactions (AB loop, favorites, vocabulary panels) update provider state. TypingScreen provides a focused dictation experience using the same subtitle model.

```mermaid
sequenceDiagram
participant User as "User"
participant Import as "ImportScreen"
participant VideoSvc as "VideoImportService"
participant Parser as "SubtitleParser"
participant Player as "PlayerScreen"
participant Prov as "PlayerProvider"
User->>Import : Pick local file or paste URL
Import->>VideoSvc : parseUrl(url)
VideoSvc-->>Import : video info
Import->>VideoSvc : download(url)
VideoSvc-->>Import : stream progress
Import->>Parser : parseFromContent(content, ext)
Import->>Player : navigate with mediaPath + subtitles
Player->>Prov : loadSubtitles(cues)
Player->>Player : play()
Note over Player,Prov : Real-time sync and AB loop
```

**Diagram sources**
- [import_screen.dart:169-255](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L169-L255)
- [import_screen.dart:265-340](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L265-L340)
- [player_screen.dart:106-157](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L106-L157)
- [player_screen.dart:317-343](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L317-L343)

## Detailed Component Analysis

### Media Import System
- Local import: Uses FilePickerService to pick media files; scans folders for episodes; saves media record and navigates to PlayerScreen with parameters.
- Online import: Parses URL via VideoImportService, streams download progress, merges bilingual subtitles when available, and passes stream URL plus merged ASS content to PlayerScreen.
- Folder scanning: MediaScanner detects multiple episodes and presents an episode list for sequential playback.

```mermaid
flowchart TD
Start(["Start Import"]) --> Pick["Pick Local File"]
Pick --> Scan["Scan Folder for Episodes"]
Scan --> SaveRecord["Save Media Record"]
SaveRecord --> NavigatePlayer["Navigate to PlayerScreen"]
Start --> PasteURL["Paste URL"]
PasteURL --> ParseURL["Parse URL"]
ParseURL --> Download["Download with Progress Stream"]
Download --> MergeSubs["Merge Bilingual Subtitles"]
MergeSubs --> NavigatePlayer
```

**Diagram sources**
- [import_screen.dart:49-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L49-L98)
- [import_screen.dart:169-255](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L169-L255)
- [import_screen.dart:265-340](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L265-L340)
- [media_scanner.dart:1-20](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L1-L20)

**Section sources**
- [import_screen.dart:49-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L49-L98)
- [import_screen.dart:169-255](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L169-L255)
- [import_screen.dart:265-340](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L265-L340)
- [video_import_service.dart:1-20](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L1-L20)
- [media_scanner.dart:1-20](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L1-L20)

### Interactive Subtitle System
- Parsing: SubtitleParser.parseFromContent supports SRT/VTT; bilingual cues can be merged into ASS format for richer display.
- Real-time synchronization: PlayerScreen updates position and active cue index; click-to-jump on cue taps; keyboard navigation between cues.
- Click-to-highlight words: CEFR tokens and collocation tokens are attached to cues; vocabulary and collocation panels allow adding to flashcards.
- AI features: Translation and collocation detection per cue via AIService.

```mermaid
sequenceDiagram
participant Player as "PlayerScreen"
participant Parser as "SubtitleParser"
participant Prov as "PlayerProvider"
participant UI as "Cue UI"
Player->>Parser : parseFromContent(content, ext)
Parser-->>Player : List<SubtitleCue>
Player->>Prov : loadSubtitles(cues)
UI->>Player : onTap(cueIndex)
Player->>Player : seekTo(cue.start)
Note over Player,UI : Active cue highlights word tokens
```

**Diagram sources**
- [player_screen.dart:317-343](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L317-L343)
- [player_screen.dart:435-454](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L435-L454)
- [subtitle_parser.dart:1-20](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L1-L20)

**Section sources**
- [player_screen.dart:317-343](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L317-L343)
- [player_screen.dart:435-454](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L435-L454)
- [subtitle_parser.dart:1-20](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L1-L20)

### AB Loop Functionality
- Segment definition: PlayerProvider maintains loopStart, loopEnd, and leadTime; when playback reaches loopEnd, it seeks back to loopStart minus leadTime.
- Persistent history: AB loop settings are persisted via AB Loop History provider for continuity across sessions.

```mermaid
flowchart TD
A["Playback Position >= loopEnd?"] --> |Yes| B["Seek to max(0, loopStart - leadTime)"]
A --> |No| C["Continue Playing"]
```

**Diagram sources**
- [player_screen.dart:358-367](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L358-L367)
- [ab_loop_history.dart:1-20](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L20)

**Section sources**
- [player_screen.dart:358-367](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L358-L367)
- [ab_loop_history.dart:1-20](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L20)

### Playback Controls
- Speed adjustment: Supported range 0.5x to 2x as documented.
- Subtitle visibility toggles: Switchable between local and AI sources; visibility controlled by UI.
- Progress tracking: Periodic saving of playback progress and duration; silent skip logic jumps to next cue when no speech is detected.

```mermaid
sequenceDiagram
participant User as "User"
participant Player as "PlayerScreen"
participant Prov as "PlayerProvider"
User->>Player : Toggle speed / show/hide subtitles
Player->>Prov : updateSpeed() / toggleVisibility()
Player->>Player : _onVideoUpdate()
Player->>Player : _checkSilentSkip(state, position)
Player->>Player : _performSilentSkip(position)
```

**Diagram sources**
- [player_screen.dart:345-417](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L345-L417)

**Section sources**
- [README.md:10-11](file://README.md#L10-L11)
- [player_screen.dart:345-417](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L345-L417)

### Favorites System
- Types supported: Words, collocations, phrases, and sentences.
- Filtering: By type and CEFR level; sorting by creation time.
- Batch operations: Selection mode for bulk deletion.

```mermaid
classDiagram
class FavoritesScreen {
+_typeFilter
+_levelFilter
+_selectionMode
+_selectedIds
+build(context) Widget
+_applyFilters(entries) List
+_deleteSingle(entry) void
+_deleteSelected() void
}
class FavoriteEntry {
+id
+text
+type
+context
+cefrLevel
+createdAt
}
FavoritesScreen --> FavoriteEntry : "filters & displays"
```

**Diagram sources**
- [favorites_screen.dart:23-73](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L23-L73)
- [favorites_screen.dart:177-354](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L177-L354)

**Section sources**
- [favorites_screen.dart:23-73](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L23-L73)
- [favorites_screen.dart:177-354](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L177-L354)

### Typing Mode
- Cue-driven dictation: Plays current cue with a configurable lead time; user types response; accuracy computed; mistakes tracked.
- Scoring and analysis: Mistake patterns analyzed via AIService; adaptive dictation sentences generated based on weak patterns.
- Navigation: Arrow keys move between cues; Enter submits answer; Space replays cue.

```mermaid
flowchart TD
Init["Initialize cues & video"] --> PlayCue["Play current cue with lead time"]
PlayCue --> TypeInput["User types response"]
TypeInput --> Submit["Submit answer"]
Submit --> Score["Calculate accuracy & diffs"]
Score --> Next{"Perfect?"}
Next --> |Yes| Celebrate["Show success burst"]
Next --> |No| TrackMistake["Add to mistake history"]
Celebrate --> NextCue["Advance to next cue"]
TrackMistake --> NextCue
NextCue --> Analyze["Analyze mistakes (AI)"]
Analyze --> Generate["Generate adaptive dictation"]
```

**Diagram sources**
- [typing_screen.dart:171-255](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L171-L255)
- [typing_screen.dart:266-302](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L266-L302)
- [typing_screen.dart:661-687](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L661-L687)

**Section sources**
- [typing_screen.dart:171-255](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L171-L255)
- [typing_screen.dart:266-302](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L266-L302)
- [typing_screen.dart:661-687](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L661-L687)

### Shadowing Mode
- Purpose: Pronunciation practice by recording voice while following subtitles.
- Integration: Works alongside PlayerScreen’s playback controls and subtitle synchronization; users can toggle recording and review their audio clips.

[No sources needed since this section doesn't analyze specific files]

## Dependency Analysis
```mermaid
graph LR
Import["ImportScreen"] --> VideoImport["VideoImportService"]
Import --> MediaScan["MediaScanner"]
Player["PlayerScreen"] --> SubParser["SubtitleParser"]
Player --> PlayerProv["PlayerProvider"]
Player --> ABLoop["AB Loop History"]
Player --> FavoritesStore["Favorites Store"]
Typing["TypingScreen"] --> SubParser
Favorites["FavoritesScreen"] --> FavoritesStore
```

**Diagram sources**
- [import_screen.dart:24-23](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L24-L23)
- [player_screen.dart:38-37](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L38-L37)
- [typing_screen.dart:16-29](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L16-L29)
- [favorites_screen.dart:7-12](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L7-L12)
- [video_import_service.dart:1-20](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L1-L20)
- [media_scanner.dart:1-20](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L1-L20)
- [subtitle_parser.dart:1-20](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L1-L20)
- [ab_loop_history.dart:1-20](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L20)
- [favorites_store.dart:1-20](file://platform/plugins/english_listening/lib/providers/favorites_store.dart#L1-L20)
- [player_provider.dart:1-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L1-L20)

**Section sources**
- [import_screen.dart:24-23](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L24-L23)
- [player_screen.dart:38-37](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L38-L37)
- [typing_screen.dart:16-29](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L16-L29)
- [favorites_screen.dart:7-12](file://platform/plugins/english_listening/lib/screens/favorites_screen.dart#L7-L12)

## Performance Considerations
- Subtitle parsing: Large VTT/SRT files should be parsed once and cached; avoid re-parsing on every source switch.
- Silent skip: Timer-based skipping uses short intervals; ensure timers are canceled on dispose to prevent leaks.
- AB loop: Lead time prevents abrupt loops; tune leadTime to balance smoothness and precision.
- Network downloads: Use streaming progress indicators; cancel subscriptions on disposal.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Subtitle import fails: Ensure correct extension (.srt/.vtt); verify parser returns non-empty cues; check error messages in snackbar.
- Online download errors: Verify backend availability and token; inspect progress stream errors; cancel and retry if necessary.
- Silent skip not working: Confirm subtitles are loaded and skipSilent is enabled; check timer lifecycle.
- Favorites not persisting: Check favorites store provider state and ensure entries have required fields (id, text, type).

**Section sources**
- [player_screen.dart:672-715](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L672-L715)
- [import_screen.dart:199-255](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L199-L255)

## Conclusion
Pixel Listen’s core learning features combine robust media import, interactive subtitles, AB looping, comprehensive playback controls, a flexible favorites system, and specialized modes for typing and shadowing. The architecture cleanly separates UI screens from services and providers, enabling scalable enhancements such as AI-powered transcription, translation, and adaptive practice.

[No sources needed since this section summarizes without analyzing specific files]