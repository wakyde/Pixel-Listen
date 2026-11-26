# Interactive Subtitle System

<cite>
**Referenced Files in This Document**
- [subtitle.dart](file://platform/plugins/english_listening/lib/models/subtitle.dart)
- [subtitle_parser.dart (services)](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart)
- [subtitle_panel.dart](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart)
- [player_layout.dart](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart)
- [player_provider.dart](file://platform/plugins/english_listening/lib/providers/player_provider.dart)
- [subtitle_parser.dart (utils)](file://platform/plugins/english_listening/lib/utils/subtitle_parser.dart)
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
This document explains the interactive subtitle system used by the English listening plugin. It covers:
- Parsing SRT and VTT formats with time synchronization
- Real-time subtitle display engine that highlights words as audio plays
- Click-to-highlight functionality for vocabulary lookup and translation
- Subtitle customization options including display modes, positioning, and visual themes
- Examples of custom subtitle providers, event handling, and performance optimization for large files
- Multi-language subtitle support and dynamic subtitle loading

The system is implemented in Flutter using Riverpod for state management and a layered architecture separating parsing, state, UI rendering, and layout orchestration.

## Project Structure
The relevant code lives under the English listening plugin:
- Models define data structures for cues, tokens, and player status
- Services provide robust parsers for multiple subtitle formats
- Widgets render the interactive subtitle panel
- Screens/layouts wire the player state to the UI
- Providers manage playback position, active cue index, and display settings

```mermaid
graph TB
subgraph "Models"
M1["models/subtitle.dart"]
end
subgraph "Services"
S1["services/subtitle_parser.dart"]
S2["utils/subtitle_parser.dart"]
end
subgraph "UI"
W1["widgets/player/subtitle_panel.dart"]
L1["screens/player/player_layout.dart"]
end
subgraph "State"
P1["providers/player_provider.dart"]
end
S1 --> M1
S2 --> M1
W1 --> M1
L1 --> W1
L1 --> P1
P1 --> M1
```

**Diagram sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [subtitle_parser.dart (services):3-55](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L3-L55)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [player_layout.dart:15-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L15-L112)
- [player_provider.dart:8-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L20)

**Section sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [subtitle_parser.dart (services):3-55](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L3-L55)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [player_layout.dart:15-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L15-L112)
- [player_provider.dart:8-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L20)

## Core Components
- SubtitleCue: Represents a single timed text segment with optional native translation and enrichment tokens (CEFR levels, collocations).
- PlayerStatus: Holds playback state, current position, duration, loop boundaries, lead time, active cue index, and skip-silent mode.
- SubtitleParser (services): Robust parser supporting SRT, VTT, ASS/SSA, bilingual splitting, cleanup, deduplication, merging progressive cues, and overlap fixing.
- SubtitlePanel: Interactive list of cues with rich token highlighting, word taps, long-press selection, favorites, grammar/memo actions, and scroll-to-active behavior.
- PlayerLayout: Orchestrates video area and subtitle panel, provides display mode switching, source tabs (local/AI), and integrates with Riverpod state.
- PlayerNotifier: Drives real-time updates at 100ms intervals, computes active cue index from position, supports looping, lead time, and skip-silent toggles.

**Section sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [subtitle.dart:433-485](file://platform/plugins/english_listening/lib/models/subtitle.dart#L433-L485)
- [subtitle_parser.dart (services):3-460](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L3-L460)
- [subtitle_panel.dart:7-558](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L558)
- [player_layout.dart:15-481](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L15-L481)
- [player_provider.dart:8-128](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L128)

## Architecture Overview
The system follows a clear separation of concerns:
- Data layer: models define immutable data structures for cues and player status.
- Parsing layer: service-level parser converts raw subtitle content into structured cues with post-processing.
- State layer: Riverpod provider manages playback position and active cue index.
- Presentation layer: widgets render cues, handle user interactions, and reflect state changes.

```mermaid
sequenceDiagram
participant Media as "Media Source"
participant Provider as "PlayerNotifier"
participant Layout as "PlayerLayout"
participant Panel as "SubtitlePanel"
Media->>Provider : updatePosition(position)
Provider->>Provider : _updateActiveCue()
Provider-->>Layout : state.position, state.activeCueIndex
Layout->>Panel : cues, activeCueIndex, position
Panel->>Panel : highlight active cue<br/>scroll to active
Panel-->>Layout : onWordTap / onCollocationTap / onTextSelection
Layout-->>Media : play/pause via controller
```

**Diagram sources**
- [player_provider.dart:26-37](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L26-L37)
- [player_provider.dart:95-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L95-L107)
- [player_layout.dart:64-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L64-L112)
- [subtitle_panel.dart:70-92](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L70-L92)

## Detailed Component Analysis

### Subtitle Parsing and Time Synchronization
The service-level parser supports:
- SRT: Parses blocks separated by blank lines, extracts start/end times, cleans HTML-like tags, splits bilingual lines by CJK ratio threshold.
- VTT: Handles WEBVTT header, ignores metadata lines, strips styling attributes from time line, parses timestamps with comma or dot separators.
- ASS/SSA: Parses [Events] section, format fields, dialogue lines, strips formatting tags, splits bilingual lines.
- Auto-detection: Chooses parser based on file signature or content heuristics.
- Post-processing: Sorts cues by start time, removes short duplicates, merges progressive cues, fixes overlapping intervals by nudging start times.

Time synchronization algorithm:
- The provider ticks every 100ms, updating PlayerStatus.position.
- Active cue index is computed by scanning cues until position falls within [start, end].
- The panel scrolls to the active cue when its index changes.

```mermaid
flowchart TD
Start(["Parse Content"]) --> Detect["Detect Format<br/>.srt/.vtt/.ass"]
Detect --> |SRT| ParseSRT["parseSrt()"]
Detect --> |VTT| ParseVTT["parseVtt()"]
Detect --> |ASS| ParseASS["parseAss()"]
ParseSRT --> Post["Post-process"]
ParseVTT --> Post
ParseASS --> Post
Post --> Sort["Sort by start"]
Sort --> Dedup["Remove short duplicates"]
Dedup --> Merge["Merge progressive cues"]
Merge --> FixOverlap["Fix overlaps<br/>nudge start +10ms"]
FixOverlap --> End(["List<SubtitleCue>"])
```

**Diagram sources**
- [subtitle_parser.dart (services):6-55](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L6-L55)
- [subtitle_parser.dart (services):57-141](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L57-L141)
- [subtitle_parser.dart (services):143-204](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L143-L204)
- [subtitle_parser.dart (services):320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [subtitle_parser.dart (services):345-378](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L378)

**Section sources**
- [subtitle_parser.dart (services):6-55](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L6-L55)
- [subtitle_parser.dart (services):57-141](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L57-L141)
- [subtitle_parser.dart (services):143-204](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L143-L204)
- [subtitle_parser.dart (services):320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [subtitle_parser.dart (services):345-378](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L378)

### Real-Time Subtitle Display Engine
The display engine highlights the active cue and optionally highlights individual words/tokens:
- Active cue highlighting: The panel receives activeCueIndex and position; it highlights the row and scrolls into view.
- Rich token rendering: When display mode is English, the panel builds spans for CEFR tokens and collocation tokens, applying colors and underline styles.
- Word tap handling: Tapping a recognized word triggers onAnyWordTap; tapping enriched tokens triggers onWordTap or onCollocationTap.
- Long-press selection: Triggers onTextSelection with the full cue text for external processing.

```mermaid
classDiagram
class SubtitlePanel {
+SubtitleCue[] cues
+int? activeCueIndex
+Duration position
+double subtitleHeight
+SubtitleDisplayMode displayMode
+onCueTap(index)
+onWordTap(word, meaning)
+onCollocationTap(text, meaning)
+onAnyWordTap(word)
+onTextSelection(text)
}
class SubtitleCue {
+String id
+Duration start
+Duration end
+String text
+String? nativeTranslation
+CefrToken[]? cefrTokens
+CollocationToken[]? collocationTokens
}
SubtitlePanel --> SubtitleCue : "renders"
```

**Diagram sources**
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)

**Section sources**
- [subtitle_panel.dart:70-92](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L70-L92)
- [subtitle_panel.dart:192-250](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L192-L250)
- [subtitle_panel.dart:354-432](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L354-L432)
- [subtitle_panel.dart:522-537](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L522-L537)

### Click-to-Highlight and Vocabulary Lookup
- Word tap: Any word can be tapped if onAnyWordTap is provided; enriched tokens route to specific handlers.
- Collocation tap: Collocation tokens are underlined and colored; tapping opens a detailed view via onCollocationTap.
- CEFR word tap: Words tagged with CEFR levels are highlighted; tapping invokes onWordTap with optional meaning.
- Selection: Long-pressing a cue triggers onTextSelection with the cue’s text for external dictionary or translation workflows.

```mermaid
sequenceDiagram
participant User as "User"
participant Panel as "SubtitlePanel"
participant Layout as "PlayerLayout"
participant App as "App Logic"
User->>Panel : Tap word/token
Panel->>Panel : Build recognizer for span
Panel-->>Layout : onWordTap / onCollocationTap / onAnyWordTap
Layout->>App : Open vocabulary/translation UI
App-->>Layout : Show result
```

**Diagram sources**
- [subtitle_panel.dart:354-432](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L354-L432)
- [subtitle_panel.dart:522-537](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L522-L537)
- [player_layout.dart:64-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L64-L112)

**Section sources**
- [subtitle_panel.dart:354-432](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L354-L432)
- [subtitle_panel.dart:522-537](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L522-L537)
- [player_layout.dart:64-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L64-L112)

### Subtitle Customization Options
- Display modes: English, Native, Bilingual, Hidden via SubtitleDisplayMode enum.
- Source tabs: Local subtitles vs AI-generated subtitles via SubtitleSource enum.
- Positioning: The panel uses a fixed maximum height and a progress bar indicating cue segments; scrolling aligns the active cue to the viewport center.
- Visual themes: Colors for CEFR levels and collocation types are defined; active cue highlighting uses theme colors; typography uses platform text styles.

```mermaid
flowchart TD
Mode["SubtitleDisplayMode"] --> English["English"]
Mode --> Native["Native"]
Mode --> Bilingual["Bilingual"]
Mode --> Hidden["Hidden"]
Source["SubtitleSource"] --> Local["Local"]
Source --> AI["AI"]
Theme["Visual Themes"] --> Levels["CEFR Level Colors"]
Theme --> Collocations["Collocation Type Colors"]
Theme --> ActiveHighlight["Active Cue Highlight"]
```

**Diagram sources**
- [subtitle.dart:433-435](file://platform/plugins/english_listening/lib/models/subtitle.dart#L433-L435)
- [player_layout.dart:304-437](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L304-L437)
- [subtitle_panel.dart:51-67](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L51-L67)

**Section sources**
- [subtitle.dart:433-435](file://platform/plugins/english_listening/lib/models/subtitle.dart#L433-L435)
- [player_layout.dart:304-437](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L304-L437)
- [subtitle_panel.dart:51-67](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L51-L67)

### Multi-Language Subtitle Support
- Bilingual splitting: The parser separates English and non-English lines using a CJK character ratio threshold. If no non-English lines are found, all lines are treated as English.
- Native translation field: Each cue may include a nativeTranslation string for secondary language display.
- Display modes: Users can switch between English-only, native-only, bilingual, or hidden views.

```mermaid
flowchart TD
Lines["Subtitle Lines"] --> Ratio["Compute CJK Ratio"]
Ratio --> |>= 0.3| Native["Mark as Native"]
Ratio --> |< 0.3| English["Mark as English"]
English --> JoinEN["Join English Lines"]
Native --> JoinNA["Join Native Lines"]
JoinEN --> Cue["Create SubtitleCue"]
JoinNA --> Cue
```

**Diagram sources**
- [subtitle_parser.dart (services):213-231](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L213-L231)
- [subtitle_parser.dart (services):255-271](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L255-L271)

**Section sources**
- [subtitle_parser.dart (services):213-231](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L213-L231)
- [subtitle_parser.dart (services):255-271](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L255-L271)

### Dynamic Subtitle Loading
- Provider loads cues via loadSubtitles, clears previous cues, and immediately updates the active cue based on current position.
- Layout wires cues to SubtitlePanel and exposes callbacks for user interactions.
- Source switching allows toggling between local and AI subtitles without reloading the entire player.

```mermaid
sequenceDiagram
participant Loader as "Loader"
participant Provider as "PlayerNotifier"
participant Layout as "PlayerLayout"
participant Panel as "SubtitlePanel"
Loader->>Provider : loadSubtitles(cues)
Provider->>Provider : _updateActiveCue()
Provider-->>Layout : state.cues, state.activeCueIndex
Layout->>Panel : cues, activeCueIndex
Panel->>Panel : Render and highlight
```

**Diagram sources**
- [player_provider.dart:16-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L16-L20)
- [player_provider.dart:95-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L95-L107)
- [player_layout.dart:64-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L64-L112)

**Section sources**
- [player_provider.dart:16-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L16-L20)
- [player_layout.dart:64-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L64-L112)

### Event Handling for User Interactions
- onCueTap: Navigate or focus a specific cue.
- onToggleFavorite: Mark/unmark favorite cues.
- onMemoTap / onGrammarTap: Open memorization or grammar panels for the selected cue.
- onWordTap / onCollocationTap / onAnyWordTap: Trigger vocabulary lookup or translation flows.
- onTextSelection: Capture full cue text for external tools.

**Section sources**
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [subtitle_panel.dart:192-250](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L192-L250)
- [subtitle_panel.dart:270-337](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L270-L337)
- [subtitle_panel.dart:522-537](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L522-L537)

### Examples of Custom Subtitle Providers
To integrate a custom subtitle provider:
- Implement a function that returns List<SubtitleCue> from your source (e.g., network fetch, database query).
- Call PlayerNotifier.loadSubtitles with the parsed cues.
- Ensure cues have valid start/end durations and optional nativeTranslation and enrichment tokens.
- Wire up callbacks like onWordTap and onCollocationTap in PlayerLayout to open your vocabulary UI.

Reference points:
- Model structure: [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- Provider API: [player_provider.dart:16-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L16-L20)
- Layout wiring: [player_layout.dart:83-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L83-L112)

**Section sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [player_provider.dart:16-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L16-L20)
- [player_layout.dart:83-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L83-L112)

## Dependency Analysis
Key dependencies:
- SubtitlePanel depends on SubtitleCue model and theme utilities.
- PlayerLayout depends on PlayerNotifier and SubtitlePanel.
- PlayerNotifier depends on SubtitleCue and Timer for periodic updates.
- Service parser depends on SubtitleCue model and helper functions for cleaning and splitting.

```mermaid
graph LR
M["models/subtitle.dart"] --> S["services/subtitle_parser.dart"]
M --> W["widgets/player/subtitle_panel.dart"]
P["providers/player_provider.dart"] --> M
L["screens/player/player_layout.dart"] --> W
L --> P
```

**Diagram sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [subtitle_parser.dart (services):3-55](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L3-L55)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [player_provider.dart:8-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L20)
- [player_layout.dart:15-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L15-L112)

**Section sources**
- [subtitle.dart:82-102](file://platform/plugins/english_listening/lib/models/subtitle.dart#L82-L102)
- [subtitle_parser.dart (services):3-55](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L3-L55)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [player_provider.dart:8-20](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L8-L20)
- [player_layout.dart:15-112](file://platform/plugins/english_listening/lib/screens/player/player_layout.dart#L15-L112)

## Performance Considerations
- Parsing efficiency:
  - Use the service-level parser for robustness; it includes deduplication and merging to reduce cue count.
  - For very large files, consider streaming or chunked parsing before constructing the full list.
- Rendering optimization:
  - SubtitlePanel uses ListView.builder with itemExtent for predictable layout and efficient recycling.
  - Rich token rendering builds spans per cue; avoid excessive recomputation by memoizing token lists where possible.
- State updates:
  - PlayerNotifier updates position every 100ms; ensure heavy work is offloaded from the tick callback.
  - Active cue computation scans cues linearly; for thousands of cues, consider binary search or indexing by start time.
- Memory usage:
  - Avoid retaining large intermediate strings during parsing; reuse buffers and trim aggressively.
  - Clear old cues before loading new ones to prevent memory leaks.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- No subtitles displayed:
  - Verify cues list is not empty and has valid start/end times.
  - Check display mode is not set to hidden.
- Wrong active cue highlighted:
  - Ensure position updates are flowing to PlayerNotifier.updatePosition.
  - Confirm cues are sorted and non-overlapping after post-processing.
- Word taps not triggering:
  - Ensure onAnyWordTap or enriched token handlers are wired in SubtitlePanel.
  - Check that tokens exist (cefrTokens or collocationTokens) for the cue.
- Bilingual split incorrect:
  - Adjust CJK ratio threshold logic if mixed scripts are misclassified.
  - Validate nativeTranslation presence for intended languages.

**Section sources**
- [subtitle_panel.dart:70-92](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L70-L92)
- [subtitle_panel.dart:354-432](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L354-L432)
- [subtitle_parser.dart (services):345-378](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L378)
- [player_provider.dart:95-107](file://platform/plugins/english_listening/lib/providers/player_provider.dart#L95-L107)

## Conclusion
The interactive subtitle system provides a robust foundation for synchronized, clickable, and customizable subtitles across multiple formats and languages. Its layered design enables easy extension for custom providers, enhanced vocabulary features, and optimized rendering for large datasets. By leveraging the service-level parser, Riverpod-driven state, and a well-structured UI, developers can build engaging learning experiences that adapt to user preferences and media playback.

[No sources needed since this section summarizes without analyzing specific files]