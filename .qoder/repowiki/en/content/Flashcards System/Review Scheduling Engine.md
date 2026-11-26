# Review Scheduling Engine

<cite>
**Referenced Files in This Document**
- [plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [sm2.dart](file://platform/plugins/flashcards/lib/utils/sm2.dart)
- [notification_service.dart](file://platform/plugins/flashcards/lib/services/notification_service.dart)
- [flashcard_service.dart](file://platform/plugins/flashcards/lib/services/flashcard_service.dart)
- [flashcards_api_service.dart](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart)
- [sm2_test.dart](file://platform/plugins/flashcards/test/sm2_test.dart)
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
This document explains the review scheduling engine that manages optimal study sessions for flashcards. It integrates a spaced repetition algorithm (SM-2) with local scheduling and notifications to deliver timely reviews. The engine:
- Computes next review times using SM-2 based on user ratings.
- Retrieves due cards from local storage.
- Schedules daily reminders when cards are due.
- Records reviews locally and optionally syncs them to a server.
- Provides basic statistics and card management screens.

The documentation covers architecture, data flows, processing logic, integration points, error handling, performance characteristics, and configuration options.

## Project Structure
The review scheduling engine is implemented within the Flashcards plugin. Key modules include:
- Plugin entry point and home screen navigation
- SM-2 algorithm implementation
- Notification service for daily reminders
- Flashcard service for CRUD operations and due-card queries
- API service for server synchronization

```mermaid
graph TB
subgraph "Flashcards Plugin"
P["plugin.dart<br/>Plugin entry & home UI"]
S["flashcard_service.dart<br/>Local DB ops, due cards, record review"]
A["flashcards_api_service.dart<br/>Server API calls"]
U["sm2.dart<br/>SM-2 algorithm"]
N["notification_service.dart<br/>Daily reminders"]
end
P --> N
P --> S
S --> U
S --> A
```

**Diagram sources**
- [plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [flashcard_service.dart:1-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L1-L267)
- [flashcards_api_service.dart:1-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L1-L112)
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)
- [notification_service.dart:1-125](file://platform/plugins/flashcards/lib/services/notification_service.dart#L1-L125)

**Section sources**
- [plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)

## Core Components
- SM-2 Algorithm: Calculates new interval, ease factor, review count, and next review time based on rating inputs.
- Flashcard Service: Manages local database interactions, retrieves due cards, records reviews, and triggers server sync when authenticated.
- Notification Service: Initializes platform notifications, requests permissions, schedules daily reminders for due cards, and handles taps.
- API Service: Encapsulates HTTP calls for fetching, creating, updating, and deleting flashcards and reviews.
- Plugin Entry: Initializes notification service and provides navigation between review, list, and stats screens.

**Section sources**
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)
- [flashcard_service.dart:1-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L1-L267)
- [notification_service.dart:1-125](file://platform/plugins/flashcards/lib/services/notification_service.dart#L1-L125)
- [flashcards_api_service.dart:1-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L1-L112)
- [plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)

## Architecture Overview
The system follows a layered approach:
- Presentation layer: Plugin UI navigates to Review, List, and Stats screens.
- Service layer: FlashcardService orchestrates local DB operations and uses Sm2Algorithm to compute scheduling.
- Notification layer: ReviewNotificationService schedules daily reminders based on due cards.
- Integration layer: FlashcardsApiService communicates with the backend via REST endpoints.

```mermaid
sequenceDiagram
participant UI as "UI (ReviewScreen)"
participant FS as "FlashcardService"
participant SM as "Sm2Algorithm"
participant DB as "Local Database"
participant NS as "ReviewNotificationService"
participant API as "FlashcardsApiService"
UI->>FS : getDueCards()
FS->>DB : query cards where nextReviewAt <= now
DB-->>FS : due cards
UI->>FS : recordReview(flashcardId, rating)
FS->>SM : compute(rating, interval, easeFactor, reviewCount, now)
SM-->>FS : Sm2Result(interval, easeFactor, reviewCount, nextReviewAt)
FS->>DB : update card fields + insert review record
FS->>API : recordReview(cardId, rating)
NS->>DB : select all cards
NS->>NS : count due cards
NS->>NS : schedule daily reminder if dueCount > 0
```

**Diagram sources**
- [flashcard_service.dart:57-185](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L57-L185)
- [sm2.dart:4-56](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L56)
- [notification_service.dart:60-101](file://platform/plugins/flashcards/lib/services/notification_service.dart#L60-L101)
- [flashcards_api_service.dart:90-102](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L90-L102)

## Detailed Component Analysis

### SM-2 Algorithm
The SM-2 algorithm computes scheduling parameters based on user ratings:
- Rating 0 (forgot): resets interval to 0 and reduces ease factor.
- Rating 1 (hard): halves interval (minimum 1 day) and reduces ease factor.
- Rating 2 (good): advances interval by ease factor; special cases for initial intervals.
- Rating 3 (easy): significantly increases interval and boosts ease factor.

It returns a result containing updated interval, ease factor, review count, and next review timestamp.

```mermaid
flowchart TD
Start(["compute(rating, interval, easeFactor, reviewCount, now)"]) --> Validate["Validate rating in [0..3]"]
Validate --> Branch{"rating"}
Branch --> |0| R0["interval = 0<br/>easeFactor = clampMin(easeFactor - 0.2, 1.3)"]
Branch --> |1| R1["interval = clampMin(interval * 0.5, 1)<br/>easeFactor = clampMin(easeFactor - 0.15, 1.3)"]
Branch --> |2| R2{"interval == 0 ?"}
R2 --> |Yes| R2a["interval = 1"]
R2 --> |No| R2b{"interval == 1 ?"}
R2b --> |Yes| R2c["interval = 3"]
R2b --> |No| R2d["interval = interval * easeFactor"]
Branch --> |3| R3{"interval == 0 ?"}
R3 --> |Yes| R3a["interval = 1"]
R3 --> |No| R3b["interval = (interval + 1) * easeFactor * 1.3"]
R0 --> Next["nextReviewAt = now + days(round(interval))"]
R1 --> Next
R2a --> Next
R2c --> Next
R2d --> Next
R3a --> Next
R3b --> Next
Next --> Result["return Sm2Result(interval, easeFactor, reviewCount+1, nextReviewAt)"]
```

**Diagram sources**
- [sm2.dart:4-56](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L56)

**Section sources**
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)
- [sm2_test.dart:1-191](file://platform/plugins/flashcards/test/sm2_test.dart#L1-L191)

### Flashcard Service
Responsibilities:
- Syncing cards from server into local DB when authenticated.
- Querying due cards ordered by next review time.
- Creating new cards with default scheduling values.
- Recording reviews: inserts review record, updates card scheduling fields via SM-2 results, and syncs to server.
- Deleting cards and associated reviews.

Key behaviors:
- Due card retrieval filters by nextReviewAt <= now and orders ascending.
- Record review updates interval, easeFactor, nextReviewAt, and reviewCount.
- Server sync is conditional on authentication state.

```mermaid
classDiagram
class FlashcardService {
-AppDatabase _db
-FlashcardsApiService _api
-bool _isSyncing
+syncFromServer() void
+getDueCards() FlashcardData[]
+getAllCards() FlashcardData[]
+getDueCount() int
+getTotalCount() int
+createCard(...) FlashcardData
+recordReview(flashcardId, rating, sm2Result) void
+deleteCard(id) void
}
class FlashcardData {
+String id
+String frontText
+String backAnswer
+String? frontHint
+String? backMeaning
+String? backOriginal
+String? mediaFilePath
+double? mediaTime
+String? cueId
+String? sourceTitle
+String? tags
+int reviewCount
+DateTime nextReviewAt
+double easeFactor
+double interval
+bool aiGenerated
+DateTime createdAt
+DateTime updatedAt
+fromRow(row) FlashcardData
}
class Sm2Algorithm {
+compute(rating, interval, easeFactor, reviewCount, now) Sm2Result
}
class FlashcardsApiService {
+fetchFlashcards(...) Map[]
+fetchDueCards() Map[]
+fetchCounts() Map~String,int~?
+createCard(...) Map~String,dynamic~?
+recordReview(cardId, rating) bool
+deleteCard(cardId) bool
}
FlashcardService --> Sm2Algorithm : "uses"
FlashcardService --> FlashcardsApiService : "syncs"
FlashcardService --> FlashcardData : "returns"
```

**Diagram sources**
- [flashcard_service.dart:8-202](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L202)
- [flashcard_service.dart:204-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L204-L267)
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)
- [flashcards_api_service.dart:1-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L1-L112)

**Section sources**
- [flashcard_service.dart:1-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L1-L267)

### Notification Service
Responsibilities:
- Initialize platform-specific notification settings and request permissions.
- Schedule a daily reminder at a specified hour/minute if there are due cards.
- Cancel scheduled notifications.
- Handle notification tap events.

Scheduling logic:
- Counts due cards by comparing nextReviewAt with current time.
- Cancels previous notifications and schedules a new one only if dueCount > 0.
- Uses zoned scheduling to align with device timezone.

```mermaid
sequenceDiagram
participant App as "App Startup"
participant NS as "ReviewNotificationService"
participant DB as "Local Database"
participant OS as "OS Notifications"
App->>NS : initialize()
NS->>OS : request permissions
NS->>NS : scheduleDailyReview(hour=9, minute=0)
NS->>DB : select all flashcards
DB-->>NS : cards
NS->>NS : count due cards (nextReviewAt <= now)
alt dueCount == 0
NS-->>App : no notification scheduled
else dueCount > 0
NS->>OS : zonedSchedule(daily reminder)
OS-->>NS : scheduled
end
```

**Diagram sources**
- [notification_service.dart:14-37](file://platform/plugins/flashcards/lib/services/notification_service.dart#L14-L37)
- [notification_service.dart:60-101](file://platform/plugins/flashcards/lib/services/notification_service.dart#L60-L101)

**Section sources**
- [notification_service.dart:1-125](file://platform/plugins/flashcards/lib/services/notification_service.dart#L1-L125)

### Plugin Entry and Navigation
Responsibilities:
- Register plugin metadata and route path.
- Provide home screen with bottom navigation tabs: Review, Manage, Stats.
- Initialize notification service during app startup.

**Section sources**
- [plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)

## Dependency Analysis
Component relationships:
- Plugin depends on NotificationService and UI components.
- FlashcardService depends on Sm2Algorithm and FlashcardsApiService.
- NotificationService depends on Local Database and OS notification APIs.
- FlashcardsApiService depends on Authenticated HTTP client.

```mermaid
graph LR
Plugin["plugin.dart"] --> Notify["notification_service.dart"]
Plugin --> UI["Review/List/Stats Screens"]
Service["flashcard_service.dart"] --> SM["sm2.dart"]
Service --> API["flashcards_api_service.dart"]
Notify --> DB["Local Database"]
Service --> DB
API --> Auth["AuthService / Dio"]
```

**Diagram sources**
- [plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [flashcard_service.dart:1-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L1-L267)
- [flashcards_api_service.dart:1-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L1-L112)
- [notification_service.dart:1-125](file://platform/plugins/flashcards/lib/services/notification_service.dart#L1-L125)

**Section sources**
- [plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [flashcard_service.dart:1-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L1-L267)
- [flashcards_api_service.dart:1-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L1-L112)
- [notification_service.dart:1-125](file://platform/plugins/flashcards/lib/services/notification_service.dart#L1-L125)

## Performance Considerations
- Due card queries use simple filtering by nextReviewAt and ordering; consider indexing nextReviewAt for large datasets.
- Notification scheduling runs once per day; avoid redundant scheduling by canceling previous notifications before rescheduling.
- Server sync is guarded by an in-flight flag to prevent concurrent sync operations.
- SM-2 computations are O(1) per card; batch operations should be considered if reviewing many cards at once.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Notifications not appearing:
  - Ensure permissions are granted on iOS/macOS; Android permission is requested automatically.
  - Verify dueCount > 0; no notification is scheduled when there are no due cards.
  - Check device timezone initialization and zoned scheduling.
- Reviews not syncing:
  - Confirm AuthService.isLoggedIn; server calls are skipped when not logged in.
  - Inspect network errors handled by FlashcardsApiService; failures return empty or null responses.
- Incorrect scheduling after review:
  - Validate rating input (0–3).
  - Confirm Sm2Algorithm.compute is called with correct interval, easeFactor, reviewCount, and now.

**Section sources**
- [notification_service.dart:39-58](file://platform/plugins/flashcards/lib/services/notification_service.dart#L39-L58)
- [notification_service.dart:60-101](file://platform/plugins/flashcards/lib/services/notification_service.dart#L60-L101)
- [flashcard_service.dart:15-55](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L15-L55)
- [flashcards_api_service.dart:90-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L90-L112)

## Conclusion
The review scheduling engine combines SM-2-based spacing with local due-card management and daily notifications to support effective learning. It balances simplicity and extensibility, allowing future enhancements such as configurable daily limits, availability-aware scheduling, and richer progress analytics.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Configuration Options
- Daily reminder time:
  - Configurable via hour and minute parameters in scheduleDailyReview.
- Study goals and daily limits:
  - Not currently exposed in code; can be added by extending FlashcardService to cap due cards per session and by adjusting notification scheduling thresholds.
- Scheduling preferences:
  - Timezone-aware scheduling is supported through the notification service’s zoned scheduling.

**Section sources**
- [notification_service.dart:60-101](file://platform/plugins/flashcards/lib/services/notification_service.dart#L60-L101)