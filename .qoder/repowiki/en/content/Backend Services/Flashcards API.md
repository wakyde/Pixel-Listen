# Flashcards API

<cite>
**Referenced Files in This Document**
- [flashcards.py](file://platform/server/routers/flashcards.py)
- [anki_import.py](file://platform/server/routers/anki_import.py)
- [database.py](file://platform/server/database.py)
- [sm2.dart](file://platform/plugins/flashcards/lib/utils/sm2.dart)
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
This document provides comprehensive API documentation for the flashcard management and spaced repetition system. It covers endpoints for creating, editing, reviewing, and managing flashcards; explains the SM2 algorithm implementation used to schedule reviews; details review history tracking and progress metrics; and documents Anki integration capabilities including import preview and CSV bulk import. The server-side logic is implemented with FastAPI and SQLAlchemy, while a client-side SM2 utility is provided for consistent scheduling behavior.

## Project Structure
The flashcards feature spans server routers, data models, and a client-side SM2 utility:
- Server routers expose REST endpoints for flashcard CRUD, due card retrieval, review submission, and Anki import operations.
- Data models define persistent entities for flashcards, reviews, and import logs.
- A Dart utility implements the SM2 algorithm for scheduling next review dates.

```mermaid
graph TB
subgraph "Server"
R1["routers/flashcards.py"]
R2["routers/anki_import.py"]
DB["database.py"]
end
subgraph "Client Plugin"
S2["plugins/flashcards/lib/utils/sm2.dart"]
end
R1 --> DB
R2 --> DB
S2 -. "algorithm reference" .-> R1
```

**Diagram sources**
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [anki_import.py:1-159](file://platform/server/routers/anki_import.py#L1-L159)
- [database.py:62-94](file://platform/server/database.py#L62-L94)
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)

**Section sources**
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [anki_import.py:1-159](file://platform/server/routers/anki_import.py#L1-L159)
- [database.py:62-94](file://platform/server/database.py#L62-L94)
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)

## Core Components
- Flashcard model: stores front/back content, optional media references, tags, source metadata, and spaced repetition fields (interval, ease factor, next review date).
- Review model: records each review event with rating and timestamp.
- Import log model: tracks Anki/CSV import jobs with counts and errors.
- Endpoints:
  - List, filter, and sort flashcards.
  - Retrieve due cards.
  - Create, update, delete flashcards.
  - Submit reviews and compute new intervals.
  - Preview and confirm Anki imports; bulk CSV import; import history.

**Section sources**
- [database.py:62-94](file://platform/server/database.py#L62-L94)
- [database.py:154-167](file://platform/server/database.py#L154-L167)
- [flashcards.py:77-272](file://platform/server/routers/flashcards.py#L77-L272)
- [anki_import.py:32-159](file://platform/server/routers/anki_import.py#L32-L159)

## Architecture Overview
The API follows a layered design:
- HTTP layer (FastAPI routers) handles request validation and response serialization.
- Service layer performs business logic (SM2 interval calculation, review recording).
- Persistence layer uses SQLAlchemy async sessions against a relational database.

```mermaid
sequenceDiagram
participant Client as "Client"
participant Router as "Flashcards Router"
participant DB as "Database Session"
participant Model as "Flashcard/Review Models"
Client->>Router : POST /api/flashcards/{id}/review {rating}
Router->>DB : Load Flashcard by id + user_id
DB-->>Router : Flashcard row
Router->>Router : Compute new interval/ease_factor
Router->>DB : Update Flashcard fields
Router->>DB : Insert FlashcardReview
DB-->>Router : Success
Router-->>Client : FlashcardReviewResponse
```

**Diagram sources**
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)
- [database.py:62-94](file://platform/server/database.py#L62-L94)

## Detailed Component Analysis

### Flashcard Management Endpoints
- List flashcards
  - GET /api/flashcards
  - Query parameters:
    - sort_by: next_review | created_at | source
    - tags: string filter
  - Returns list of flashcards with spaced repetition fields.

- List due cards
  - GET /api/flashcards/due
  - Returns cards where next_review_at <= now.

- Due and total counts
  - GET /api/flashcards/counts
  - Returns due_count and total_count.

- Create flashcard
  - POST /api/flashcards
  - Request body includes front/back text, optional hints, meaning, original text, media references, cue_id, source_title, tags, ai_generated flag.

- Update flashcard
  - PUT /api/flashcards/{card_id}
  - Partial updates supported via optional fields.

- Delete flashcard
  - DELETE /api/flashcards/{card_id}

- Review flashcard
  - POST /api/flashcards/{card_id}/review
  - Rating values: 0 (fail), 1 (hard), 2 (good), 3 (easy)
  - Updates interval, ease_factor, review_count, next_review_at; records review.

```mermaid
flowchart TD
Start(["POST /{id}/review"]) --> Validate["Validate rating in {0,1,2,3}"]
Validate --> |Invalid| Err["Return 400 Bad Request"]
Validate --> |Valid| Load["Load Flashcard by id + user_id"]
Load --> |Not found| NotFound["Return 404 Not Found"]
Load --> Compute["Compute new interval and ease_factor"]
Compute --> UpdateCard["Update Flashcard fields"]
UpdateCard --> RecordReview["Insert FlashcardReview"]
RecordReview --> ReturnResp["Return FlashcardReviewResponse"]
```

**Diagram sources**
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

**Section sources**
- [flashcards.py:77-272](file://platform/server/routers/flashcards.py#L77-L272)

### SM2 Algorithm Implementation
The server implements an SM2-like scheduling algorithm within the review endpoint. A separate Dart utility mirrors this logic for client-side consistency.

Key behaviors:
- Rating 0: reset interval to 0; decrease ease factor with minimum clamp.
- Rating 1: halve interval (minimum 1); decrease ease factor with minimum clamp.
- Rating 2: standard growth using current ease factor; special handling for initial intervals.
- Rating 3: accelerated growth using ease factor and multiplier; increase ease factor.
- Next review date computed from interval in days.

```mermaid
classDiagram
class Sm2Algorithm {
+compute(rating, interval, easeFactor, reviewCount, now) Sm2Result
-_clampMin(value, min) double
}
class Sm2Result {
+double interval
+double easeFactor
+int reviewCount
+DateTime nextReviewAt
}
Sm2Algorithm --> Sm2Result : "returns"
```

**Diagram sources**
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)

**Section sources**
- [flashcards.py:234-262](file://platform/server/routers/flashcards.py#L234-L262)
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)

### Anki Integration and Bulk Operations
- Preview Anki import
  - POST /api/flashcards/import/anki
  - Accepts .apkg file upload; returns deck name, total cards, preview entries, and media files.
  - Enforces file size limit and type validation.

- Confirm Anki import
  - POST /api/flashcards/import/anki/confirm
  - Currently returns placeholder result; intended for finalizing import after preview.

- CSV bulk import
  - POST /api/flashcards/import/csv
  - Accepts array of card objects; validates required fields; inserts valid cards; logs skipped items and errors.

- Import history
  - GET /api/flashcards/import/history
  - Returns recent import logs per user with summary stats.

```mermaid
sequenceDiagram
participant Client as "Client"
participant ImportRouter as "Anki Import Router"
participant Parser as "Anki Parser"
participant DB as "Database Session"
Client->>ImportRouter : POST /import/anki (file=.apkg)
ImportRouter->>Parser : parse_apkg(content)
Parser-->>ImportRouter : {deck_name, total_cards, preview, media_files}
ImportRouter-->>Client : AnkiImportPreview
Client->>ImportRouter : POST /import/csv (cards[])
ImportRouter->>DB : Insert valid Flashcards
ImportRouter->>DB : Insert AnkiImportLog
ImportRouter-->>Client : ImportResult
```

**Diagram sources**
- [anki_import.py:32-159](file://platform/server/routers/anki_import.py#L32-L159)
- [database.py:154-167](file://platform/server/database.py#L154-L167)

**Section sources**
- [anki_import.py:32-159](file://platform/server/routers/anki_import.py#L32-L159)

### Data Models and Relationships
- Flashcard: core entity with spaced repetition fields and metadata.
- FlashcardReview: audit trail of reviews linked to a flashcard.
- AnkiImportLog: tracks import job outcomes.

```mermaid
erDiagram
FLASHCARDS {
string id PK
string user_id
text front_text
text front_hint
text back_answer
text back_meaning
text back_original
text media_file_path
string media_file_id
float media_time
string cue_id
text source_title
text tags
int review_count
datetime next_review_at
float ease_factor
boolean ai_generated
datetime created_at
datetime updated_at
}
FLASHCARD_REVIEWS {
string id PK
string flashcard_id FK
int rating
datetime reviewed_at
}
ANKI_IMPORT_LOGS {
string id PK
string user_id
string file_name
string source_type
string deck_name
int total_cards
int imported_count
int skipped_count
text errors
datetime imported_at
}
FLASHCARDS ||--o{ FLASHCARD_REVIES : "has many"
```

**Diagram sources**
- [database.py:62-94](file://platform/server/database.py#L62-L94)
- [database.py:154-167](file://platform/server/database.py#L154-L167)

**Section sources**
- [database.py:62-94](file://platform/server/database.py#L62-L94)
- [database.py:154-167](file://platform/server/database.py#L154-L167)

## Dependency Analysis
- Routers depend on:
  - Authentication middleware for user context.
  - Database session provider for async queries.
  - Pydantic models for request/response validation.
- Data models are defined centrally and reused across routers.
- Client-side SM2 utility aligns with server-side scheduling logic.

```mermaid
graph LR
Auth["Auth Middleware"] --> FC["flashcards.py"]
DBProv["get_db()"] --> FC
DBProv --> AI["anki_import.py"]
Models["database.py models"] --> FC
Models --> AI
SM2["sm2.dart"] -. "algorithm parity" .-> FC
```

**Diagram sources**
- [flashcards.py:1-12](file://platform/server/routers/flashcards.py#L1-L12)
- [anki_import.py:1-12](file://platform/server/routers/anki_import.py#L1-L12)
- [database.py:169-176](file://platform/server/database.py#L169-L176)
- [sm2.dart:1-75](file://platform/plugins/flashcards/lib/utils/sm2.dart#L1-L75)

**Section sources**
- [flashcards.py:1-12](file://platform/server/routers/flashcards.py#L1-L12)
- [anki_import.py:1-12](file://platform/server/routers/anki_import.py#L1-L12)
- [database.py:169-176](file://platform/server/database.py#L169-L176)

## Performance Considerations
- Use index strategies on frequently filtered columns such as user_id, next_review_at, and tags to optimize listing and due-card queries.
- Batch insertions during CSV import can reduce transaction overhead.
- Avoid heavy computations in hot paths; keep SM2 calculations minimal and deterministic.
- Consider pagination for large flashcard lists to improve responsiveness.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Invalid rating during review
  - Symptom: 400 Bad Request when submitting review.
  - Cause: Rating not in {0, 1, 2, 3}.
  - Resolution: Ensure rating is one of the allowed values.

- Flashcard not found
  - Symptom: 404 Not Found on update/delete/review.
  - Cause: Card ID does not belong to the authenticated user or does not exist.
  - Resolution: Verify card ownership and existence.

- Unsupported Anki format
  - Symptom: 400 Bad Request on Anki import preview.
  - Cause: File extension not .apkg or unsupported structure.
  - Resolution: Provide a valid .apkg file.

- File too large
  - Symptom: 413 Request Entity Too Large on Anki import.
  - Cause: Uploaded file exceeds maximum size.
  - Resolution: Reduce file size or split into smaller decks.

**Section sources**
- [flashcards.py:218-222](file://platform/server/routers/flashcards.py#L218-L222)
- [flashcards.py:180-182](file://platform/server/routers/flashcards.py#L180-L182)
- [anki_import.py:37-48](file://platform/server/routers/anki_import.py#L37-L48)

## Conclusion
The Flashcards API provides a robust set of endpoints for managing flashcards and implementing spaced repetition. It integrates Anki import workflows and supports bulk CSV imports, while maintaining clear separation between HTTP routing, business logic, and persistence. The SM2 algorithm is consistently applied both server-side and client-side to ensure reliable scheduling. For optimal performance and scalability, consider indexing key query fields and batching write operations during bulk imports.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### API Reference Summary

- Flashcards
  - GET /api/flashcards
    - Query params: sort_by, tags
    - Response: list of flashcards
  - GET /api/flashcards/due
    - Response: list of due flashcards
  - GET /api/flashcards/counts
    - Response: due_count, total_count
  - POST /api/flashcards
    - Body: FlashcardCreate fields
    - Response: FlashcardResponse
  - PUT /api/flashcards/{card_id}
    - Body: FlashcardUpdate fields
    - Response: FlashcardResponse
  - DELETE /api/flashcards/{card_id}
    - Response: 204 No Content
  - POST /api/flashcards/{card_id}/review
    - Body: {rating}
    - Response: FlashcardReviewResponse

- Anki Import
  - POST /api/flashcards/import/anki
    - Multipart: file (.apkg)
    - Response: AnkiImportPreview
  - POST /api/flashcards/import/anki/confirm
    - Form: deck_name
    - Response: ImportResult
  - POST /api/flashcards/import/csv
    - Body: {cards: [{...}]}
    - Response: ImportResult
  - GET /api/flashcards/import/history
    - Response: list of import summaries

**Section sources**
- [flashcards.py:77-272](file://platform/server/routers/flashcards.py#L77-L272)
- [anki_import.py:32-159](file://platform/server/routers/anki_import.py#L32-L159)