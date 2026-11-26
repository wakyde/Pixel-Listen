# Playback Controls

<cite>
**Referenced Files in This Document**
- [settings_screen.dart](file://platform/plugins/english_listening/lib/screens/settings_screen.dart)
- [control_bar.dart](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart)
- [player_screen.dart](file://platform/plugins/english_listening/lib/screens/player_screen.dart)
- [player_keyboard.dart](file://platform/plugins/english_listening/lib/screens/player/player_keyboard.dart)
- [subtitle_panel.dart](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart)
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
This document explains the playback controls for the English listening player, focusing on:
- Speed adjustment from 0.5x to 2x with real-time audio resampling
- Subtitle visibility toggles and persistence
- Progress tracking with timeline scrubbing and chapter markers
- Keyboard shortcuts and accessibility features
- Custom control layouts, platform media keys integration, and cross-screen state synchronization
- Performance considerations for high-speed playback and subtitle timing accuracy

The implementation is built with Flutter and uses a provider-based state model to keep UI components synchronized across screens.

## Project Structure
Playback controls are implemented across several focused files:
- Player screen orchestrates media lifecycle, keyboard input, and state updates
- Control bar provides play/pause, seek, loop, speed selection, and silent skip toggle
- Subtitle panel renders cues, progress segments, and display modes
- Settings screen persists playback preferences including speed
- Keyboard handler maps key events to playback actions

```mermaid
graph TB
subgraph "Player Screen"
PS["player_screen.dart"]
PK["player_keyboard.dart"]
end
subgraph "UI Widgets"
CB["control_bar.dart"]
SP["subtitle_panel.dart"]
end
subgraph "Settings"
SS["settings_screen.dart"]
end
PS --> CB
PS --> SP
PS --> PK
SS --> PS
```

**Diagram sources**
- [player_screen.dart:39-179](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L39-L179)
- [control_bar.dart:7-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L74)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [settings_screen.dart:6-128](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L6-L128)
- [player_keyboard.dart:4-24](file://platform/plugins/english_listening/lib/screens/player/player_keyboard.dart#L4-L24)

**Section sources**
- [player_screen.dart:39-179](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L39-L179)
- [control_bar.dart:7-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L74)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [settings_screen.dart:6-128](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L6-L128)
- [player_keyboard.dart:4-24](file://platform/plugins/english_listening/lib/screens/player/player_keyboard.dart#L4-L24)

## Core Components
- PlayerScreen: Initializes media controller, manages subtitle loading, handles video updates, loop boundaries, silent skip, and history recording. It wires keyboard inputs and delegates playback actions to the media controller while updating shared state.
- ControlBar: Renders seek slider, play/pause, AB loop controls, speed picker, and optional silent skip toggle. It exposes callbacks for seeking, looping, and speed changes.
- SubtitlePanel: Displays subtitles with progress segments, supports multiple display modes (hidden, native, bilingual, english), and scrolls to active cue.
- SettingsScreen: Persists playback speed and other user preferences using SharedPreferences.
- PlayerKeyboardHandler: Maps keyboard events to playback operations like play/pause, seek steps, previous/next cue, escape handling, and back navigation.

**Section sources**
- [player_screen.dart:59-179](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L59-L179)
- [control_bar.dart:7-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L74)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [settings_screen.dart:50-128](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L50-L128)
- [player_keyboard.dart:4-24](file://platform/plugins/english_listening/lib/screens/player/player_keyboard.dart#L4-L24)

## Architecture Overview
The playback system follows a unidirectional data flow:
- User interactions occur in ControlBar and via keyboard
- PlayerScreen receives callbacks and updates the media controller and shared state
- SubtitlePanel reflects current position and active cue index
- Settings persist playback preferences that influence behavior

```mermaid
sequenceDiagram
participant User as "User"
participant CB as "ControlBar"
participant PS as "PlayerScreen"
participant MC as "MediaController"
participant SP as "SubtitlePanel"
User->>CB : Tap Play/Pause or Seek
CB-->>PS : onPlayPause / onSeek(position)
PS->>MC : play() / pause() / seekTo(position)
MC-->>PS : value updated (position, duration)
PS->>SP : updatePosition(position)
SP-->>User : Updated progress and active cue
```

**Diagram sources**
- [control_bar.dart:76-118](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L76-L118)
- [player_screen.dart:347-358](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L347-L358)
- [subtitle_panel.dart:127-157](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L127-L157)

## Detailed Component Analysis

### Speed Adjustment (0.5x to 2x)
- The settings screen defines allowed speeds and persists the selected playback speed.
- The control bar shows the current speed and opens a bottom sheet to select a new speed.
- The player screen applies speed changes through the media controller’s rate property.

Key behaviors:
- Allowed speeds: 0.5, 0.75, 1.0, 1.25, 1.5, 2.0
- Persistence: playbackSpeed stored in SharedPreferences
- Real-time resampling: applied by setting the media controller’s rate

```mermaid
flowchart TD
Start(["Open Speed Picker"]) --> ShowOptions["Show options: 0.5x..2.0x"]
ShowOptions --> SelectSpeed{"User selects speed"}
SelectSpeed --> ApplySpeed["Apply speed to media controller"]
ApplySpeed --> PersistSpeed["Persist speed in settings"]
PersistSpeed --> End(["Updated playback speed"])
```

**Diagram sources**
- [control_bar.dart:283-331](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L283-L331)
- [settings_screen.dart:117-121](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L117-L121)
- [settings_screen.dart:134-174](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L134-L174)

**Section sources**
- [control_bar.dart:283-331](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L283-L331)
- [settings_screen.dart:117-121](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L117-L121)
- [settings_screen.dart:134-174](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L134-L174)

### Subtitle Visibility Toggles and Persistence
- SubtitlePanel supports four display modes: hidden, native, bilingual, english.
- The active mode determines which text is shown and whether rich tokens are rendered.
- While the snippet does not show explicit persistence for display mode, it can be integrated similarly to playback speed using SharedPreferences.

Behavior highlights:
- Hidden mode returns null display text
- Native mode shows translation if available
- Bilingual mode shows both English and native when available
- English mode shows English text with rich token highlighting

```mermaid
flowchart TD
ModeSelect["Select display mode"] --> CheckMode{"Mode?"}
CheckMode --> |Hidden| Hide["Return null display text"]
CheckMode --> |Native| ShowNative["Show native translation or fallback"]
CheckMode --> |Bilingual| ShowBi["Show English + native"]
CheckMode --> |English| ShowEn["Show English with tokens"]
Hide --> Render["Render empty or placeholder"]
ShowNative --> Render
ShowBi --> Render
ShowEn --> Render
```

**Diagram sources**
- [subtitle_panel.dart:252-268](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L252-L268)

**Section sources**
- [subtitle_panel.dart:252-268](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L252-L268)

### Progress Tracking, Timeline Scrubbing, and Chapter Markers
- ControlBar renders a seek slider that calculates progress from current position and total duration.
- SubtitlePanel draws a segmented progress bar where each segment represents a subtitle cue’s start and end times.
- The active cue index is used to highlight the current segment and scroll into view.

Timeline scrubbing:
- Slider onChanged computes target milliseconds and calls onSeek
- PlayerScreen seeks to the requested position

Chapter markers:
- Each subtitle cue acts as a chapter marker; segments are positioned proportionally along the progress bar

```mermaid
flowchart TD
Update["Video position updates"] --> CalcProgress["Compute progress = position/duration"]
CalcProgress --> SeekSlider["Update seek slider value"]
SeekSlider --> OnChange{"User drags slider"}
OnChange --> TargetMs["Calculate target milliseconds"]
TargetMs --> Seek["Call onSeek(targetMs)"]
Seek --> MediaSeek["MediaController.seekTo(target)"]
MediaSeek --> SegmentHighlight["Highlight active cue segment"]
SegmentHighlight --> ScrollActive["Scroll to active cue"]
```

**Diagram sources**
- [control_bar.dart:76-118](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L76-L118)
- [subtitle_panel.dart:127-177](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L127-L177)
- [player_screen.dart:433-435](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L433-L435)

**Section sources**
- [control_bar.dart:76-118](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L76-L118)
- [subtitle_panel.dart:127-177](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L127-L177)
- [player_screen.dart:433-435](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L433-L435)

### Keyboard Shortcuts and Accessibility
- PlayerKeyboardHandler maps:
  - Space: play/pause
  - Arrow Left/Right: seek backward/forward by fixed step
  - Arrow Up/Down: previous/next cue
  - Escape: pause if playing, otherwise navigate back
- The player screen wires these handlers and ensures text input fields do not intercept shortcuts.

Accessibility considerations:
- Tooltips on buttons provide context for actions
- Focus-aware handling prevents conflicts with text editing widgets

```mermaid
sequenceDiagram
participant Key as "Keyboard"
participant PK as "PlayerKeyboardHandler"
participant PS as "PlayerScreen"
participant MC as "MediaController"
Key->>PK : Space pressed
PK-->>PS : onPlayPause()
PS->>MC : play()/pause()
Key->>PK : ArrowLeft pressed
PK-->>PS : onSeekBack5s()
PS->>MC : seekTo(position - step)
Key->>PK : ArrowUp pressed
PK-->>PS : onPreviousCue()
PS->>PS : jump to previous cue
```

**Diagram sources**
- [player_keyboard.dart:31-68](file://platform/plugins/english_listening/lib/screens/player/player_keyboard.dart#L31-L68)
- [player_screen.dart:88-107](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L88-L107)

**Section sources**
- [player_keyboard.dart:31-68](file://platform/plugins/english_listening/lib/screens/player/player_keyboard.dart#L31-L68)
- [player_screen.dart:88-107](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L88-L107)

### Custom Control Layouts
- ControlBar adapts between compact and expanded layouts based on screen width.
- Compact layout groups essential controls and secondary actions in two rows.
- Expanded layout distributes controls across a single row with spacers.

Layout decisions:
- Width threshold determines layout variant
- Conditional rendering of cue navigation and save loop button

```mermaid
flowchart TD
Build["Build ControlBar"] --> CheckWidth{"Width < 600?"}
CheckWidth --> |Yes| Compact["Render compact controls"]
CheckWidth --> |No| Expanded["Render expanded controls"]
Compact --> ActionsCompact["Play/Pause, Loop, Speed, Cue Nav, Save Loop"]
Expanded --> ActionsExpanded["Play/Pause, Cue Nav, Loop, Save Loop, Silent Skip, Speed"]
```

**Diagram sources**
- [control_bar.dart:46-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L46-L74)
- [control_bar.dart:120-218](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L120-L218)

**Section sources**
- [control_bar.dart:46-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L46-L74)
- [control_bar.dart:120-218](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L120-L218)

### Platform-Specific Media Keys Integration
- The current implementation focuses on Flutter keyboard events rather than platform-specific media key APIs.
- To integrate platform media keys (e.g., macOS media keys), extend the event handling layer to listen to platform channels and map them to existing callbacks (play/pause, seek, next/previous cue).

Recommendation:
- Add a platform media key listener that invokes PlayerKeyboardHandler methods
- Ensure focus rules remain consistent with text input handling

[No sources needed since this section provides general guidance]

### State Synchronization Across Screens
- PlayerScreen updates shared state via providers when video position changes.
- SubtitlePanel reacts to active cue index and position to highlight segments and scroll.
- SettingsScreen persists playback speed, ensuring consistency across app launches.

Synchronization points:
- Video update listener triggers position updates
- Loop boundary checks adjust playback position
- History recording tracks progress periodically

```mermaid
graph LR
VC["Video Controller Listener"] --> PS["PlayerScreen.updatePosition"]
PS --> Provider["Shared PlayerState"]
Provider --> SP["SubtitlePanel.activeCueIndex"]
Provider --> CB["ControlBar.playbackSpeed"]
SS["SettingsScreen.playbackSpeed"] --> Provider
```

**Diagram sources**
- [player_screen.dart:347-358](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L347-L358)
- [settings_screen.dart:117-121](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L117-L121)
- [control_bar.dart:283-331](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L283-L331)

**Section sources**
- [player_screen.dart:347-358](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L347-L358)
- [settings_screen.dart:117-121](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L117-L121)
- [control_bar.dart:283-331](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L283-L331)

## Dependency Analysis
Components interact through well-defined interfaces:
- PlayerScreen depends on MediaController for playback and on providers for state
- ControlBar depends on callbacks provided by PlayerScreen
- SubtitlePanel depends on cues, active cue index, and position
- SettingsScreen persists preferences consumed by PlayerScreen and ControlBar

```mermaid
graph TB
PS["PlayerScreen"] --> MC["MediaController"]
PS --> CB["ControlBar"]
PS --> SP["SubtitlePanel"]
SS["SettingsScreen"] --> PS
```

**Diagram sources**
- [player_screen.dart:59-179](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L59-L179)
- [control_bar.dart:7-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L74)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [settings_screen.dart:50-128](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L50-L128)

**Section sources**
- [player_screen.dart:59-179](file://platform/plugins/english_listening/lib/screens/player_screen.dart#L59-L179)
- [control_bar.dart:7-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L7-L74)
- [subtitle_panel.dart:7-45](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L7-L45)
- [settings_screen.dart:50-128](file://platform/plugins/english_listening/lib/screens/settings_screen.dart#L50-L128)

## Performance Considerations
- High-speed playback:
  - Use media controller rate changes sparingly; very high rates may affect audio quality and CPU usage
  - Avoid excessive rebuilds by minimizing setState calls during rapid position updates
- Subtitle timing accuracy:
  - Segment rendering should compute positions based on cue start/end times without recalculating unnecessarily
  - Prefer immutable data structures for cues to reduce diffing overhead
- Silent skip logic:
  - Debounce timers to avoid frequent seeks; ensure only forward movement triggers skips
- History recording:
  - Throttle periodic saves to balance accuracy and performance

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Speed picker not applying:
  - Verify onSpeedChanged callback is provided and invoked
  - Confirm settings persistence updates playbackSpeed
- Seek slider not responding:
  - Ensure onSeek callback is wired and MediaController.seekTo is called
- Subtitles not visible:
  - Check display mode is not set to hidden
  - Validate cues list is non-empty and active cue index is correct
- Keyboard shortcuts not working:
  - Ensure focus node is attached and not inside an editable text field
  - Confirm handleKeyEvent is registered and returns handled for expected keys

**Section sources**
- [control_bar.dart:283-331](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L283-L331)
- [control_bar.dart:76-118](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L76-L118)
- [subtitle_panel.dart:252-268](file://platform/plugins/english_listening/lib/widgets/player/subtitle_panel.dart#L252-L268)
- [player_keyboard.dart:31-68](file://platform/plugins/english_listening/lib/screens/player/player_keyboard.dart#L31-L68)

## Conclusion
The playback controls combine a responsive UI with robust state management:
- Speed adjustment is user-configurable and persisted
- Subtitle visibility supports multiple modes for different learning needs
- Progress tracking integrates timeline scrubbing and cue-based chapter markers
- Keyboard shortcuts enhance accessibility and efficiency
- Custom layouts adapt to device sizes, and state synchronization ensures consistency across screens
- Performance best practices help maintain smooth playback even at higher speeds

[No sources needed since this section summarizes without analyzing specific files]