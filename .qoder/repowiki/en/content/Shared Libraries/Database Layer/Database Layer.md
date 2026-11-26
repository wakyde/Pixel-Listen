# Database Layer

<cite>
**Referenced Files in This Document**
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [database.g.dart](file://platform/shared/shared_db/lib/database.g.dart)
- [connection_io.dart](file://platform/shared/shared_db/lib/connection_io.dart)
- [connection_web.dart](file://platform/shared/shared_db/lib/connection_web.dart)
- [connection_stub.dart](file://platform/shared/shared_db/lib/connection_stub.dart)
- [database_provider.dart](file://platform/shared/shared_db/lib/database_provider.dart)
- [shared_db.dart](file://platform/shared/shared_db/lib/shared_db.dart)
- [sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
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
This document explains the shared database layer built on Drift ORM. It covers the cross-platform connection abstraction for iOS, Android, Web, and desktop platforms; the database schema design and entity relationships; migration strategies; query optimization and indexing; synchronization service; transaction management; error handling patterns; data validation rules; and practical examples of CRUD operations, complex queries, and batch operations. The repository pattern is also documented as a recommended approach to abstract database access throughout the application.

## Project Structure
The shared database package lives under platform/shared/shared_db and exposes a unified API across platforms:
- Schema and database definition are centralized in database.dart.
- Platform-specific connections are isolated in connection_io.dart and connection_web.dart, selected via connection_stub.dart.
- A Riverpod provider and global accessor are provided in database_provider.dart.
- The public surface is re-exported by shared_db.dart.
- A basic synchronization service skeleton is implemented in sync_service.dart.

```mermaid
graph TB
subgraph "Shared DB Package"
D["database.dart<br/>Schema + Migration"]
CIO["connection_io.dart<br/>Native (iOS/Android/Desktop)"]
CW["connection_web.dart<br/>Web/WASM"]
CS["connection_stub.dart<br/>Conditional import"]
DP["database_provider.dart<br/>Riverpod + Global Accessor"]
SD["shared_db.dart<br/>Public exports"]
SS["sync_service.dart<br/>Sync orchestration"]
end
SD --> D
SD --> DP
SD --> SS
D --> CS
CS --> CIO
CS --> CW
DP --> D
```

**Diagram sources**
- [database.dart:1-225](file://platform/shared/shared_db/lib/database.dart#L1-L225)
- [connection_io.dart:1-12](file://platform/shared/shared_db/lib/connection_io.dart#L1-L12)
- [connection_web.dart:1-15](file://platform/shared/shared_db/lib/connection_web.dart#L1-L15)
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [shared_db.dart:1-3](file://platform/shared/shared_db/lib/shared_db.dart#L1-L3)
- [sync_service.dart:1-56](file://platform/shared/shared_db/lib/sync_service.dart#L1-L56)

**Section sources**
- [database.dart:1-225](file://platform/shared/shared_db/lib/database.dart#L1-L225)
- [connection_io.dart:1-12](file://platform/shared/shared_db/lib/connection_io.dart#L1-L12)
- [connection_web.dart:1-15](file://platform/shared/shared_db/lib/connection_web.dart#L1-L15)
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [shared_db.dart:1-3](file://platform/shared/shared_db/lib/shared_db.dart#L1-L3)
- [sync_service.dart:1-56](file://platform/shared/shared_db/lib/sync_service.dart#L1-L56)

## Core Components
- AppDatabase and tables: Centralized schema with Drift annotations, including Users, Favorites, Collocations, Flashcards, FlashcardReviews, SyncStatus, ListeningHistory, AiCache, MediaCategories, and MediaRecords.
- Cross-platform connection abstraction: Conditional imports select NativeDatabase for IO platforms and WasmDatabase for Web.
- Provider and global access: Riverpod provider plus a global getter for AppDatabase.
- Synchronization service: A simple orchestrator for periodic sync registration and execution.

Key responsibilities:
- Define entities and constraints.
- Provide migrations and indexes.
- Abstract platform differences for storage backends.
- Expose a single entry point for database initialization and access.
- Offer a starting point for background synchronization.

**Section sources**
- [database.dart:9-174](file://platform/shared/shared_db/lib/database.dart#L9-L174)
- [database.dart:175-225](file://platform/shared/shared_db/lib/database.dart#L175-L225)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)

## Architecture Overview
The architecture separates concerns into three layers:
- Data model and persistence logic: Defined in database.dart using Drift’s declarative schema and generated classes.
- Connection abstraction: Resolves at compile time to the appropriate backend for each platform.
- Application integration: Uses database_provider.dart to obtain AppDatabase instances through Riverpod or a global accessor.

```mermaid
classDiagram
class AppDatabase {
+initialize(mode)
+schemaVersion
+migration
}
class Users
class Favorites
class Collocations
class Flashcards
class FlashcardReviews
class SyncStatus
class ListeningHistory
class AiCache
class MediaCategories
class MediaRecords
AppDatabase --> Users : "uses"
AppDatabase --> Favorites : "uses"
AppDatabase --> Collocations : "uses"
AppDatabase --> Flashcards : "uses"
AppDatabase --> FlashcardReviews : "uses"
AppDatabase --> SyncStatus : "uses"
AppDatabase --> ListeningHistory : "uses"
AppDatabase --> AiCache : "uses"
AppDatabase --> MediaCategories : "uses"
AppDatabase --> MediaRecords : "uses"
```

**Diagram sources**
- [database.dart:9-174](file://platform/shared/shared_db/lib/database.dart#L9-L174)
- [database.dart:175-225](file://platform/shared/shared_db/lib/database.dart#L175-L225)

## Detailed Component Analysis

### Cross-Platform Connection Abstraction
The connection layer uses conditional imports to select the correct implementation:
- For IO platforms (iOS, Android, desktop): NativeDatabase backed by a file path resolved via path_provider.
- For Web: WasmDatabase backed by IndexedDbFileSystem and sqlite3.wasm.
- A stub resolves the correct implementation at compile time.

```mermaid
flowchart TD
Start(["App starts"]) --> Resolve["Resolve connection via conditional import"]
Resolve --> IsIO{"dart.library.io?"}
IsIO --> |Yes| UseNative["Open NativeDatabase<br/>File-based SQLite"]
IsIO --> |No| IsWeb{"dart.library.js?"}
IsWeb --> |Yes| UseWasm["Open WasmDatabase<br/>IndexedDB-backed SQLite"]
IsWeb --> |No| Fallback["Use stub implementation"]
UseNative --> Ready(["Connection ready"])
UseWasm --> Ready
Fallback --> Ready
```

**Diagram sources**
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)

Implementation notes:
- IO path: Opens a file-based SQLite database in the application documents directory.
- Web path: Loads sqlite3.wasm and registers an IndexedDbFileSystem virtual file system.
- Stub: Delegates to the resolved implementation.

**Section sources**
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)

### Database Schema Design and Entity Relationships
The schema defines core entities and their relationships:
- Users: Primary user account table with unique username/email and timestamps.
- Favorites: User-favorited content with optional context, CEFR level, media time, and cue references.
- Collocations: User-collected collocations with optional AI detection flag and source metadata.
- Flashcards: Spaced-repetition flashcards with review scheduling fields and optional media references.
- FlashcardReviews: Review history per flashcard with rating and timestamp.
- SyncStatus: Per-user last sync metadata and server generation counter.
- ListeningHistory: Playback progress and metadata for listening sessions.
- AiCache: Cached AI responses keyed by cache key with expiration.
- MediaCategories: Category definitions with icon and sort order.
- MediaRecords: Media items linked to categories and users with subtitle and thumbnail metadata.

Relationships:
- Favorites.user_id -> Users.id
- Collocations.user_id -> Users.id
- Flashcards.user_id -> Users.id
- FlashcardReviews.flashcard_id -> Flashcards.id
- ListeningHistory.user_id -> Users.id
- MediaRecords.user_id -> Users.id
- MediaRecords.category_id -> MediaCategories.id

```mermaid
erDiagram
USERS {
string id PK
string username UK
string email UK
string password_hash
datetime created_at
datetime updated_at
}
FAVORITES {
string id PK
string user_id FK
string type
string content_text
string context
string cefr_level
float media_time
string cue_id
datetime created_at
datetime updated_at
}
COLLOCATIONS {
string id PK
string user_id FK
string type
string collocation_text
string meaning
string source_cue_id
string source_text
boolean ai_detected
datetime created_at
}
FLASHCARDS {
string id PK
string user_id FK
string front_text
string front_hint
string back_answer
string back_meaning
string back_original
string media_file_path
string media_file_id
float media_time
string cue_id
string source_title
string tags
int review_count
datetime next_review_at
float ease_factor
float interval
boolean ai_generated
string examples
datetime created_at
datetime updated_at
}
FLASHCARD_REVIEWS {
string id PK
string flashcard_id FK
int rating
datetime reviewed_at
}
SYNC_STATUS {
string user_id PK
datetime last_synced_at
int server_generation
}
LISTENING_HISTORY {
string id PK
string user_id FK
string media_path
string media_name
string subtitle_path
string subtitle_content
float progress
float duration
string episode_index
string episode_title
datetime last_played_at
datetime created_at
}
AI_CACHE {
string cache_key PK
string task_type
string input_hash
string response
datetime created_at
datetime expires_at
}
MEDIA_CATEGORIES {
string id PK
string name
string icon_name
string type
string platform
int sort_order
datetime created_at
}
MEDIA_RECORDS {
string id PK
string user_id FK
string category_id FK
string name
string path
string subtitle_path
string subtitle_content
string thumbnail_url
float duration
datetime created_at
datetime updated_at
}
USERS ||--o{ FAVORITES : "has many"
USERS ||--o{ COLLOCATIONS : "has many"
USERS ||--o{ FLASHCARDS : "has many"
FLASHCARDS ||--o{ FLASHCARD_REVIEWS : "has many"
USERS ||--o{ LISTENING_HISTORY : "has many"
MEDIA_CATEGORIES ||--o{ MEDIA_RECORDS : "has many"
USERS ||--o{ MEDIA_RECORDS : "has many"
```

**Diagram sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)

Validation and defaults:
- Client-side defaults generate UUID-like IDs and timestamps.
- Boolean flags default to false where applicable.
- Numeric fields like review_count, ease_factor, interval have sensible defaults.
- Unique constraints exist on username and email.

**Section sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [database.g.dart:1-200](file://platform/shared/shared_db/lib/database.g.dart#L1-L200)

### Migration Strategy
The database version is set to 4, with incremental migrations:
- Version 2: Created MediaCategories and MediaRecords tables.
- Version 3: Added multiple indexes for performance tuning.
- Version 4: Added examples column to Flashcards.

```mermaid
flowchart TD
Init(["Initialize AppDatabase"]) --> CheckVer["Check current schema version"]
CheckVer --> Migrate["Run MigrationStrategy.onUpgrade"]
Migrate --> V2{"from < 2?"}
V2 --> |Yes| CreateTables["Create MediaCategories, MediaRecords"]
V2 --> |No| NextV3["Next check"]
CreateTables --> NextV3
NextV3 --> V3{"from < 3?"}
V3 --> |Yes| AddIndexes["Create indexes for favorites, flashcards, reviews, lh, mr"]
V3 --> |No| NextV4["Next check"]
AddIndexes --> NextV4
NextV4 --> V4{"from < 4?"}
V4 --> |Yes| AddExamples["Add examples column to flashcards"]
V4 --> |No| Done(["Migration complete"])
```

**Diagram sources**
- [database.dart:175-218](file://platform/shared/shared_db/lib/database.dart#L175-L218)

Best practices:
- Keep schemaVersion synchronized with migration logic.
- Use explicit index creation for frequently queried columns.
- Add new columns incrementally to avoid destructive changes.

**Section sources**
- [database.dart:175-218](file://platform/shared/shared_db/lib/database.dart#L175-L218)

### Query Optimization and Indexing Strategies
Indexes added in migration v3 target common query patterns:
- idx_favorites_user_id: Optimizes lookups by user for favorites.
- idx_flashcards_user_id: Optimizes user-scoped flashcard queries.
- idx_flashcards_next_review: Optimizes scheduling queries by user and next review time.
- idx_fr_flashcard_id: Optimizes review retrieval per flashcard.
- idx_lh_user_id: Optimizes listening history by user.
- idx_mr_user_category: Optimizes media records by user and category.

Recommendations:
- Prefer composite indexes when filtering by multiple columns (e.g., user_id + next_review_at).
- Avoid over-indexing write-heavy tables to maintain insert/update performance.
- Monitor query plans and adjust indexes based on actual usage patterns.

**Section sources**
- [database.dart:188-213](file://platform/shared/shared_db/lib/database.dart#L188-L213)

### Synchronization Service
The SyncService provides:
- Registration of tables with associated DAOs and API paths.
- Periodic sync scheduling and cancellation.
- A placeholder sync loop that iterates registered tables.

```mermaid
sequenceDiagram
participant App as "Application"
participant SS as "SyncService"
participant Config as "_SyncTableConfig"
participant API as "Remote API"
App->>SS : registerTable(tableName, dao, apiPath)
SS->>Config : Store config
App->>SS : startPeriodicSync(interval)
SS->>SS : Timer.periodic(interval, sync)
SS->>SS : sync()
SS->>Config : Iterate registered tables
SS->>API : Fetch remote data (placeholder)
API-->>SS : Remote payload
SS->>SS : Merge/apply changes (placeholder)
SS-->>App : Sync completed
```

**Diagram sources**
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)

Notes:
- The current implementation logs sync attempts but does not perform actual network calls or conflict resolution.
- Extend this service to integrate with authentication, pagination, and conflict resolution strategies.

**Section sources**
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)

### Transaction Management
Drift supports transactions around database operations. While no explicit transaction wrappers are defined in the shared layer, best practices include:
- Wrapping related writes in a single transaction to ensure atomicity.
- Using read-only transactions for bulk reads to reduce locking overhead.
- Handling exceptions within transactions to roll back partial changes.

Example patterns (conceptual):
- Batch inserts: Enclose multiple insert operations in a transaction block.
- Update cascades: Perform dependent updates atomically.
- Rollback on failure: Catch errors and abort the transaction.

[No sources needed since this section provides general guidance]

### Error Handling Patterns
Common patterns:
- Initialization errors: Ensure AppDatabase.initialize() is called before accessing the database; otherwise, providers throw descriptive errors.
- Connection errors: Handle failures during connection setup (e.g., missing wasm assets on Web).
- Validation errors: Rely on Drift’s generated validation to catch missing required fields.
- Sync errors: Log and continue processing other tables even if one fails.

Practical tips:
- Wrap database calls in try/catch blocks and map errors to user-friendly messages.
- Use debug logging to trace sync and migration issues.
- Validate inputs before issuing writes to prevent constraint violations.

**Section sources**
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [sync_service.dart:33-43](file://platform/shared/shared_db/lib/sync_service.dart#L33-L43)

### Data Validation Rules
- Unique constraints: username and email must be unique.
- Required fields: Many columns are non-nullable and expected during insert.
- Defaults: Timestamps and booleans have client-side defaults.
- Type safety: Drift-generated models enforce types and mapping.

Operational guidance:
- Validate business rules at the repository layer before persisting.
- Use Drift’s Insertable validation to catch missing fields early.
- Normalize data formats (e.g., timestamps, hashes) before insertion.

**Section sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [database.g.dart:1-200](file://platform/shared/shared_db/lib/database.g.dart#L1-L200)

### Repository Pattern Implementation
Although the shared_db package does not include repository implementations, it is recommended to create repositories that:
- Encapsulate all database interactions behind clean interfaces.
- Provide CRUD methods, complex queries, and batch operations.
- Abstract platform-specific behaviors and error handling.
- Integrate with SyncService for data synchronization.

Recommended structure:
- UserRepository: Manage Users, Favorites, and related queries.
- FlashcardRepository: Manage Flashcards and FlashcardReviews with spaced repetition logic.
- MediaRepository: Manage MediaCategories and MediaRecords with category filters.
- HistoryRepository: Manage ListeningHistory with progress tracking.

Example repository interface concepts:
- create(entity), update(entity), delete(id), getById(id)
- listByUser(userId, filters), search(query)
- batchInsert(entities), batchUpdate(entities)
- syncWithRemote(apiPath, dao)

[No sources needed since this section provides general guidance]

### Practical Examples

#### CRUD Operations
Conceptual steps:
- Create: Instantiate a Drift model, validate, and insert via repository.
- Read: Query by ID or filter conditions; return typed models.
- Update: Load entity, modify fields, and save changes.
- Delete: Remove by ID or condition.

Integration points:
- Use AppDatabase instance from database_provider.dart.
- Leverage generated DAOs and queries from Drift.

[No sources needed since this section provides general guidance]

#### Complex Queries
Conceptual steps:
- Join tables (e.g., Flashcards with FlashcardReviews) to compute review statistics.
- Filter by user and date ranges for ListeningHistory.
- Aggregate counts per category for MediaRecords.

Optimization tips:
- Use pre-defined indexes to speed up filtered queries.
- Limit result sets and paginate large lists.

[No sources needed since this section provides general guidance]

#### Batch Operations
Conceptual steps:
- Batch insert collections of entities within a transaction.
- Batch update existing records by IDs.
- Batch delete by conditions.

Error handling:
- Roll back on partial failures.
- Report which operations failed for retry logic.

[No sources needed since this section provides general guidance]

## Dependency Analysis
The shared_db package has clear dependencies:
- Drift ORM for schema and query generation.
- Platform-specific packages: drift/native.dart for IO platforms and drift/wasm.dart + sqlite3/wasm.dart for Web.
- Flutter Riverpod for dependency injection.
- Path utilities for file paths on IO platforms.

```mermaid
graph TB
App["Application Code"]
Repo["Repositories (recommended)"]
DP["database_provider.dart"]
DB["database.dart"]
CS["connection_stub.dart"]
CIO["connection_io.dart"]
CW["connection_web.dart"]
DRIFT["Drift ORM"]
NATIVE["drift/native.dart"]
WASM["drift/wasm.dart + sqlite3/wasm.dart"]
PATH["path_provider + path"]
App --> Repo
Repo --> DP
DP --> DB
DB --> CS
CS --> CIO
CS --> CW
CIO --> NATIVE
CW --> WASM
CIO --> PATH
DB --> DRIFT
```

**Diagram sources**
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [database.dart:1-225](file://platform/shared/shared_db/lib/database.dart#L1-L225)
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [connection_io.dart:1-12](file://platform/shared/shared_db/lib/connection_io.dart#L1-L12)
- [connection_web.dart:1-15](file://platform/shared/shared_db/lib/connection_web.dart#L1-L15)

**Section sources**
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [database.dart:1-225](file://platform/shared/shared_db/lib/database.dart#L1-L225)
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [connection_io.dart:1-12](file://platform/shared/shared_db/lib/connection_io.dart#L1-L12)
- [connection_web.dart:1-15](file://platform/shared/shared_db/lib/connection_web.dart#L1-L15)

## Performance Considerations
- Indexing: Use the provided indexes for common queries; add composite indexes where necessary.
- Pagination: Limit result sizes and implement cursor-based pagination for large datasets.
- Caching: Leverage AiCache for expensive computations and remote results.
- Transactions: Group related writes to minimize lock contention.
- Web considerations: Ensure sqlite3.wasm is available and IndexedDB is accessible; monitor memory usage.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Database not initialized: Ensure AppDatabase.initialize() is called before use; providers will throw informative errors if not initialized.
- Web asset loading: Verify sqlite3.wasm is served correctly and IndexedDbFileSystem can open the database.
- Migration failures: Confirm schemaVersion matches migration logic; inspect onUpgrade branches for missing steps.
- Sync errors: Check debug logs from SyncService; extend sync logic to handle network and conflict scenarios.

Actionable checks:
- Verify connection selection via conditional imports.
- Validate unique constraints and required fields before writes.
- Inspect generated models and queries for correctness.

**Section sources**
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)
- [database.dart:175-218](file://platform/shared/shared_db/lib/database.dart#L175-L218)
- [sync_service.dart:33-43](file://platform/shared/shared_db/lib/sync_service.dart#L33-L43)

## Conclusion
The shared database layer provides a robust, cross-platform foundation using Drift ORM. It centralizes schema and migrations, abstracts platform-specific connections, and offers a starting point for synchronization. By adopting repositories, applying indexing and transaction best practices, and following the outlined error handling and validation patterns, applications can achieve consistent, performant, and maintainable data access across iOS, Android, Web, and desktop platforms.