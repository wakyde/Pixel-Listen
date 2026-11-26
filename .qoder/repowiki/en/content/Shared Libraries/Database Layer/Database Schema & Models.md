# Database Schema & Models

<cite>
**Referenced Files in This Document**   
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [database.g.dart](file://platform/shared/shared_db/lib/database.g.dart)
- [database_provider.dart](file://platform/shared/shared_db/lib/database_provider.dart)
- [sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
- [pubspec.yaml](file://platform/shared/shared_db/pubspec.yaml)
- [favorites_store.dart](file://platform/plugins/english_listening/lib/providers/favorites_store.dart)
- [listening_history_store.dart](file://platform/plugins/english_listening/lib/providers/listening_history_store.dart)
- [media_category_provider.dart](file://platform/plugins/english_listening/lib/providers/media_category_provider.dart)
- [media_record_provider.dart](file://platform/plugins/english_listening/lib/providers/media_record_provider.dart)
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
This document explains the database schema and entity models built with Drift ORM for the shared data layer. It covers table definitions, field types, constraints, relationships, migration strategy, generated code patterns, indexing, and practical examples of extending the schema and writing complex queries. The goal is to make the design accessible to both developers and non-technical readers while providing precise references to the source files.

## Project Structure
The database schema lives in a shared Flutter package that exposes:
- A Drift database definition with tables and migrations
- Generated type-safe model classes and DAOs
- A provider for accessing the database instance
- A basic sync service skeleton for future synchronization features

```mermaid
graph TB
subgraph "shared_db"
DB["database.dart<br/>Drift tables + migrations"]
GEN["database.g.dart<br/>Generated models + DAOs"]
PROV["database_provider.dart<br/>AppDatabase accessor"]
SYNC["sync_service.dart<br/>Sync scaffolding"]
end
subgraph "english_listening plugin"
FAV["favorites_store.dart"]
LH["listening_history_store.dart"]
CAT["media_category_provider.dart"]
MR["media_record_provider.dart"]
end
DB --> GEN
PROV --> DB
FAV --> GEN
LH --> GEN
CAT --> GEN
MR --> GEN
SYNC -.-> GEN
```

**Diagram sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [database.g.dart:1-800](file://platform/shared/shared_db/lib/database.g.dart#L1-L800)
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)
- [favorites_store.dart:142-207](file://platform/plugins/english_listening/lib/providers/favorites_store.dart#L142-L207)
- [listening_history_store.dart:44-146](file://platform/plugins/english_listening/lib/providers/listening_history_store.dart#L44-L146)
- [media_category_provider.dart:30-78](file://platform/plugins/english_listening/lib/providers/media_category_provider.dart#L30-L78)
- [media_record_provider.dart:34-112](file://platform/plugins/english_listening/lib/providers/media_record_provider.dart#L34-L112)

**Section sources**
- [database.dart:1-225](file://platform/shared/shared_db/lib/database.dart#L1-L225)
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [sync_service.dart:1-56](file://platform/shared/shared_db/lib/sync_service.dart#L1-L56)
- [pubspec.yaml:1-28](file://platform/shared/shared_db/pubspec.yaml#L1-L28)

## Core Components
The core data layer defines ten Drift tables and one database class with migrations. Each table maps to a generated Dart model and companion class used by typed queries.

Key responsibilities:
- Users: identity and authentication metadata
- Favorites: user-curated content snippets
- Collocations: vocabulary pairs with optional AI detection
- Flashcards: spaced repetition cards with review state
- FlashcardReviews: per-card review history
- SyncStatus: last-synced metadata per user
- ListeningHistory: playback progress and media metadata
- AiCache: cached AI responses keyed by input hash
- MediaCategories: categorization for media items
- MediaRecords: media assets linked to categories and users

Table overview (high level):
- Users: primary key id; unique username and email; timestamps
- Favorites: primary key id; foreign-key-like userId; optional context, CEFR level, media time, cueId; timestamps
- Collocations: primary key id; userId; text fields; boolean aiDetected; timestamp
- Flashcards: primary key id; userId; front/back content; optional media path/id/time; cueId; tags; review counters; timestamps; AI flag; examples
- FlashcardReviews: primary key id; flashcardId; rating; reviewedAt
- SyncStatus: composite primary key userId; lastSyncedAt; serverGeneration
- ListeningHistory: primary key id; userId; media paths/content; progress/duration; episode info; timestamps
- AiCache: primary key cacheKey; taskType; inputHash; response; createdAt; expiresAt
- MediaCategories: primary key id; name; icon; type; platform; sortOrder; createdAt
- MediaRecords: primary key id; userId; categoryId; name; path; subtitle fields; thumbnailUrl; duration; timestamps

Relationships:
- Logical foreign keys exist via userId across multiple tables, but no SQL foreign key constraints are declared at the schema level.
- FlashcardReviews logically reference Flashcards via flashcardId.
- MediaRecords logically reference MediaCategories via categoryId.

Constraints:
- Unique constraints on Users.username and Users.email
- Client-side defaults for ids and timestamps
- Nullable fields where appropriate
- Boolean and numeric defaults for flags and counters

**Section sources**
- [database.dart:9-157](file://platform/shared/shared_db/lib/database.dart#L9-L157)
- [database.g.dart:1-800](file://platform/shared/shared_db/lib/database.g.dart#L1-L800)

## Architecture Overview
The architecture follows a layered approach:
- Data access layer: Drift tables and generated DAOs
- Service/store layer: Providers and stores encapsulate business logic and CRUD operations
- UI layer: Screens consume providers/stores

```mermaid
sequenceDiagram
participant UI as "UI Layer"
participant Store as "Store/Provider"
participant DB as "Drift AppDatabase"
participant Gen as "Generated DAOs"
UI->>Store : Call store method
Store->>DB : Access db.managers or direct queries
DB-->>Gen : Typed DAOs for tables
Gen-->>Store : Results as typed models
Store-->>UI : State updates / values
```

**Diagram sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [database.g.dart:1-800](file://platform/shared/shared_db/lib/database.g.dart#L1-L800)
- [favorites_store.dart:142-207](file://platform/plugins/english_listening/lib/providers/favorites_store.dart#L142-L207)
- [listening_history_store.dart:44-146](file://platform/plugins/english_listening/lib/providers/listening_history_store.dart#L44-L146)
- [media_category_provider.dart:30-78](file://platform/plugins/english_listening/lib/providers/media_category_provider.dart#L30-L78)
- [media_record_provider.dart:34-112](file://platform/plugins/english_listening/lib/providers/media_record_provider.dart#L34-L112)

## Detailed Component Analysis

### Database Class and Migrations
The AppDatabase class declares all tables and manages schema evolution through MigrationStrategy.

Highlights:
- schemaVersion is set to 4
- onUpgrade handles incremental changes:
  - Version < 2: create MediaCategories and MediaRecords tables
  - Version < 3: add indexes for performance-critical columns
  - Version < 4: add examples column to Flashcards
- Initialization helper returns an AppDatabase instance using openConnection()

Migration flow:

```mermaid
flowchart TD
Start(["AppDatabase.initialize"]) --> CheckVer["Read current schemaVersion"]
CheckVer --> Upgrade{"from < target version?"}
Upgrade --> |Yes| ApplyStep["Apply step-specific changes"]
ApplyStep --> NextStep{"Next version check"}
NextStep --> |More steps| ApplyStep
NextStep --> |No| Done(["Schema ready"])
Upgrade --> |No| Done
```

**Diagram sources**
- [database.dart:175-218](file://platform/shared/shared_db/lib/database.dart#L175-L218)

**Section sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)

### Entity Models and Generated Code Patterns
Each Table class generates:
- A typed model class (e.g., User, Favorite)
- A companion class (e.g., UsersCompanion) for safe inserts/updates
- A $XxxTable class with column metadata, mapping, validation, and aliasing
- DAO methods under db.managers for CRUD operations

Example pattern:
- Define a Table subclass with columns and primaryKey
- Run build_runner to generate database.g.dart
- Use db.managers.<table>.select(), insert(), update(), delete()

```mermaid
classDiagram
class Users {
+id
+username
+email
+passwordHash
+createdAt
+updatedAt
+primaryKey
}
class User {
+id
+username
+email
+passwordHash
+createdAt
+updatedAt
}
class UsersCompanion {
+toColumns()
+insert(...)
}
class $UsersTable {
+columns
+map()
+validateIntegrity()
}
Users <|.. $UsersTable : "generated"
User <.. $UsersTable : "mapped"
UsersCompanion <.. $UsersTable : "used for writes"
```

**Diagram sources**
- [database.dart:9-19](file://platform/shared/shared_db/lib/database.dart#L9-L19)
- [database.g.dart:1-412](file://platform/shared/shared_db/lib/database.g.dart#L1-L412)

**Section sources**
- [database.dart:9-157](file://platform/shared/shared_db/lib/database.dart#L9-L157)
- [database.g.dart:1-800](file://platform/shared/shared_db/lib/database.g.dart#L1-L800)

### Indexing Strategy
Indexes added during migration v2→v3:
- idx_favorites_user_id on favorites(user_id)
- idx_flashcards_user_id on flashcards(user_id)
- idx_flashcards_next_review on flashcards(user_id, next_review_at)
- idx_fr_flashcard_id on flashcard_reviews(flashcard_id)
- idx_lh_user_id on listening_history(user_id)
- idx_mr_user_category on media_records(user_id, category_id)

These indexes optimize:
- Filtering by user
- Spaced repetition scheduling queries
- Review history lookups
- Media record queries grouped by user and category

```mermaid
flowchart TD
A["User queries"] --> I1["idx_favorites_user_id"]
B["Flashcard scheduling"] --> I2["idx_flashcards_user_id"]
B --> I3["idx_flashcards_next_review"]
C["Review history"] --> I4["idx_fr_flashcard_id"]
D["Listening history"] --> I5["idx_lh_user_id"]
E["Media records by user/category"] --> I6["idx_mr_user_category"]
```

**Diagram sources**
- [database.dart:188-212](file://platform/shared/shared_db/lib/database.dart#L188-L212)

**Section sources**
- [database.dart:182-218](file://platform/shared/shared_db/lib/database.dart#L182-L218)

### Relationships and Referential Integrity
Logical relationships:
- Favorites.userId → Users.id
- FlashcardReviews.flashcardId → Flashcards.id
- MediaRecords.categoryId → MediaCategories.id
- ListeningHistory.userId → Users.id
- Collocations.userId → Users.id

Note: No SQL foreign key constraints are declared in the schema. Enforcing referential integrity must be done at the application layer (e.g., preventing deletion of referenced entities or cascading deletes).

Recommendations:
- Add explicit foreign key constraints if strict integrity is required
- Implement cascade rules in services when deleting parent entities
- Validate existence of referenced IDs before inserts

**Section sources**
- [database.dart:21-156](file://platform/shared/shared_db/lib/database.dart#L21-L156)

### Query Examples from Stores
Typical query patterns used by plugins:

- Favorites store:
  - Filter by id and delete
  - Bulk delete by id list
- Listening history store:
  - Select with filters
  - Update existing rows
  - Insert new rows using companions
  - Delete by filters
- Media category provider:
  - Select all categories
  - Insert new categories
  - Delete categories and associated records
- Media record provider:
  - Select records with filters
  - Upsert behavior via select + update/insert
  - Delete by filters

```mermaid
sequenceDiagram
participant Store as "Store/Provider"
participant DB as "Drift AppDatabase"
participant DAO as "Generated DAO"
Store->>DB : select(db.mediaRecords).where(...)
DB-->>DAO : Build typed query
DAO-->>Store : List<MediaRecord>
Store->>DB : into(db.mediaRecords).insert(MediaRecordsCompanion.insert(...))
DB-->>DAO : Execute insert
DAO-->>Store : Success
```

**Diagram sources**
- [listening_history_store.dart:44-146](file://platform/plugins/english_listening/lib/providers/listening_history_store.dart#L44-L146)
- [media_category_provider.dart:30-78](file://platform/plugins/english_listening/lib/providers/media_category_provider.dart#L30-L78)
- [media_record_provider.dart:34-112](file://platform/plugins/english_listening/lib/providers/media_record_provider.dart#L34-L112)

**Section sources**
- [favorites_store.dart:142-207](file://platform/plugins/english_listening/lib/providers/favorites_store.dart#L142-L207)
- [listening_history_store.dart:44-146](file://platform/plugins/english_listening/lib/providers/listening_history_store.dart#L44-L146)
- [media_category_provider.dart:30-78](file://platform/plugins/english_listening/lib/providers/media_category_provider.dart#L30-L78)
- [media_record_provider.dart:34-112](file://platform/plugins/english_listening/lib/providers/media_record_provider.dart#L34-L112)

### Custom Tables and Complex Queries
Guidance:
- To define a custom table:
  - Create a new Table subclass with typed columns
  - Add it to the @DriftDatabase annotation
  - Increment schemaVersion and implement onUpgrade to create the table
- For complex queries:
  - Use select().join() for multi-table joins
  - Use computed columns and expressions for derived values
  - Leverage generated companions for safe inserts/updates

Best practices:
- Keep column names consistent with generated SQL names
- Use nullable fields sparingly; prefer default values
- Add indexes for frequently filtered/joined columns

[No sources needed since this section provides general guidance]

### Data Transformations
Transformations typically occur in stores/providers:
- Map raw database rows to domain models
- Convert timestamps and numeric fields
- Aggregate results (counts, summaries)
- Serialize to JSON for API calls

Use generated model constructors and toJson helpers for consistency.

[No sources needed since this section provides general guidance]

## Dependency Analysis
External dependencies relevant to the database layer:
- drift: ORM and code generation
- sqlite3: SQLite backend
- flutter_riverpod: dependency injection for database provider
- path_provider/path: file path utilities for connection setup

```mermaid
graph LR
APP["App Code"] --> SD["shared_db"]
SD --> DRIFT["drift"]
SD --> SQLITE["sqlite3"]
SD --> RIVERPOD["flutter_riverpod"]
SD --> PATHS["path_provider/path"]
```

**Diagram sources**
- [pubspec.yaml:10-27](file://platform/shared/shared_db/pubspec.yaml#L10-L27)

**Section sources**
- [pubspec.yaml:1-28](file://platform/shared/shared_db/pubspec.yaml#L1-L28)

## Performance Considerations
- Indexes:
  - Ensure indexes exist for high-cardinality filter columns (user_id, next_review_at)
  - Consider composite indexes for common query patterns
- Query optimization:
  - Prefer selective filters to reduce result sets
  - Use pagination for large lists
- Defaults:
  - Use clientDefault for ids and timestamps to avoid round-trips
- Concurrency:
  - Avoid long-running transactions on the main thread
  - Batch writes where possible

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Database not initialized:
  - Ensure AppDatabase.initialize() is called before accessing the database
  - Use getAppDatabase() to retrieve the singleton instance
- Migration failures:
  - Verify schemaVersion increments correctly
  - Ensure onUpgrade handles all intermediate versions
- Missing indexes:
  - Confirm migration steps created expected indexes
  - Re-run migrations in development environments to validate

**Section sources**
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [database.dart:175-218](file://platform/shared/shared_db/lib/database.dart#L175-L218)

## Conclusion
The shared database layer uses Drift to provide a type-safe, maintainable schema with clear migration strategies. Tables are well-defined with logical relationships, and indexes support common query patterns. Extending the schema involves adding new Table classes, updating @DriftDatabase, and implementing onUpgrade steps. Adhering to these patterns ensures backward compatibility and predictable evolution.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### How Drift Code Generation Works
- Define Table subclasses and annotate the database class with @DriftDatabase
- Run build_runner to generate database.g.dart containing:
  - Model classes and companions
  - DAO methods under db.managers
  - Column metadata and mappings
- Use generated types for queries and mutations

```mermaid
flowchart TD
A["Define Tables + @DriftDatabase"] --> B["Run build_runner"]
B --> C["Generate database.g.dart"]
C --> D["Use db.managers.* in app code"]
```

**Diagram sources**
- [database.dart:163-176](file://platform/shared/shared_db/lib/database.dart#L163-L176)
- [database.g.dart:1-800](file://platform/shared/shared_db/lib/database.g.dart#L1-L800)

### Backward Compatibility Guidelines
- Always increment schemaVersion when changing the schema
- Implement onUpgrade for each version transition
- Prefer additive changes (new tables/columns) over destructive ones
- Test migrations against older schemas in CI

[No sources needed since this section provides general guidance]