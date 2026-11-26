# SM2 Algorithm Implementation

<cite>
**Referenced Files in This Document**
- [sm2.dart](file://platform/plugins/flashcards/lib/utils/sm2.dart)
- [sm2_test.dart](file://platform/plugins/flashcards/test/sm2_test.dart)
- [flashcard_service.dart](file://platform/plugins/flashcards/lib/services/flashcard_service.dart)
- [review_screen.dart](file://platform/plugins/flashcards/lib/screens/review_screen.dart)
- [plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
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
10. [Appendices](#appendices)

## Introduction
This document explains the SM2 (Spaced Memory 2) algorithm implementation used by the flashcards plugin to schedule reviews and optimize long-term retention. It covers spaced repetition principles, the mathematical model for interval calculation and ease factor adjustment, card state management, integration with the scheduling engine, and customization options for tuning learning behavior.

## Project Structure
The SM2 implementation is part of the flashcards plugin:
- Algorithm logic resides in a dedicated utility module.
- The review screen integrates user ratings with the algorithm and persists results.
- A service layer manages due cards, review history, and synchronization.
- The plugin entry point wires up the UI screens and notifications.

```mermaid
graph TB
subgraph "Flashcards Plugin"
A["Review Screen<br/>User interaction"]
B["SM2 Utility<br/>Algorithm core"]
C["Flashcard Service<br/>Scheduling & persistence"]
D["Plugin Entry<br/>Navigation & setup"]
end
A --> B
A --> C
C --> B
D --> A
```

**Diagram sources**
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)
- [flashcard_service.dart:57-185](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L185)
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

**Section sources**
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [flashcard_service.dart:57-84](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L84)

## Core Components
- Sm2Algorithm: Pure function that computes next review interval, ease factor, and review count based on user rating and current card state.
- Sm2Result: Immutable result object carrying computed values and next review timestamp.
- FlashcardService: Orchestrates due-card retrieval, review recording, and data persistence; integrates SM2 via Sm2Result.
- ReviewScreen: Presents due cards, collects user ratings, calls SM2, and persists outcomes.

Key responsibilities:
- Spaced repetition math: interval scaling and ease factor clamping.
- State tracking: reviewCount, easeFactor, interval, nextReviewAt.
- Scheduling: query cards where nextReviewAt is due.
- Persistence: store review events and updated card state.

**Section sources**
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)
- [flashcard_service.dart:8-202](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L202)
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)

## Architecture Overview
The system follows a layered design:
- Presentation layer (ReviewScreen) captures user performance.
- Algorithm layer (Sm2Algorithm) calculates optimal intervals.
- Service layer (FlashcardService) handles persistence and sync.
- Database stores card state and review history.

```mermaid
sequenceDiagram
participant User as "User"
participant UI as "ReviewScreen"
participant Algo as "Sm2Algorithm"
participant DB as "AppDatabase"
participant Svc as "FlashcardService"
User->>UI : Rate card (0-3)
UI->>Algo : compute(rating, interval, easeFactor, reviewCount, now)
Algo-->>UI : Sm2Result(interval, easeFactor, reviewCount, nextReviewAt)
UI->>DB : Insert review event
UI->>DB : Update card state with Sm2Result
UI->>Svc : Schedule daily review notification
Note over UI,DB : Due cards are selected by nextReviewAt <= now
```

**Diagram sources**
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)
- [sm2.dart:4-56](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L56)
- [flashcard_service.dart:57-84](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L84)

## Detailed Component Analysis

### SM2 Algorithm (Sm2Algorithm)
The algorithm implements a simplified SM2 variant with four rating levels:
- Rating 0 (Forgot): Reset interval to 0; reduce ease factor with a minimum bound.
- Rating 1 (Hard): Halve the interval (minimum 1 day); reduce ease factor slightly.
- Rating 2 (Good): Advance interval using standard rules; keep ease factor unchanged.
- Rating 3 (Easy): Boost interval significantly; increase ease factor.

Mathematical foundation:
- Interval update depends on current interval, ease factor, and rating.
- Ease factor adjustments are bounded below to prevent instability.
- Next review date is computed from current time plus rounded interval days.

Complexity:
- Time: O(1) per computation.
- Space: O(1).

Error handling:
- Validates rating range.
- Clamps ease factor to a minimum threshold.

```mermaid
flowchart TD
Start(["compute(rating, interval, easeFactor, reviewCount, now)"]) --> Validate["Validate rating in [0..3]"]
Validate --> Branch{"Rating"}
Branch --> |0| R0["interval = 0<br/>easeFactor = clampMin(easeFactor - 0.2, 1.3)"]
Branch --> |1| R1["interval = clampMin(interval * 0.5, 1)<br/>easeFactor = clampMin(easeFactor - 0.15, 1.3)"]
Branch --> |2| R2{"interval == 0?"}
R2 --> |Yes| R2a["interval = 1"]
R2 --> |No| R2b{"interval == 1?"}
R2b --> |Yes| R2c["interval = 3"]
R2b --> |No| R2d["interval = interval * easeFactor"]
R2a --> R2e["easeFactor unchanged"]
R2c --> R2e
R2d --> R2e
Branch --> |3| R3{"interval == 0?"}
R3 --> |Yes| R3a["interval = 1"]
R3 --> |No| R3b["interval = (interval + 1) * easeFactor * 1.3"]
R3a --> R3c["easeFactor += 0.15"]
R3b --> R3c
R0 --> Next["nextReviewAt = now + round(interval) days"]
R1 --> Next
R2e --> Next
R3c --> Next
Next --> End(["return Sm2Result"])
```

**Diagram sources**
- [sm2.dart:4-56](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L56)
- [sm2.dart:58-60](file://platform/plugins/flashcards/lib/utils/sm2.dart#L58-L60)

**Section sources**
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)

### Card State Management
Card state includes:
- reviewCount: Number of reviews performed.
- easeFactor: Difficulty multiplier influencing future intervals.
- interval: Days until next review.
- nextReviewAt: Scheduled timestamp for next presentation.

Persistence:
- Review events are stored separately for auditability.
- Card fields are updated atomically after each review.

Integration points:
- FlashcardService.getDueCards selects cards where nextReviewAt <= now.
- FlashcardService.recordReview writes both review event and updated card state.

```mermaid
classDiagram
class FlashcardData {
+string id
+string frontText
+string backAnswer
+string? frontHint
+string? backMeaning
+string? backOriginal
+string? mediaFilePath
+double? mediaTime
+string? cueId
+string? sourceTitle
+string? tags
+int reviewCount
+DateTime nextReviewAt
+double easeFactor
+double interval
+bool aiGenerated
+DateTime createdAt
+DateTime updatedAt
}
class Sm2Result {
+double interval
+double easeFactor
+int reviewCount
+DateTime nextReviewAt
}
class FlashcardService {
+getDueCards() FlashcardData[]
+recordReview(flashcardId, rating, sm2Result) void
}
FlashcardService --> FlashcardData : "persists"
FlashcardService --> Sm2Result : "uses"
```

**Diagram sources**
- [flashcard_service.dart:204-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L204-L267)
- [sm2.dart:63-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L63-L75)
- [flashcard_service.dart:158-185](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L158-L185)

**Section sources**
- [flashcard_service.dart:57-185](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L185)
- [flashcard_service.dart:204-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L204-L267)

### Integration with Scheduling Engine
The scheduling engine determines when to present cards:
- Due cards are retrieved by querying nextReviewAt <= now.
- Results are ordered by ascending nextReviewAt to prioritize earliest due cards.
- After rating, the next review timestamp is recalculated and persisted.

```mermaid
sequenceDiagram
participant UI as "ReviewScreen"
participant DB as "AppDatabase"
participant Svc as "FlashcardService"
UI->>DB : Query cards where nextReviewAt <= now
DB-->>UI : List of due cards
UI->>UI : Present card to user
UI->>UI : Collect rating (0-3)
UI->>DB : Persist review event
UI->>DB : Update card with new interval/easeFactor/nextReviewAt
UI->>Svc : Schedule daily review notification
```

**Diagram sources**
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)
- [flashcard_service.dart:57-84](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L84)

**Section sources**
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [flashcard_service.dart:57-84](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L84)

### Code Examples: Calculating Optimal Review Intervals
Below are example scenarios demonstrating how to compute optimal intervals based on user performance ratings. These examples map directly to test cases validating the algorithm’s behavior.

- Forgot (rating 0): Resets interval to 0 and reduces ease factor with a lower bound.
- Hard (rating 1): Reduces interval to half (minimum 1 day) and slightly lowers ease factor.
- Good (rating 2): Advances interval according to initial or subsequent intervals; ease factor remains unchanged.
- Easy (rating 3): Significantly increases interval and raises ease factor.

Reference paths:
- [sm2_test.dart:8-20](file://platform/plugins/flashcards/test/sm2_test.dart#L8-L20)
- [sm2_test.dart:22-34](file://platform/plugins/flashcards/test/sm2_test.dart#L22-L34)
- [sm2_test.dart:36-75](file://platform/plugins/flashcards/test/sm2_test.dart#L36-L75)
- [sm2_test.dart:77-103](file://platform/plugins/flashcards/test/sm2_test.dart#L77-L103)

These tests validate:
- Interval progression across multiple good ratings.
- Ease factor bounds and increments.
- Full SM2 progression sequence.

**Section sources**
- [sm2_test.dart:8-103](file://platform/plugins/flashcards/test/sm2_test.dart#L8-L103)
- [sm2_test.dart:139-189](file://platform/plugins/flashcards/test/sm2_test.dart#L139-L189)

### Customization Options and Tuning Strategies
Current parameters:
- Rating scale: 0–3 (forgot, hard, good, easy).
- Ease factor minimum: 1.3.
- Initial ease factor: 2.5 (used when creating new cards).
- Interval multipliers:
  - Good: uses current interval and ease factor.
  - Easy: applies additional boost factor.

Tuning strategies:
- Adjust ease factor increments/decrements to match desired difficulty sensitivity.
- Modify interval multipliers to accelerate or decelerate spacing growth.
- Introduce caps or floors for intervals to control review frequency extremes.
- Add per-card or per-user parameter overrides if needed.

Note: The current implementation does not expose configuration endpoints; changes require code modifications to constants and formulas.

**Section sources**
- [sm2.dart:4-56](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L56)
- [flashcard_service.dart:136-156](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L136-L156)

## Dependency Analysis
The components interact as follows:
- ReviewScreen depends on Sm2Algorithm for interval calculations and on AppDatabase for persistence.
- FlashcardService depends on Sm2Algorithm indirectly through Sm2Result usage and on AppDatabase for queries and updates.
- Plugin entry point initializes UI and notification services.

```mermaid
graph LR
ReviewScreen["ReviewScreen"] --> Sm2Algorithm["Sm2Algorithm"]
ReviewScreen --> AppDatabase["AppDatabase"]
FlashcardService["FlashcardService"] --> AppDatabase
FlashcardService --> Sm2Result["Sm2Result"]
PluginEntry["Plugin Entry"] --> ReviewScreen
```

**Diagram sources**
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)
- [flashcard_service.dart:57-185](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L185)
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

**Section sources**
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)
- [flashcard_service.dart:57-185](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L185)
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

## Performance Considerations
- Algorithm computation is constant time and negligible overhead.
- Database queries for due cards are filtered by nextReviewAt and ordered by timestamp; ensure indexes exist on nextReviewAt for large datasets.
- Batch operations are not used; consider batching updates during high-frequency review sessions.
- Notification scheduling occurs post-review; avoid redundant scheduling by coalescing notifications if necessary.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Invalid rating errors: Ensure rating is within 0–3 before calling the algorithm.
- Ease factor anomalies: Verify clamping logic prevents values below the minimum bound.
- No due cards: Check nextReviewAt timestamps and database consistency.
- Sync failures: Inspect network calls and error handling in service layer.

Relevant code paths:
- Rating validation and error throwing.
- Ease factor clamping.
- Due card selection and ordering.
- Error handling in review flow.

**Section sources**
- [sm2.dart:11-11](file://platform/plugins/flashcards/lib/utils/sm2.dart#L11-L11)
- [sm2.dart:58-60](file://platform/plugins/flashcards/lib/utils/sm2.dart#L58-L60)
- [flashcard_service.dart:57-84](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L84)
- [review_screen.dart:481-486](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L481-L486)

## Conclusion
The SM2 implementation provides a straightforward, efficient spaced repetition engine tailored for flashcard reviews. It balances simplicity with effective learning optimization through adjustable ease factors and interval scaling. The integration with the scheduling engine ensures timely presentation of due cards, while the service layer maintains robust state management and persistence. Future enhancements can introduce configurable parameters and advanced tuning strategies to accommodate diverse learning patterns.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### API Reference: Sm2Algorithm.compute
Inputs:
- rating: Integer 0–3 representing user performance.
- interval: Current interval in days.
- easeFactor: Current ease factor.
- reviewCount: Number of previous reviews.
- now: Current timestamp.

Outputs:
- interval: New interval in days.
- easeFactor: Updated ease factor.
- reviewCount: Incremented review count.
- nextReviewAt: Next scheduled review timestamp.

Usage references:
- [sm2.dart:4-56](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L56)
- [review_screen.dart:448-455](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L455)

**Section sources**
- [sm2.dart:4-56](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L56)
- [review_screen.dart:448-455](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L455)