# Typing & Shadowing Modes

<cite>
**Referenced Files in This Document**
- [plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [typing_screen.dart](file://platform/plugins/english_listening/lib/screens/typing_screen.dart)
- [char_diff_view.dart](file://platform/plugins/english_listening/lib/widgets/typing/char_diff_view.dart)
- [scoring.dart](file://platform/plugins/english_listening/lib/utils/scoring.dart)
- [ai_service_provider.dart](file://platform/plugins/english_listening/lib/providers/ai_service_provider.dart)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)
- [cefr_detector.dart](file://platform/plugins/english_listening/lib/services/cefr_detector.dart)
- [media_player_adapter.dart](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart)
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
This document explains the typing and shadowing modes for English listening practice, focusing on:
- Typing mode: tests comprehension by having users type what they hear with real-time feedback and accuracy scoring.
- Shadowing mode: pronunciation practice using speech recognition integration and pronunciation scoring.
- Practice session management, progress tracking, and performance analytics.
- Customizable difficulty levels and adaptive practice algorithms.
- Integration points for external speech services and customizing feedback mechanisms.
- Exporting practice results.
- Latency considerations for real-time speech processing and offline fallback strategies.

The typing mode is implemented in the codebase; the shadowing mode is described as a complementary feature that integrates speech recognition and pronunciation scoring.

## Project Structure
The relevant implementation lives under the English Listening plugin:
- Plugin entry point registers the plugin and routes to screens.
- Typing mode is implemented as a dedicated screen with media playback, cue navigation, input handling, scoring, and analysis.
- Supporting utilities include scoring, character-level diff visualization, CEFR detection, AI service provider, and media player adapter.

```mermaid
graph TB
subgraph "English Listening Plugin"
P["plugin.dart<br/>Plugin registration"]
TS["typing_screen.dart<br/>Typing mode UI + flow"]
CDV["char_diff_view.dart<br/>Character diff UI"]
SC["scoring.dart<br/>Accuracy + diffs"]
CSP["ai_service_provider.dart<br/>AI service access"]
AS["ai_service.dart<br/>Mistake analysis + dictation generation"]
CD["cefr_detector.dart<br/>CEFR token detection"]
MPA["media_player_adapter.dart<br/>Media playback abstraction"]
end
P --> TS
TS --> CDV
TS --> SC
TS --> CSP
CSP --> AS
TS --> CD
TS --> MPA
```

**Diagram sources**
- [plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [typing_screen.dart:18-1045](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L18-L1045)
- [char_diff_view.dart:6-60](file://platform/plugins/english_listening/lib/widgets/typing/char_diff_view.dart#L6-L60)
- [scoring.dart](file://platform/plugins/english_listening/lib/utils/scoring.dart)
- [ai_service_provider.dart](file://platform/plugins/english_listening/lib/providers/ai_service_provider.dart)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)
- [cefr_detector.dart](file://platform/plugins/english_listening/lib/services/cefr_detector.dart)
- [media_player_adapter.dart](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart)

**Section sources**
- [plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [typing_screen.dart:18-1045](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L18-L1045)

## Core Components
- TypingScreen: orchestrates media playback, subtitle cues, user input, scoring, mistake history, AI-driven analysis, and adaptive dictation generation.
- CharDiffView: renders character-level differences between expected and typed text.
- Scoring utilities: compute accuracy and build character diffs.
- AI Service Provider and AI Service: provide mistake analysis and generate targeted dictation sentences based on detected weak patterns.
- CEFR Detector: enriches cues with CEFR tokens for difficulty-aware features.
- Media Player Adapter: abstracts media playback and seeking behavior.

Key responsibilities:
- Real-time feedback: immediate accuracy display and visual diffs after submission.
- Session analytics: total questions, correct/incorrect counts, average accuracy, and AI-generated insights.
- Adaptive practice: generate focused dictation sentences targeting identified error patterns.

**Section sources**
- [typing_screen.dart:18-1045](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L18-L1045)
- [char_diff_view.dart:6-60](file://platform/plugins/english_listening/lib/widgets/typing/char_diff_view.dart#L6-L60)
- [scoring.dart](file://platform/plugins/english_listening/lib/utils/scoring.dart)
- [ai_service_provider.dart](file://platform/plugins/english_listening/lib/providers/ai_service_provider.dart)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)
- [cefr_detector.dart](file://platform/plugins/english_listening/lib/services/cefr_detector.dart)
- [media_player_adapter.dart](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart)

## Architecture Overview
The typing mode follows a clear pipeline from media playback to scoring and analysis:

```mermaid
sequenceDiagram
participant User as "User"
participant Screen as "TypingScreen"
participant Media as "Media Controller"
participant Score as "Scoring Utils"
participant AIProv as "AI Service Provider"
participant AISvc as "AI Service"
participant CEF as "CEFR Detector"
User->>Screen : Open typing session
Screen->>CEF : Load dictionary + detect CEFR tokens
Screen->>Media : Initialize video/audio
Screen->>Media : Seek to cue start (with lead time)
Media-->>Screen : Play cue
User->>Screen : Type answer + submit
Screen->>Score : Compute accuracy + char diffs
Screen->>Screen : Update result UI + mistake history
User->>Screen : Finish session
Screen->>AISvc : Analyze mistakes (via provider)
AISvc-->>Screen : MistakeAnalysis (patterns + suggestions)
User->>Screen : Generate adaptive dictation
Screen->>AISvc : Generate dictation (weak patterns)
AISvc-->>Screen : Dictation sentences
Screen-->>User : Show report + next steps
```

**Diagram sources**
- [typing_screen.dart:117-150](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L117-L150)
- [typing_screen.dart:174-200](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L174-L200)
- [typing_screen.dart:202-240](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L202-L240)
- [typing_screen.dart:269-305](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L269-L305)
- [typing_screen.dart:323-404](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L323-L404)

## Detailed Component Analysis

### Typing Mode
Typing mode focuses on listening comprehension:
- Cue-based playback with adjustable lead time before audio starts.
- Keyboard and touch interactions to navigate cues and submit answers.
- Immediate accuracy feedback and character-level diffs.
- Mistake history collection and AI-powered analysis.
- Adaptive dictation generation targeting weak patterns.

```mermaid
flowchart TD
Start(["Start Session"]) --> Init["Load CEFR + Prepare Media"]
Init --> PlayCue["Seek + Play Current Cue"]
PlayCue --> Input["User Types Answer"]
Input --> Submit{"Submitted?"}
Submit --> |Yes| Score["Compute Accuracy + Diffs"]
Score --> Feedback["Show Result + Visual Diff"]
Feedback --> Next{"Finish Session?"}
Next --> |No| PlayCue
Next --> |Yes| Analyze["Analyze Mistakes via AI"]
Analyze --> Report["Show Session Stats + Insights"]
Report --> Adapt{"Generate Adaptive Sentences?"}
Adapt --> |Yes| Gen["Generate Targeted Dictation"]
Gen --> End(["End"])
Adapt --> |No| End
```

**Diagram sources**
- [typing_screen.dart:117-150](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L117-L150)
- [typing_screen.dart:174-200](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L174-L200)
- [typing_screen.dart:202-240](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L202-L240)
- [typing_screen.dart:269-305](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L269-L305)
- [typing_screen.dart:323-404](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L323-L404)

Implementation highlights:
- Lead time control allows users to adjust how early playback begins relative to the cue start.
- Navigation supports previous/next cue movement and replay.
- Submission computes accuracy and builds character diffs for detailed feedback.
- Mistake history accumulates non-perfect attempts for later analysis.
- AI analysis returns patterns and suggestions; adaptive dictation generates focused practice items.

**Section sources**
- [typing_screen.dart:117-150](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L117-L150)
- [typing_screen.dart:174-200](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L174-L200)
- [typing_screen.dart:202-240](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L202-L240)
- [typing_screen.dart:269-305](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L269-L305)
- [typing_screen.dart:323-404](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L323-L404)
- [typing_screen.dart:664-690](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L664-L690)
- [typing_screen.dart:823-865](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L823-L865)
- [typing_screen.dart:949-974](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L949-L974)
- [typing_screen.dart:976-1028](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L976-L1028)

### Character-Level Feedback
The character diff view provides granular feedback:
- Correct characters are highlighted green.
- Incorrect characters are marked red with strikethrough.
- Missing characters are outlined.
- Extra characters are highlighted amber.

```mermaid
classDiagram
class CharDiffView {
+CharDiff[] diffs
+build(context) Widget
}
```

**Diagram sources**
- [char_diff_view.dart:6-60](file://platform/plugins/english_listening/lib/widgets/typing/char_diff_view.dart#L6-L60)

**Section sources**
- [char_diff_view.dart:6-60](file://platform/plugins/english_listening/lib/widgets/typing/char_diff_view.dart#L6-L60)

### Scoring and Analytics
- Accuracy calculation and normalization are handled by scoring utilities.
- Session stats include total questions, correct/incorrect counts, and average accuracy.
- Mistake analysis identifies patterns and provides actionable suggestions.
- Adaptive dictation targets weak patterns to improve specific areas.

```mermaid
flowchart TD
A["Submit Answer"] --> B["Normalize Text"]
B --> C["Compute Accuracy"]
C --> D["Build Char Diffs"]
D --> E["Update Mistake History"]
E --> F["Session Stats"]
F --> G["AI Analysis"]
G --> H["Patterns + Suggestions"]
H --> I["Adaptive Dictation Generation"]
```

**Diagram sources**
- [typing_screen.dart:202-240](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L202-L240)
- [typing_screen.dart:406-437](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L406-L437)
- [typing_screen.dart:476-555](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L476-L555)
- [typing_screen.dart:557-648](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L557-L648)

**Section sources**
- [scoring.dart](file://platform/plugins/english_listening/lib/utils/scoring.dart)
- [typing_screen.dart:202-240](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L202-L240)
- [typing_screen.dart:406-437](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L406-L437)
- [typing_screen.dart:476-555](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L476-L555)
- [typing_screen.dart:557-648](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L557-L648)

### AI-Driven Analysis and Adaptive Practice
- Mistake analysis aggregates errors into patterns and suggests improvements.
- Adaptive dictation uses identified weak patterns to generate targeted sentences.
- The AI service is accessed through a provider for dependency injection.

```mermaid
sequenceDiagram
participant Screen as "TypingScreen"
participant Provider as "AI Service Provider"
participant Service as "AI Service"
Screen->>Provider : Get AI service instance
Screen->>Service : analyzeMistakes(mistakeHistory)
Service-->>Screen : MistakeAnalysis
Screen->>Service : generateDictation(sourceSentences, weakPatterns, count)
Service-->>Screen : List~DictationSentence~
```

**Diagram sources**
- [typing_screen.dart:269-305](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L269-L305)
- [ai_service_provider.dart](file://platform/plugins/english_listening/lib/providers/ai_service_provider.dart)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)

**Section sources**
- [typing_screen.dart:269-305](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L269-L305)
- [ai_service_provider.dart](file://platform/plugins/english_listening/lib/providers/ai_service_provider.dart)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)

### CEFR Detection and Difficulty Awareness
- CEFR tokens are computed per cue to support difficulty-aware features.
- This enables future adaptive difficulty selection and content filtering.

```mermaid
flowchart TD
Cues["Subtitle Cues"] --> Detect["CEFR Detector.detect()"]
Detect --> Enrich["Attach cefrTokens to Cues"]
Enrich --> Use["Use for difficulty-aware features"]
```

**Diagram sources**
- [typing_screen.dart:161-172](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L161-L172)
- [cefr_detector.dart](file://platform/plugins/english_listening/lib/services/cefr_detector.dart)

**Section sources**
- [typing_screen.dart:161-172](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L161-L172)
- [cefr_detector.dart](file://platform/plugins/english_listening/lib/services/cefr_detector.dart)

### Shadowing Mode (Pronunciation Practice)
Shadowing mode complements typing by focusing on pronunciation:
- Speech recognition captures spoken output while playing target audio.
- Pronunciation scoring compares recognized text against reference transcripts.
- Real-time feedback indicates fluency, accuracy, and pacing.
- Integration points allow plugging in external speech services (e.g., platform STT or cloud APIs).

Conceptual flow:

```mermaid
flowchart TD
S0["Start Shadowing Session"] --> S1["Load Reference Audio + Transcript"]
S1 --> S2["Play Audio + Start Recording"]
S2 --> S3["Speech Recognition Stream"]
S3 --> S4["Compare Recognized vs Reference"]
S4 --> S5["Compute Pronunciation Score"]
S5 --> S6["Provide Real-Time Feedback"]
S6 --> S7{"Continue Practicing?"}
S7 --> |Yes| S2
S7 --> |No| S8["Summarize Results"]
```

[No sources needed since this diagram shows conceptual workflow, not actual code structure]

Integration guidance:
- Replace local STT with external providers by implementing a speech recognition interface.
- Normalize inputs and handle platform-specific permissions for microphone access.
- Cache transcripts locally for offline scenarios.

Customization options:
- Adjust sensitivity thresholds for recognition.
- Configure scoring weights for phoneme accuracy, fluency, and timing.
- Provide visual overlays for pacing and pause detection.

Offline fallback:
- Use pre-downloaded transcripts and local scoring heuristics when network is unavailable.
- Queue results and sync when connectivity resumes.

[No sources needed since this section provides general guidance]

## Dependency Analysis
The typing mode depends on several modules:
- UI components depend on scoring and diff visualization.
- Playback relies on a media controller abstraction.
- Analysis and adaptive practice rely on an AI service accessed via a provider.
- CEFR detection enriches cues for difficulty-aware features.

```mermaid
graph LR
TS["TypingScreen"] --> SC["Scoring Utils"]
TS --> CDV["CharDiffView"]
TS --> MPA["Media Player Adapter"]
TS --> CSP["AI Service Provider"]
CSP --> AS["AI Service"]
TS --> CD["CEFR Detector"]
```

**Diagram sources**
- [typing_screen.dart:18-1045](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L18-L1045)
- [char_diff_view.dart:6-60](file://platform/plugins/english_listening/lib/widgets/typing/char_diff_view.dart#L6-L60)
- [scoring.dart](file://platform/plugins/english_listening/lib/utils/scoring.dart)
- [ai_service_provider.dart](file://platform/plugins/english_listening/lib/providers/ai_service_provider.dart)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)
- [cefr_detector.dart](file://platform/plugins/english_listening/lib/services/cefr_detector.dart)
- [media_player_adapter.dart](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart)

**Section sources**
- [typing_screen.dart:18-1045](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L18-L1045)

## Performance Considerations
Real-time speech and media processing require careful attention to latency:
- Media seek and play should be optimized to minimize startup delay; use lead time to align playback with user readiness.
- Debounce submissions to avoid excessive scoring calls during rapid typing.
- Batch AI requests where possible; cache analysis results per session.
- For shadowing mode, stream recognition results incrementally but throttle UI updates to prevent jank.
- Preload transcripts and models to reduce cold-start latency.
- Implement backpressure for long sessions to avoid memory growth.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Video initialization failure: check file paths, network connectivity, and permissions; retry initialization.
- No valid cues: ensure subtitles contain non-empty, non-punctuation text; filter out invalid cues.
- Recognition failures in shadowing mode: verify microphone permissions, network availability, and STT provider configuration.
- High latency: reduce lead time, disable unnecessary animations, and optimize media loading strategies.
- Inaccurate scoring: normalize text consistently and review diff logic for edge cases.

Operational tips:
- Use keyboard shortcuts for faster navigation and submission.
- Replay cues to reinforce difficult segments.
- Review AI analysis and suggestions to focus practice.

**Section sources**
- [typing_screen.dart:117-150](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L117-L150)
- [typing_screen.dart:99-108](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L99-L108)
- [typing_screen.dart:664-690](file://platform/plugins/english_listening/lib/screens/typing_screen.dart#L664-L690)

## Conclusion
The typing mode provides a robust framework for listening comprehension practice with immediate feedback, accurate scoring, and AI-driven insights. It supports adaptive practice by generating targeted dictation sentences based on identified weaknesses. The shadowing mode, while conceptual here, outlines a path for pronunciation practice with speech recognition integration and customizable scoring. Together, these modes enable comprehensive language learning workflows with extensible architecture, clear analytics, and practical performance optimizations.

[No sources needed since this section summarizes without analyzing specific files]