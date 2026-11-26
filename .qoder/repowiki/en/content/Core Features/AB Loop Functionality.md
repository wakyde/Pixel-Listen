# AB Loop Functionality

<cite>
**Referenced Files in This Document**
- [ab_loop_history.dart](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart)
- [control_bar.dart](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart)
- [player_screen.dart](file://platform/plugins/english_listening/lib/screens/player_screen.dart)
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
This document explains the AB loop functionality for setting start (A) and end (B) points to repeat a segment, the persistent history of saved loops across sessions, and how the UI integrates with these features. It also covers programmatic control via callbacks, keyboard shortcuts integration points, export considerations, and edge cases such as overlapping or invalid segments. Where applicable, it references the memorization scoring system integration points available in the plugin’s provider layer.

## Project Structure
The AB loop feature spans three primary areas:
- Data model and persistence for saved loop segments
- Player UI controls for setting A/B points and toggling loop playback
- Screen-level wiring that connects UI events to player state and history

```mermaid
graph TB
subgraph "UI Layer"
CB["ControlBar<br/>Set A/B, toggle loop, save/load"]
end
subgraph "State & Persistence"
AH["ABLoopHistoryNotifier<br/>Save/Load/Clear History"]
PSC["PlayerScreen<br/>Wires UI to Player State"]
end
CB --> PSC
PSC --> AH
```

**Diagram sources**
- [control_bar.dart:1-503](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L1-L503)
- [ab_loop_history.dart:1-103](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L103)
- [player_screen.dart:1-20](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L1-L20)

**Section sources**
- [control_bar.dart:1-503](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L1-L503)
- [ab_loop_history.dart:1-103](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L103)
- [player_screen.dart:1-20](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L1-L20)

## Core Components
- ABLoopEntry: Represents a saved loop segment with label, pointA, pointB, and createdAt timestamp. Supports JSON serialization for persistence.
- ABLoopHistoryNotifier: Manages an in-memory list of ABLoopEntry items, persists them using shared preferences, enforces a maximum number of entries, and exposes methods to save, remove, and clear entries.
- ControlBar: Provides user interactions to set A/B points, toggle looping, clear markers, show current loop info, display saved history, and trigger saving/loading of loops.

Key responsibilities:
- Set A/B points at the current playback position
- Toggle loop playback when both A and B are set
- Persist and restore loop history across app sessions
- Provide UI affordances to load previously saved segments

**Section sources**
- [ab_loop_history.dart:7-37](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L7-L37)
- [ab_loop_history.dart:39-98](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L39-L98)
- [control_bar.dart:7-43](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L43)
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)
- [control_bar.dart:333-358](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L333-L358)
- [control_bar.dart:360-417](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L360-L417)
- [control_bar.dart:419-451](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L419-L451)

## Architecture Overview
The AB loop workflow involves the following steps:
- User sets point A and point B via ControlBar buttons
- The parent screen updates player state with loopStart and loopEnd
- When both points are set, the user can toggle loop playback
- Saved segments are persisted via ABLoopHistoryNotifier and displayed in the UI
- Users can load a saved segment from history to quickly reapply A/B points

```mermaid
sequenceDiagram
participant U as "User"
participant CB as "ControlBar"
participant PS as "PlayerScreen"
participant AH as "ABLoopHistoryNotifier"
U->>CB : Tap "A" button
CB-->>PS : onSetLoopStart()
PS->>PS : Update playerState.loopStart
U->>CB : Tap "B" button
CB-->>PS : onSetLoopEnd()
PS->>PS : Update playerState.loopEnd
U->>CB : Tap "Loop" button
CB-->>PS : onToggleLoop()
PS->>PS : Toggle isLooping if both A and B set
U->>CB : Tap "Save" button
CB-->>PS : onSaveLoop(label)
PS->>AH : saveEntry(label, pointA, pointB)
AH->>AH : Persist to SharedPreferences
U->>CB : Tap saved item
CB-->>PS : onLoadHistory(entry)
PS->>PS : Apply entry.pointA/pointB to playerState
```

**Diagram sources**
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)
- [control_bar.dart:419-451](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L419-L451)
- [ab_loop_history.dart:69-87](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L69-L87)
- [player_screen.dart:1-20](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L1-L20)

## Detailed Component Analysis

### ABLoopEntry and ABLoopHistoryNotifier
- ABLoopEntry fields: id, label, pointA, pointB, createdAt
- Serialization: toJson/fromJson for stable storage
- ABLoopHistoryNotifier:
  - Loads history from SharedPreferences on initialization
  - Enforces maxEntries limit (default 8)
  - Methods: saveEntry, removeEntry, clearAll
  - Exposes a Riverpod provider for reactive access

```mermaid
classDiagram
class ABLoopEntry {
+string id
+string label
+Duration pointA
+Duration pointB
+DateTime createdAt
+toJson() Map
+fromJson(json) ABLoopEntry
}
class ABLoopHistoryNotifier {
-ABLoopEntry[] state
+saveEntry(label, pointA, pointB) void
+removeEntry(id) void
+clearAll() void
-_loadFromPrefs() Future
-_saveToPrefs() Future
}
ABLoopHistoryNotifier --> ABLoopEntry : "manages list of"
```

**Diagram sources**
- [ab_loop_history.dart:7-37](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L7-L37)
- [ab_loop_history.dart:39-98](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L39-L98)

**Section sources**
- [ab_loop_history.dart:7-37](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L7-L37)
- [ab_loop_history.dart:39-98](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L39-L98)

### ControlBar Integration
- Sets A/B points via callbacks onSetLoopStart/onSetLoopEnd
- Toggles loop playback via onToggleLoop when both points are set
- Clears markers via onClearLoop
- Displays current loop info (A/B timestamps and loop status)
- Presents saved loop history; tapping an item triggers onLoadHistory
- Offers a dialog to save a new loop segment with a user-provided label

```mermaid
flowchart TD
Start([User Interaction]) --> SetA["Tap 'A' to set start"]
SetA --> SetB["Tap 'B' to set end"]
SetB --> CanLoop{"Both A and B set?"}
CanLoop --> |Yes| ToggleLoop["Tap 'Loop' to enable repetition"]
CanLoop --> |No| DisableLoop["Disable 'Loop' button"]
ToggleLoop --> Save["Tap 'Save' to persist segment"]
Save --> History["View saved segments in history"]
History --> Load["Tap saved segment to apply A/B"]
Load --> End([Segment Applied])
```

**Diagram sources**
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)
- [control_bar.dart:333-358](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L333-L358)
- [control_bar.dart:360-417](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L360-L417)
- [control_bar.dart:419-451](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L419-L451)

**Section sources**
- [control_bar.dart:7-43](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L43)
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)
- [control_bar.dart:333-358](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L333-L358)
- [control_bar.dart:360-417](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L360-L417)
- [control_bar.dart:419-451](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L419-L451)

### Programmatic Loop Control
- To set A/B points programmatically, update the player state’s loopStart and loopEnd values through the parent screen’s logic.
- To toggle loop playback, call the provided onToggleLoop callback when both points are set.
- To clear markers, invoke onClearLoop.
- To save a segment, call onSaveLoop with a label; this will persist the segment via ABLoopHistoryNotifier.
- To load a segment, handle onLoadHistory with an ABLoopEntry and apply its pointA and pointB to the player state.

Example usage patterns:
- Keyboard shortcuts: Bind keys to onSetLoopStart, onSetLoopEnd, and onToggleLoop in the parent screen to allow quick A/B marking and loop toggling.
- Exporting segments: Use ABLoopEntry.toJson to serialize segments for sharing or backup. Combine multiple entries into a single payload for export.

**Section sources**
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)
- [control_bar.dart:419-451](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L419-L451)
- [ab_loop_history.dart:22-36](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L22-L36)

### Persistent History Tracking
- On app startup, ABLoopHistoryNotifier loads previously saved segments from SharedPreferences.
- Each save operation adds a new entry at the front of the list and trims to maxEntries.
- Removing or clearing entries updates the persisted list immediately.

```mermaid
flowchart TD
Init(["App Start"]) --> Load["Load history from prefs"]
Load --> HasData{"Data exists?"}
HasData --> |Yes| Restore["Restore state = list"]
HasData --> |No| Empty["state = []"]
Restore --> Ready(["Ready"])
Empty --> Ready
```

**Diagram sources**
- [ab_loop_history.dart:47-61](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L47-L61)

**Section sources**
- [ab_loop_history.dart:47-61](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L47-L61)
- [ab_loop_history.dart:69-87](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L69-L87)

### Memorization Scoring Integration
- The plugin includes a memorization provider that can be used to track learning progress within loops.
- While the AB loop itself does not directly modify scores, you can integrate scoring by:
  - Incrementing a counter each time a loop repeats
  - Recording metrics per segment (e.g., repetitions, accuracy)
  - Associating those metrics with the corresponding ABLoopEntry.id for traceability

Integration approach:
- Subscribe to loop repetition events in the player state and update memorization counters accordingly.
- Link repeated practice sessions to specific loop segments to refine spaced repetition algorithms.

Note: This section describes integration opportunities rather than direct implementation details present in the referenced files.

**Section sources**
- [ab_loop_history.dart:7-37](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L7-L37)

### Keyboard Shortcuts
- Bind your preferred keys to:
  - onSetLoopStart: mark point A at the current position
  - onSetLoopEnd: mark point B at the current position
  - onToggleLoop: enable/disable loop playback
- Ensure that shortcuts are only active when the player is focused and that they respect the current loop state (e.g., disable toggle until both A and B are set).

**Section sources**
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)

### Export Functionality
- Serialize ABLoopEntry objects using toJson to create a portable representation.
- Aggregate multiple entries into a single JSON array for export.
- For sharing, you may include metadata such as media title, author, and creation date alongside the serialized segments.

**Section sources**
- [ab_loop_history.dart:22-36](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L22-L36)

### Edge Cases and Boundary Conditions
- Overlapping loops: If a user saves multiple segments that overlap, the UI allows independent loading; ensure the player applies the most recently loaded A/B pair.
- Invalid segments: If pointA equals or exceeds pointB, disable loop playback and prompt the user to adjust markers.
- Boundary conditions: Respect total duration; clamp pointA and pointB to [0, duration].
- History limits: The notifier caps the number of saved entries; older entries are pruned automatically.

```mermaid
flowchart TD
Validate["Validate A and B"] --> CheckOrder{"A < B?"}
CheckOrder --> |No| Prompt["Prompt user to fix order"]
CheckOrder --> |Yes| Clamp["Clamp to [0, duration]"]
Clamp --> EnableLoop["Enable loop toggle"]
Prompt --> End([Exit])
EnableLoop --> End
```

**Diagram sources**
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)
- [ab_loop_history.dart:44-45](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L44-L45)

**Section sources**
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)
- [ab_loop_history.dart:44-45](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L44-L45)

## Dependency Analysis
- ControlBar depends on:
  - Player state (loopStart, loopEnd, isLooping)
  - Callbacks for setting A/B, toggling loop, clearing markers, saving/loading
  - ABLoopEntry type for history items
- ABLoopHistoryNotifier depends on:
  - SharedPreferences for persistence
  - Riverpod for state management
- PlayerScreen wires UI events to player state and history operations.

```mermaid
graph LR
CB["ControlBar"] --> PS["PlayerScreen"]
PS --> AH["ABLoopHistoryNotifier"]
AH --> SP["SharedPreferences"]
```

**Diagram sources**
- [control_bar.dart:1-503](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L1-L503)
- [ab_loop_history.dart:1-103](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L103)
- [player_screen.dart:1-20](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L1-L20)

**Section sources**
- [control_bar.dart:1-503](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L1-L503)
- [ab_loop_history.dart:1-103](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L1-L103)
- [player_screen.dart:1-20](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L1-L20)

## Performance Considerations
- History persistence uses lightweight JSON encoding/decoding; keep the number of entries small (maxEntries enforced).
- Avoid frequent writes to SharedPreferences; batch operations where possible.
- Debounce rapid A/B changes to prevent excessive UI rebuilds.
- Consider lazy-loading history if the list grows beyond typical use cases.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- History not loading:
  - Check SharedPreferences key and JSON format; verify _loadFromPrefs error handling.
- Loop not toggling:
  - Ensure both A and B are set; the UI disables the loop button otherwise.
- Saved segment not appearing:
  - Confirm saveEntry was called and that maxEntries did not prune the segment.
- Invalid segment behavior:
  - Validate A < B and clamp to valid duration boundaries before enabling loop.

**Section sources**
- [ab_loop_history.dart:47-61](file://platform/plugins/english_listening/lib/providers/ab_loop_history.dart#L47-L61)
- [control_bar.dart:230-268](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L230-L268)

## Conclusion
The AB loop feature enables precise segment repetition through intuitive UI controls and robust persistence. By integrating with the memorization scoring system, users can track learning progress within loops. The design supports programmatic control, keyboard shortcuts, and export capabilities while handling edge cases like overlapping segments and boundary conditions.

[No sources needed since this section summarizes without analyzing specific files]