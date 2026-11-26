# Data Models

<cite>
**Referenced Files in This Document**
- [database.py](file://platform/server/database.py)
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [favorites.py](file://platform/server/routers/favorites.py)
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

## Introduction
This document provides comprehensive data model documentation for Pixel Listen’s database schema. It covers entity relationships among users, media records, subtitles, flashcards, and favorites; field definitions, types, constraints, and validation rules; primary and foreign key relationships; indexing strategies; query optimization techniques; migration patterns and version management; data access patterns; caching mechanisms; performance considerations; security and privacy requirements; and backup/recovery procedures.

## Project Structure
Pixel Listen maintains two parallel data models:
- Server-side (Python/SQLAlchemy): Defines the authoritative server schema and API-backed persistence.
- Client-side (Dart/Drift): Mirrors core entities for local storage with its own migration strategy.

```mermaid
graph TB
subgraph "Server (Python)"
SDB["SQLAlchemy Models<br/>users, favorites, collocations,<br/>flashcards, flashcard_reviews,<br/>ai_cache, typing_results,<br/>ab_history, sync_status,<br/>video_sources, anki_import_logs"]
end
subgraph "Client (Dart)"
CDB["Drift Tables<br/>Users, Favorites, Collocations,<br/>Flashcards, FlashcardReviews,<br/>SyncStatus, ListeningHistory,<br/>AiCache, MediaCategories, MediaRecords"]
end
subgraph "API Routers"
FAV["Favorites Router"]
FC["Flashcards Router"]
end
FAV --> SDB
FC --> SDB
CDB -. "mirrored entities" .-> SDB
```

**Diagram sources**
- [database.py:22-166](file://platform/server/database.py#L22-L166)
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [favorites.py:1-111](file://platform/server/routers/favorites.py#L1-L111)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)

**Section sources**
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [database.dart:163-179](file://platform/shared/shared_db/lib/database.dart#L163-L179)

## Core Components
This section documents the core entities used across the application.

- User
  - Purpose: Represents a platform user account.
  - Key fields: id (primary key), username (unique), email (unique), password_hash, created_at, updated_at.
  - Types and constraints: String identifiers; unique constraints on username and email; timestamps default to current time; updated_at auto-updates.
  - Notes: Passwords are stored as hashes only.

- Favorite
  - Purpose: Stores user-curated favorite items (e.g., phrases, cues).
  - Key fields: id (PK), user_id, type, text, context (optional), cefr_level (optional), media_time (optional), cue_id (optional), created_at, updated_at.
  - Types and constraints: Text content required; optional contextual metadata; timestamp defaults.

- Collocation
  - Purpose: Captures vocabulary collocations with optional AI detection flag.
  - Key fields: id (PK), user_id, type, text, meaning (optional), source_cue_id (optional), source_text (optional), ai_detected (default false), created_at.

- Flashcard
  - Purpose: Spaced repetition cards with review scheduling.
  - Key fields: id (PK), user_id, front_text, front_hint (optional), back_answer, back_meaning (optional), back_original (optional), media_file_path (optional), media_file_id (optional), media_time (optional), cue_id (optional), source_title (optional), tags (optional), review_count (default 0), next_review_at, ease_factor (default 2.5), interval (default 0), ai_generated (default false), created_at, updated_at.

- FlashcardReview
  - Purpose: Records each review event for a flashcard.
  - Key fields: id (PK), flashcard_id, rating, reviewed_at.

- AiCache
  - Purpose: Cache for AI task responses keyed by cache_key.
  - Key fields: cache_key (PK), task_type, input_hash, response, created_at, expires_at.

- SyncStatus
  - Purpose: Tracks per-user sync state.
  - Key fields: user_id (PK), last_synced_at (nullable), server_generation (default 0).

- Additional server-only entities: TypingResult, AbHistory, VideoSource, AnkiImportLog.

- Client-only entities: ListeningHistory, MediaCategories, MediaRecords.

**Section sources**
- [database.py:22-166](file://platform/server/database.py#L22-L166)
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)

## Architecture Overview
The system uses a dual-database approach:
- Server: SQLAlchemy async engine with declarative models.
- Client: Drift ORM with typed tables and migrations.

```mermaid
classDiagram
class User {
+string id
+string username
+string email
+string password_hash
+datetime created_at
+datetime updated_at
}
class Favorite {
+string id
+string user_id
+string type
+string text
+string context
+string cefr_level
+float media_time
+string cue_id
+datetime created_at
+datetime updated_at
}
class Collocation {
+string id
+string user_id
+string type
+string text
+string meaning
+string source_cue_id
+string source_text
+bool ai_detected
+datetime created_at
}
class Flashcard {
+string id
+string user_id
+string front_text
+string front_hint
+string back_answer
+string back_meaning
+string back_original
+string media_file_path
+string media_file_id
+float media_time
+string cue_id
+string source_title
+string tags
+int review_count
+datetime next_review_at
+float ease_factor
+float interval
+bool ai_generated
+datetime created_at
+datetime updated_at
}
class FlashcardReview {
+string id
+string flashcard_id
+int rating
+datetime reviewed_at
}
class AiCache {
+string cache_key
+string task_type
+string input_hash
+string response
+datetime created_at
+datetime expires_at
}
class SyncStatus {
+string user_id
+datetime last_synced_at
+int server_generation
}
User "1" --> "many" Favorite : "user_id"
User "1" --> "many" Collocation : "user_id"
User "1" --> "many" Flashcard : "user_id"
Flashcard "1" --> "many" FlashcardReview : "flashcard_id"
```

**Diagram sources**
- [database.py:22-166](file://platform/server/database.py#L22-L166)
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)

## Detailed Component Analysis

### Entity Relationships and Keys
- Primary keys
  - All entities use string-based UUIDs generated at insert time.
- Foreign key relationships
  - Favorites.user_id references Users.id (logical relationship).
  - Collocations.user_id references Users.id.
  - Flashcards.user_id references Users.id.
  - FlashcardReviews.flashcard_id references Flashcards.id.
- Unique constraints
  - Users.username and Users.email are unique.
- Optional fields
  - Many entities include optional context or media-related fields to support flexible content capture.

**Section sources**
- [database.py:22-166](file://platform/server/database.py#L22-L166)
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)

### Field Definitions and Validation Rules
- Users
  - username, email: required and unique.
  - password_hash: required; store hashed values only.
  - created_at, updated_at: timestamps; updated_at auto-updated.
- Favorites
  - type, text: required.
  - context, cefr_level, media_time, cue_id: optional.
  - Timestamps: created_at, updated_at.
- Collocations
  - type, text: required.
  - meaning, source_cue_id, source_text: optional.
  - ai_detected: boolean default false.
  - created_at: timestamp.
- Flashcards
  - front_text, back_answer: required.
  - front_hint, back_meaning, back_original, media_file_path, media_file_id, media_time, cue_id, source_title, tags: optional.
  - review_count: integer default 0.
  - next_review_at: datetime for scheduling.
  - ease_factor: float default 2.5.
  - interval: float default 0.
  - ai_generated: boolean default false.
  - created_at, updated_at: timestamps.
- FlashcardReviews
  - flashcard_id: required.
  - rating: integer (validated by API to be 0–3).
  - reviewed_at: timestamp.
- AiCache
  - cache_key: primary key.
  - task_type, input_hash, response: required.
  - created_at, expires_at: timestamps.
- SyncStatus
  - user_id: primary key.
  - last_synced_at: nullable.
  - server_generation: integer default 0.

Validation highlights:
- API-level validation enforces rating ∈ {0,1,2,3} for flashcard reviews.
- Duplicate favorite prevention when cue_id is provided.

**Section sources**
- [database.py:22-166](file://platform/server/database.py#L22-L166)
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [flashcards.py:211-222](file://platform/server/routers/flashcards.py#L211-L222)
- [favorites.py:65-76](file://platform/server/routers/favorites.py#L65-L76)

### Indexing Strategy and Query Optimization
- Existing indexes (client-side Drift migration):
  - idx_favorites_user_id ON favorites(user_id)
  - idx_flashcards_user_id ON flashcards(user_id)
  - idx_flashcards_next_review ON flashcards(user_id, next_review_at)
  - idx_fr_flashcard_id ON flashcard_reviews(flashcard_id)
  - idx_lh_user_id ON listening_history(user_id)
  - idx_mr_user_category ON media_records(user_id, category_id)
- Recommended server-side indexes (for performance):
  - favorites(user_id)
  - flashcards(user_id)
  - flashcards(user_id, next_review_at)
  - flashcard_reviews(flashcard_id)
  - users(username), users(email) (already unique)
- Query optimization tips:
  - Filter by user_id first to leverage indexes.
  - Use ordering by next_review_at for due-card queries.
  - Avoid selecting large text columns unless needed.

**Section sources**
- [database.dart:182-216](file://platform/shared/shared_db/lib/database.dart#L182-L216)

### Data Migration Patterns and Version Management
- Client-side (Drift)
  - schemaVersion = 4.
  - Migration steps:
    - from < 2: create media_categories and media_records tables.
    - from < 3: add multiple indexes listed above.
    - from < 4: add examples column to flashcards.
- Server-side (SQLAlchemy)
  - Uses Base.metadata.create_all to ensure tables exist.
  - No explicit migration scripts; consider adopting Alembic for future evolution.

**Section sources**
- [database.dart:175-218](file://platform/shared/shared_db/lib/database.dart#L175-L218)
- [database.py:169-171](file://platform/server/database.py#L169-L171)

### Data Access Patterns and Caching Mechanisms
- Favorites API
  - List favorites with filters by type and level; ordered by created_at desc.
  - Create favorite with duplicate check on cue_id within user scope.
  - Delete favorite scoped to user.
- Flashcards API
  - List flashcards with sorting by next_review, created_at, or source.
  - Due cards endpoint filters by next_review_at <= now.
  - Review endpoint updates spaced repetition parameters and creates a review record.
- AI Cache
  - In-memory or DB-backed cache keyed by cache_key with expiration.

```mermaid
sequenceDiagram
participant Client as "Client App"
participant API as "FastAPI Router"
participant DB as "SQLAlchemy Session"
participant Model as "Favorite Model"
Client->>API : POST /api/favorites
API->>DB : select where user_id and cue_id
DB-->>API : existing?
alt exists
API-->>Client : 409 Conflict
else not exists
API->>DB : insert Favorite
DB-->>API : persisted
API-->>Client : 201 Created
end
```

**Diagram sources**
- [favorites.py:59-91](file://platform/server/routers/favorites.py#L59-L91)
- [database.py:33-45](file://platform/server/database.py#L33-L45)

**Section sources**
- [favorites.py:40-111](file://platform/server/routers/favorites.py#L40-L111)
- [flashcards.py:77-164](file://platform/server/routers/flashcards.py#L77-L164)
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

### Data Lifecycle Management
- Creation
  - Users: created via auth flow; passwords hashed before storage.
  - Favorites: created from user interactions; optional cue linkage.
  - Flashcards: created manually or via AI generation; scheduled via next_review_at.
  - Reviews: appended per interaction; update card scheduling.
- Updates
  - Flashcards: partial updates allowed; updated_at refreshed.
  - Favorites: updated_at refreshed on changes.
- Deletion
  - Favorites and flashcards deletions are user-scoped.
- Archival/Cleanup
  - Consider periodic cleanup of expired AiCache entries.
  - Archive old flashcard reviews if needed.

**Section sources**
- [flashcards.py:167-191](file://platform/server/routers/flashcards.py#L167-L191)
- [favorites.py:94-111](file://platform/server/routers/favorites.py#L94-L111)

## Dependency Analysis
- Server dependencies
  - FastAPI routers depend on SQLAlchemy models and async sessions.
  - Authentication middleware ensures user scoping.
- Client dependencies
  - Drift tables mirror server entities; migrations maintain compatibility.

```mermaid
graph LR
FavRouter["favorites.py"] --> FavModel["Favorite (SQLAlchemy)"]
FCRouter["flashcards.py"] --> FcModel["Flashcard (SQLAlchemy)"]
FCRouter --> FrModel["FlashcardReview (SQLAlchemy)"]
FavModel --> DB["AsyncSession"]
FcModel --> DB
FrModel --> DB
```

**Diagram sources**
- [favorites.py:1-111](file://platform/server/routers/favorites.py#L1-L111)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [database.py:22-166](file://platform/server/database.py#L22-L166)

**Section sources**
- [favorites.py:1-111](file://platform/server/routers/favorites.py#L1-L111)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [database.py:10-11](file://platform/server/database.py#L10-L11)

## Performance Considerations
- Index usage
  - Ensure all frequent filters (user_id, next_review_at) are indexed.
- Query design
  - Prefer selective WHERE clauses and avoid SELECT * for large text fields.
- Batch operations
  - For bulk inserts (e.g., importing flashcards), use batched transactions.
- Caching
  - Leverage AiCache for expensive AI tasks; set appropriate TTLs.
- Connection pooling
  - Tune SQLAlchemy async engine pool settings based on workload.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Duplicate favorite creation
  - Symptom: 409 Conflict when creating a favorite with cue_id.
  - Cause: A favorite already exists for that cue under the same user.
  - Resolution: Check existing favorites or remove duplicates.
- Flashcard review validation
  - Symptom: 400 Bad Request for invalid rating.
  - Cause: Rating must be one of 0, 1, 2, 3.
  - Resolution: Validate client input before submission.
- Not found errors
  - Symptom: 404 when updating/deleting favorites or flashcards.
  - Cause: Resource does not exist or belongs to another user.
  - Resolution: Verify resource ID and user ownership.

**Section sources**
- [favorites.py:65-76](file://platform/server/routers/favorites.py#L65-L76)
- [flashcards.py:211-222](file://platform/server/routers/flashcards.py#L211-L222)
- [favorites.py:94-111](file://platform/server/routers/favorites.py#L94-L111)
- [flashcards.py:167-191](file://platform/server/routers/flashcards.py#L167-L191)

## Conclusion
Pixel Listen’s data model centers around user-centric entities (favorites, collocations, flashcards) with clear relationships and robust scheduling for spaced repetition. The client and server maintain aligned schemas with explicit migrations on the client side. Proper indexing, careful query design, and cautious handling of sensitive data (password hashes) are essential for performance and security. Adopting formal server migrations and expanding index coverage will further improve reliability and scalability.