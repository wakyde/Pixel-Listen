# Synchronization Service

<cite>
**Referenced Files in This Document**
- [sync.py](file://platform/server/routers/sync.py)
- [database.py](file://platform/server/database.py)
- [auth.py](file://platform/server/middleware/auth.py)
- [config.py](file://platform/server/config.py)
- [sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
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
This document explains the data synchronization service that keeps local and remote databases consistent. It covers the sync algorithm, conflict resolution strategy, change detection, incremental sync behavior, error handling for network failures and partial syncs, configuration of sync intervals, monitoring progress, performance optimization techniques, batch processing, resource management, and the API endpoints used for remote synchronization along with authentication requirements.

The implementation consists of:
- A FastAPI server exposing REST endpoints for pulling and pushing changes.
- SQLAlchemy models defining the schema and a SyncStatus table to track server generation and last synced time.
- A Flutter shared library providing a periodic sync scheduler and table registration interface.
- Drift-based local database definitions mirroring the server schema.

## Project Structure
The synchronization feature spans both backend (Python/FastAPI) and frontend (Flutter/Dart):

```mermaid
graph TB
subgraph "Server"
SR["FastAPI Router<br/>/api/sync"]
DBM["SQLAlchemy Models<br/>Favorite, Flashcard, etc."]
SS["SyncStatus Model"]
AUTH["Auth Middleware<br/>JWT Bearer"]
CFG["Settings<br/>secret_key, database_url"]
end
subgraph "Client"
DART_DB["Drift Tables<br/>Favorites, Flashcards, etc."]
SYNC_DART["SyncService<br/>Periodic Scheduler"]
end
SYNC_DART --> SR
SR --> DBM
SR --> SS
SR --> AUTH
CFG --> SR
DART_DB --> SYNC_DART
```

**Diagram sources**
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:33-136](file://platform/server/database.py#L33-L136)
- [auth.py:12-52](file://platform/server/middleware/auth.py#L12-L52)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.dart:21-96](file://platform/shared/shared_db/lib/database.dart#L21-L96)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

**Section sources**
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:33-136](file://platform/server/database.py#L33-L136)
- [auth.py:12-52](file://platform/server/middleware/auth.py#L12-L52)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.dart:21-96](file://platform/shared/shared_db/lib/database.dart#L21-L96)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

## Core Components
- Server Sync Router: Exposes /api/sync/pull and /api/sync/push endpoints. Implements incremental pull by timestamp and push with upsert semantics per item. Tracks server_generation and last_synced_at in SyncStatus.
- Server Database Models: Define tables for favorites, flashcards, collocations, typing results, ab_history, and sync status.
- Client Sync Service: Provides a periodic timer to trigger sync operations and a registry for tables and their API paths.
- Client Database Schema: Mirrors server tables using Drift, including SyncStatus for tracking server generation and last synced time.

Key responsibilities:
- Change detection: Pull uses since parameter to filter rows by updated_at or created_at.
- Conflict resolution: Push performs per-item lookup by id; if existing, updates fields; otherwise inserts new row.
- Consistency: SyncStatus tracks server_generation and last_synced_at to coordinate future pulls.

**Section sources**
- [sync.py:18-47](file://platform/server/routers/sync.py#L18-L47)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)
- [database.py:33-136](file://platform/server/database.py#L33-L136)
- [database.dart:21-96](file://platform/shared/shared_db/lib/database.dart#L21-L96)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

## Architecture Overview
The synchronization flow is client-driven:
- The client periodically triggers SyncService.sync().
- The client calls GET /api/sync/pull?since=<timestamp> to fetch changed records.
- The client calls POST /api/sync/push with items to synchronize.
- The server validates requests via JWT bearer token, applies changes, and updates SyncStatus.

```mermaid
sequenceDiagram
participant Client as "Flutter App"
participant SyncSvc as "SyncService"
participant API as "FastAPI /api/sync"
participant Auth as "Auth Middleware"
participant DB as "SQLAlchemy Session"
Client->>SyncSvc : startPeriodicSync(interval)
SyncSvc->>Client : Timer.periodic -> sync()
Client->>API : GET /api/sync/pull?since=...
API->>Auth : get_current_user(token)
Auth-->>API : user_id
API->>DB : Query SyncStatus + filtered tables
DB-->>API : server_generation, rows
API-->>Client : {server_generation, favorites, flashcards, ...}
Client->>API : POST /api/sync/push {items}
API->>Auth : get_current_user(token)
Auth-->>API : user_id
API->>DB : Upsert items by id
API->>DB : Update SyncStatus.server_generation
DB-->>API : ok
API-->>Client : {imported, status}
```

**Diagram sources**
- [sync.py:60-146](file://platform/server/routers/sync.py#L60-L146)
- [auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [database.py:130-136](file://platform/server/database.py#L130-L136)
- [sync_service.dart:23-43](file://platform/shared/shared_db/lib/sync_service.dart#L23-L43)

## Detailed Component Analysis

### Server Sync Router (/api/sync)
- Endpoints:
  - GET /api/sync/pull: Returns server_generation and changed rows for each table, optionally filtered by since timestamp.
  - POST /api/sync/push: Accepts an array of items with table, id, data, and updated_at; upserts into the corresponding table and updates SyncStatus.
- Change Detection:
  - Pull filters rows by updated_at > since when available; otherwise falls back to created_at.
  - Only tables with user_id are considered for user-scoped sync.
- Conflict Resolution:
  - Push checks for existing rows by id; if present, updates attributes and refreshes updated_at; otherwise inserts a new row.
- Consistency Tracking:
  - SyncStatus stores server_generation and last_synced_at per user; incrementing generation on successful push ensures clients can detect subsequent changes.

```mermaid
flowchart TD
Start(["Pull Request"]) --> CheckSince["Parse 'since' timestamp"]
CheckSince --> BuildQuery["Build queries per table<br/>filter by user_id and since"]
BuildQuery --> Execute["Execute queries and serialize rows"]
Execute --> ReturnPull["Return server_generation + rows"]
StartPush(["Push Request"]) --> ValidateItem["Validate table mapping"]
ValidateItem --> LookupExisting["Lookup by id"]
LookupExisting --> Exists{"Exists?"}
Exists --> |Yes| UpdateFields["Update fields and updated_at"]
Exists --> |No| InsertNew["Insert new row"]
UpdateFields --> Commit["Commit transaction"]
InsertNew --> Commit
Commit --> UpdateStatus["Increment server_generation<br/>Set last_synced_at"]
UpdateStatus --> ReturnPush["Return imported count and status"]
```

**Diagram sources**
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)

**Section sources**
- [sync.py:18-47](file://platform/server/routers/sync.py#L18-L47)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)

### Server Database Models and SyncStatus
- Tables:
  - Favorites, Flashcards, Collocations, TypingResult, AbHistory include user_id and timestamps where applicable.
  - SyncStatus includes user_id, last_synced_at, server_generation.
- Purpose:
  - Provide authoritative state for server-side persistence and consistency tracking.

```mermaid
classDiagram
class Favorite {
+string id
+string user_id
+string type
+text text
+text context
+string cefr_level
+float media_time
+string cue_id
+datetime created_at
+datetime updated_at
}
class Flashcard {
+string id
+string user_id
+text front_text
+text front_hint
+text back_answer
+text back_meaning
+text back_original
+text media_file_path
+string media_file_id
+float media_time
+string cue_id
+text source_title
+text tags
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
class Collocation {
+string id
+string user_id
+string type
+text text
+text meaning
+string source_cue_id
+text source_text
+bool ai_detected
+datetime created_at
}
class TypingResult {
+string id
+string user_id
+string cue_id
+text expected
+text typed
+float accuracy
+datetime created_at
}
class AbHistory {
+string id
+string user_id
+string label
+float point_a
+float point_b
+datetime created_at
}
class SyncStatus {
+string user_id
+datetime last_synced_at
+int server_generation
}
```

**Diagram sources**
- [database.py:33-136](file://platform/server/database.py#L33-L136)

**Section sources**
- [database.py:33-136](file://platform/server/database.py#L33-L136)

### Client SyncService (Flutter)
- Responsibilities:
  - Register tables with DAO references and API paths.
  - Start/stop periodic sync using a Timer.
  - Provide a sync() method to orchestrate synchronization across registered tables.
- Current State:
  - The sync() method contains placeholder logic and logging; actual HTTP calls and diffing are not implemented yet.

```mermaid
classDiagram
class SyncService {
-Map~String,_SyncTableConfig~ _tables
-Timer _syncTimer
+registerTable(tableName, dao, apiPath) void
+startPeriodicSync(interval) void
+stopPeriodicSync() void
+sync() Future<void>
}
class _SyncTableConfig {
+string tableName
+dynamic dao
+string apiPath
}
SyncService --> _SyncTableConfig : "manages"
```

**Diagram sources**
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)

**Section sources**
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)

### Client Database Schema (Drift)
- Mirrors server tables:
  - Users, Favorites, Collocations, Flashcards, FlashcardReviews, SyncStatus, ListeningHistory, AiCache, MediaCategories, MediaRecords.
- Includes migration strategy and indexes for performance.

```mermaid
erDiagram
USERS {
string id PK
string username UK
string email UK
string passwordHash
datetime createdAt
datetime updatedAt
}
FAVORITES {
string id PK
string userId
string type
string contentText
string context
string cefrLevel
float mediaTime
string cueId
datetime createdAt
datetime updatedAt
}
COLLOCATIONS {
string id PK
string userId
string type
string collocationText
string meaning
string sourceCueId
string sourceText
bool aiDetected
datetime createdAt
}
FLASHCARDS {
string id PK
string userId
string frontText
string frontHint
string backAnswer
string backMeaning
string backOriginal
string mediaFilePath
string mediaFileId
float mediaTime
string cueId
string sourceTitle
string tags
int reviewCount
datetime nextReviewAt
float easeFactor
float interval
bool aiGenerated
string examples
datetime createdAt
datetime updatedAt
}
FLASHCARD_REVIEWS {
string id PK
string flashcardId
int rating
datetime reviewedAt
}
SYNC_STATUS {
string userId PK
datetime lastSyncedAt
int serverGeneration
}
```

**Diagram sources**
- [database.dart:9-96](file://platform/shared/shared_db/lib/database.dart#L9-L96)

**Section sources**
- [database.dart:9-96](file://platform/shared/shared_db/lib/database.dart#L9-L96)

## Dependency Analysis
- Server dependencies:
  - FastAPI router depends on auth middleware for JWT validation.
  - Router depends on SQLAlchemy session and models for querying/updating data.
  - Settings provide secret_key and database_url.
- Client dependencies:
  - SyncService orchestrates periodic tasks and table registrations.
  - Drift database defines local schema and migrations.

```mermaid
graph LR
AUTH["Auth Middleware"] --> ROUTER["Sync Router"]
ROUTER --> MODELS["SQLAlchemy Models"]
ROUTER --> SESSION["AsyncSession"]
SETTINGS["Settings"] --> ROUTER
SYNC_DART["SyncService"] --> DRIFT["Drift Tables"]
```

**Diagram sources**
- [sync.py:9-13](file://platform/server/routers/sync.py#L9-L13)
- [auth.py:12-52](file://platform/server/middleware/auth.py#L12-L52)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)

**Section sources**
- [sync.py:9-13](file://platform/server/routers/sync.py#L9-L13)
- [auth.py:12-52](file://platform/server/middleware/auth.py#L12-L52)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)

## Performance Considerations
- Incremental Sync:
  - Use the since parameter to limit payload size and reduce bandwidth.
- Batch Processing:
  - Group multiple items in a single push request to minimize round trips.
- Indexing:
  - Ensure indexes exist on frequently queried columns such as user_id and timestamps.
- Resource Management:
  - Limit concurrent sync operations to avoid overwhelming the device or server.
- Caching:
  - Cache server_generation locally to avoid unnecessary pulls when unchanged.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Authentication Failures:
  - Ensure a valid JWT bearer token is provided; invalid tokens result in 401 Unauthorized.
- Network Errors:
  - Implement retry logic with exponential backoff on the client side for failed pull/push calls.
- Partial Syncs:
  - If push fails mid-way, re-run the push with only the failed items; rely on id-based upsert semantics to avoid duplicates.
- Data Conflicts:
  - Since push updates existing rows by id, ensure client-generated ids are stable and unique.
- Monitoring Progress:
  - Track server_generation and last_synced_at to determine whether further pulls are necessary.
  - Log sync events and errors from SyncService for diagnostics.

**Section sources**
- [auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [sync.py:60-146](file://platform/server/routers/sync.py#L60-L146)
- [sync_service.dart:23-43](file://platform/shared/shared_db/lib/sync_service.dart#L23-L43)

## Conclusion
The synchronization service provides a foundation for keeping local and remote data consistent through incremental pull and upsert-based push operations. The server tracks SyncStatus to coordinate future syncs, while the client offers a periodic scheduler to automate synchronization. To fully realize robust sync behavior, implement client-side HTTP calls within SyncService.sync(), add conflict resolution strategies tailored to your data model, and enhance error handling and progress monitoring.

[No sources needed since this section summarizes without analyzing specific files]