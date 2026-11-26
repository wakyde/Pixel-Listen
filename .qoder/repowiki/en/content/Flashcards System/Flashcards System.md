# Flashcards System

<cite>
**Referenced Files in This Document**
- [plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [review_screen.dart](file://platform/plugins/flashcards/lib/screens/review_screen.dart)
- [flashcard_list_screen.dart](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart)
- [sm2.dart](file://platform/plugins/flashcards/lib/utils/sm2.dart)
- [flashcard_service.dart](file://platform/plugins/flashcards/lib/services/flashcard_service.dart)
- [flashcards_api_service.dart](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart)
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
10. [Appendices](#appendices)

## Introduction
This document explains the flashcards system that implements spaced repetition learning with an SM2-based scheduling engine. It covers card creation workflows, editing interfaces, categorization via tags, review scheduling, progress tracking, study session management, Anki import integration, data persistence and sync mechanisms, and customization options for intervals and scoring behavior.

## Project Structure
The flashcards feature is implemented as a plugin with:
- Flutter UI screens for reviewing cards, managing lists, and importing content
- A local service layer for database operations and server synchronization
- An SM2 algorithm implementation for interval calculations
- A FastAPI backend router exposing REST endpoints for CRUD and review operations

```mermaid
graph TB
subgraph "Flutter Plugin"
P["plugin.dart"]
RS["review_screen.dart"]
FL["flashcard_list_screen.dart"]
Svc["flashcard_service.dart"]
API["flashcards_api_service.dart"]
SM2["sm2.dart"]
end
subgraph "Server"
R["flashcards.py"]
end
P --> RS
P --> FL
RS --> SM2
RS --> Svc
Svc --> API
API --> R
```

**Diagram sources**
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [flashcard_list_screen.dart:10-15](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L10-L15)
- [flashcard_service.dart:8-13](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L13)
- [flashcards_api_service.dart:3-4](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L3-L4)
- [flashcards.py:12-12](file://platform/server/routers/flashcards.py#L12-L12)

**Section sources**
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

## Core Components
- Review screen: Loads due cards, displays front/back, collects ratings, computes next review time using SM2, persists reviews and updates intervals.
- List screen: Displays all cards, supports sorting by creation date, next review, or source; tag filtering; edit/delete; import from Anki/CSV/favorites.
- Service layer: Encapsulates local DB operations (Drift), optional server sync via Dio, and helper methods for counts and due queries.
- SM2 algorithm: Pure function computing new interval, ease factor, review count, and next review timestamp based on rating.
- Server router: Exposes REST endpoints to list, create, update, delete cards; compute due cards; record reviews; return counts.

Key responsibilities:
- UI orchestrates user interactions and renders state.
- Service coordinates persistence and sync.
- Algorithm centralizes scheduling logic.
- Router provides authoritative state and analytics.

**Section sources**
- [review_screen.dart:21-53](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L21-L53)
- [flashcard_list_screen.dart:10-15](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L10-L15)
- [flashcard_service.dart:8-13](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L13)
- [sm2.dart:1-10](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L10)
- [flashcards.py:77-98](file://platform/server/routers/flashcards.py#L77-L98)

## Architecture Overview
The system follows a layered architecture:
- Presentation layer: Flutter screens (ReviewScreen, FlashcardListScreen).
- Domain/service layer: FlashcardService encapsulating DB and API calls.
- Algorithm layer: Sm2Algorithm for scheduling.
- Backend layer: FastAPI router handling persistence and review scheduling.

```mermaid
sequenceDiagram
participant User as "User"
participant RS as "ReviewScreen"
participant SM2 as "Sm2Algorithm"
participant DB as "Local DB (Drift)"
participant API as "FlashcardsApiService"
participant SRV as "Server Router"
User->>RS : Tap rating button
RS->>SM2 : Compute(rating, interval, easeFactor, reviewCount, now)
SM2-->>RS : Sm2Result(interval, easeFactor, reviewCount, nextReviewAt)
RS->>DB : Insert review + Update card fields
RS->>API : recordReview(cardId, rating)
API->>SRV : POST /api/flashcards/{id}/review
SRV-->>API : 200 OK
API-->>RS : success
```

**Diagram sources**
- [review_screen.dart:448-495](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L495)
- [sm2.dart:4-55](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L55)
- [flashcards_api_service.dart:90-101](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L90-L101)
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

## Detailed Component Analysis

### SM2 Algorithm Implementation
The SM2 algorithm calculates optimal review intervals based on user performance:
- Inputs: rating (0–3), current interval, ease factor, review count, current time.
- Outputs: new interval, new ease factor, incremented review count, next review timestamp.
- Rating semantics:
  - 0: Reset interval to 0 day; reduce ease factor.
  - 1: Halve interval (minimum 1); reduce ease factor.
  - 2: Standard growth: 1→3 days, else interval × ease factor.
  - 3: Aggressive growth: 1→(interval+1)×ease factor×1.3; increase ease factor.

```mermaid
flowchart TD
Start(["Compute SM2"]) --> Validate["Validate rating 0-3"]
Validate --> Branch{"Rating"}
Branch --> |0| R0["interval=0<br/>easeFactor=max(ease-0.2, 1.3)"]
Branch --> |1| R1["interval=max(1, interval*0.5)<br/>easeFactor=max(ease-0.15, 1.3)"]
Branch --> |2| R2["if interval==0 -> 1<br/>else if interval==1 -> 3<br/>else interval=ease*interval"]
Branch --> |3| R3["if interval==0 -> 1<br/>else interval=(interval+1)*ease*1.3<br/>easeFactor+=0.15"]
R0 --> Next["nextReviewAt = now + interval days"]
R1 --> Next
R2 --> Next
R3 --> Next
Next --> End(["Return Sm2Result"])
```

**Diagram sources**
- [sm2.dart:4-55](file://platform/plugins/flashcards/lib/utils/sm2.dart#L4-L55)

**Section sources**
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)

### Card Creation Workflows
Two primary creation paths exist:
- Direct creation via UI: The list screen allows creating cards from favorites, generating cloze-style fronts when context is available.
- Import from Anki: The list screen navigates to an Anki import flow (placeholder route) to parse .apkg files into cards.

Data model includes:
- Front text, hint, answer, meaning, original text, media references, cue ID, source title, tags, AI-generated flag, timestamps.
- Initial scheduling sets next review at one day from creation.

```mermaid
flowchart TD
A["User opens 'Manage' tab"] --> B["Tap 'Import'"]
B --> C{"Import Source"}
C --> |Anki| D["Navigate to Anki import screen"]
C --> |CSV| E["Show 'Coming soon' message"]
C --> |Favorites| F["Read favorites from DB"]
F --> G["Build cloze front from context"]
G --> H["Insert flashcard row"]
H --> I["Invalidate list provider"]
```

**Diagram sources**
- [flashcard_list_screen.dart:420-461](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L420-L461)
- [flashcard_list_screen.dart:492-558](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L492-L558)

**Section sources**
- [flashcard_list_screen.dart:420-461](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L420-L461)
- [flashcard_list_screen.dart:492-558](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L492-L558)

### Editing Interfaces and Categorization
- Edit dialog: Allows updating front text, answer, meaning, hint, and original text. Updates are persisted locally and reflected in the list view.
- Categorization: Cards support a tags field; the list screen filters by substring match against tags. Sorting supports created_at, next_review, and source_title.

```mermaid
classDiagram
class Flashcard {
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
+bool aiGenerated
+DateTime createdAt
+DateTime updatedAt
}
```

**Diagram sources**
- [flashcard_service.dart:204-243](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L204-L243)

**Section sources**
- [flashcard_list_screen.dart:305-405](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L305-L405)
- [flashcard_list_screen.dart:129-199](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L129-L199)

### Review Scheduling Engine
The review screen loads due cards ordered by next review time, presents them one-by-one, and upon rating:
- Computes new schedule via SM2.
- Persists a review record and updates card fields (interval, ease factor, review count, next review time).
- Schedules daily notifications for future reviews.

```mermaid
sequenceDiagram
participant RS as "ReviewScreen"
participant DB as "Local DB"
participant SM2 as "Sm2Algorithm"
participant NS as "NotificationService"
RS->>DB : Query due cards (<= now)
DB-->>RS : List of cards
RS->>RS : Show front/back
RS->>SM2 : Compute rating → Sm2Result
RS->>DB : Insert review + Update card
RS->>NS : Schedule daily review
RS->>RS : Advance to next card
```

**Diagram sources**
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [review_screen.dart:448-495](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L495)

**Section sources**
- [review_screen.dart:21-53](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L21-L53)
- [review_screen.dart:448-495](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L495)

### Progress Tracking Metrics and Study Session Management
- Due count and total count endpoints provide metrics for dashboard and stats screens.
- Local providers compute due cards and totals for immediate UI feedback.
- Study sessions are managed by iterating through due cards until completion, then prompting refresh or starting a new round.

```mermaid
flowchart TD
Start(["Open Stats"]) --> LoadCounts["GET /api/flashcards/counts"]
LoadCounts --> Display["Display due_count and total_count"]
Display --> Session["Open Review Screen"]
Session --> Iterate["Iterate due cards"]
Iterate --> Rate["Rate card"]
Rate --> Update["Update schedule via SM2"]
Update --> Done{"More due?"}
Done --> |Yes| Iterate
Done --> |No| End(["Session complete"])
```

**Diagram sources**
- [flashcards.py:119-136](file://platform/server/routers/flashcards.py#L119-L136)
- [review_screen.dart:89-140](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L89-L140)

**Section sources**
- [flashcards.py:119-136](file://platform/server/routers/flashcards.py#L119-L136)
- [review_screen.dart:89-140](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L89-L140)

### Integration with Anki Export Functionality
- The list screen exposes an import option for Anki decks (.apkg) and navigates to a dedicated import screen route.
- CSV import is indicated as upcoming.
- Favorites-to-cards conversion builds cloze-style prompts from context and inserts new flashcards.

```mermaid
sequenceDiagram
participant UI as "FlashcardListScreen"
participant Router as "GoRouter"
participant AnkiUI as "AnkiImportScreen"
UI->>UI : User taps 'Import'
UI->>Router : Navigate to '/anki-import'
Router-->>AnkiUI : Render import UI
AnkiUI-->>UI : Return imported cards (future)
```

**Diagram sources**
- [flashcard_list_screen.dart:420-461](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L420-L461)
- [flashcard_list_screen.dart:480-483](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L480-L483)

**Section sources**
- [flashcard_list_screen.dart:420-461](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L420-L461)
- [flashcard_list_screen.dart:480-483](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L480-L483)

### Data Persistence Patterns, Sync Mechanisms, and Backup Strategies
- Local persistence uses Drift tables for flashcards and reviews.
- FlashcardService wraps DB operations and optionally syncs to server when authenticated.
- Server router persists cards and reviews, computes intervals, and returns standardized responses.
- Sync strategy:
  - On app start, initialize notification service and optionally fetch cards from server.
  - Create/update/delete operations are mirrored to server asynchronously when logged in.

```mermaid
graph LR
Client["Client App"] --> LocalDB["Local DB (Drift)"]
Client --> APIClient["FlashcardsApiService"]
APIClient --> Server["FastAPI Router"]
Server --> ServerDB["Server Database"]
LocalDB < --> APIClient : "Sync when logged in"
```

**Diagram sources**
- [flashcard_service.dart:15-55](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L15-L55)
- [flashcards_api_service.dart:6-27](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L6-L27)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)

**Section sources**
- [flashcard_service.dart:15-55](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L15-L55)
- [flashcard_service.dart:86-156](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L86-L156)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)

### Customization Options
- Card appearance: The review screen renders front/back with hints, meanings, original text, examples, and source attribution. Styling uses platform colors and typography.
- Review intervals: Controlled by SM2 parameters; users can influence outcomes via rating choices.
- Scoring algorithms: SM2 constants (ease factor adjustments, interval multipliers) define how quickly cards mature.

Customization points:
- UI themes and colors via shared UI components.
- Interval growth factors and ease factor clamping within SM2.
- Tag-based filtering and sorting strategies in list view.

**Section sources**
- [review_screen.dart:198-336](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L198-L336)
- [sm2.dart:17-46](file://platform/plugins/flashcards/lib/utils/sm2.dart#L17-L46)
- [flashcard_list_screen.dart:129-199](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L129-L199)

## Dependency Analysis
The following diagram shows key dependencies between components:

```mermaid
graph TB
RS["ReviewScreen"] --> SM2["Sm2Algorithm"]
RS --> DB["Drift DB"]
RS --> NS["NotificationService"]
FL["FlashcardListScreen"] --> DB
Svc["FlashcardService"] --> DB
Svc --> API["FlashcardsApiService"]
API --> SRV["Server Router"]
```

**Diagram sources**
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [flashcard_list_screen.dart:576-593](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L576-L593)
- [flashcard_service.dart:8-13](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L13)
- [flashcards_api_service.dart:3-4](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L3-L4)
- [flashcards.py:12-12](file://platform/server/routers/flashcards.py#L12-L12)

**Section sources**
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [flashcard_service.dart:8-13](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L13)
- [flashcards_api_service.dart:3-4](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L3-L4)
- [flashcards.py:12-12](file://platform/server/routers/flashcards.py#L12-L12)

## Performance Considerations
- Efficient due-card queries: Order by next review time to minimize UI reflows during review sessions.
- Batch operations: When importing from favorites, avoid redundant lookups by checking duplicates before insertion.
- Network resilience: API service methods catch exceptions and return safe defaults to keep UI responsive.
- Notification scheduling: Trigger once per review session to avoid excessive background tasks.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- No due cards displayed: Ensure cards have next_review_at set; verify SM2 computation and initial scheduling.
- Ratings not persisting: Confirm DB writes succeed and providers are invalidated after updates.
- Sync failures: Check authentication status and network connectivity; API service swallows errors gracefully.
- Import not working: Verify file format for Anki imports; CSV import is pending.

**Section sources**
- [review_screen.dart:448-495](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L495)
- [flashcards_api_service.dart:6-27](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L6-L27)
- [flashcard_list_screen.dart:485-490](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L485-L490)

## Conclusion
The flashcards system integrates a robust SM2 scheduling engine with a clean Flutter UI and a reliable server backend. It supports card creation, editing, categorization, review sessions, progress tracking, and Anki import workflows. With clear separation of concerns across UI, service, algorithm, and server layers, the system is extensible and maintainable.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices
- API endpoints summary:
  - GET /api/flashcards: List cards with optional sort_by and tags filter.
  - GET /api/flashcards/due: List due cards.
  - GET /api/flashcards/counts: Get due and total counts.
  - POST /api/flashcards: Create a new card.
  - PUT /api/flashcards/{id}: Update card fields.
  - DELETE /api/flashcards/{id}: Delete a card.
  - POST /api/flashcards/{id}/review: Record a rating and update schedule.

**Section sources**
- [flashcards.py:77-98](file://platform/server/routers/flashcards.py#L77-L98)
- [flashcards.py:101-116](file://platform/server/routers/flashcards.py#L101-L116)
- [flashcards.py:119-136](file://platform/server/routers/flashcards.py#L119-L136)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)
- [flashcards.py:167-191](file://platform/server/routers/flashcards.py#L167-L191)
- [flashcards.py:194-209](file://platform/server/routers/flashcards.py#L194-L209)
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)