# Database Synchronization

<cite>
**Referenced Files in This Document**
- [sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [database_provider.dart](file://platform/shared/shared_db/lib/database_provider.dart)
- [connection_io.dart](file://platform/shared/shared_db/lib/connection_io.dart)
- [sync.py](file://platform/server/routers/sync.py)
- [database.py](file://platform/server/database.py)
- [OPTIMIZATION_PLAN.md](file://OPTIMIZATION_PLAN.md)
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
This document explains the database synchronization system in Pixel Listen, focusing on its offline-first architecture, local Drift database operations, and cloud synchronization mechanisms. It details how changes are tracked locally, how incremental sync protocols work between client and server, and how conflicts are resolved using a Last-Write-Wins strategy based on timestamps. It also covers schema versioning and migration handling for both client and server, as well as the current state of batch processing and network retry logic.

## Project Structure
The synchronization system spans two main areas:
- Client-side (Flutter/Dart): Local Drift database definitions, connection setup, provider wiring, and a placeholder sync service orchestrating periodic sync tasks.
- Server-side (Python/FastAPI): Sync endpoints for pulling and pushing data, with SQLAlchemy models and a sync status table to track server generation and last synced time.

```mermaid
graph TB
subgraph "Client (Flutter)"
DB["Drift AppDatabase<br/>Tables + Migrations"]
Conn["Connection Layer<br/>(Native/Web)"]
Provider["AppDatabase Provider"]
SyncSvc["SyncService<br/>(Periodic Sync)"]
end
subgraph "Server (FastAPI)"
Router["Sync Router<br/>/api/sync/pull, /api/sync/push"]
Models["SQLAlchemy Models"]
Status["SyncStatus Table"]
end
SyncSvc --> Router
Router --> Models
Router --> Status
Provider --> DB
DB --> Conn
```

**Diagram sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:130-136](file://platform/server/database.py#L130-L136)

**Section sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)

## Core Components
- Local Drift database schema and migrations define tables such as favorites, flashcards, collocations, listening history, AI cache, media categories, and media records. The database exposes a schema version and migration strategy for upgrades.
- Connection layer provides platform-specific database connections (native or web).
- AppDatabase provider wires the database instance into the app via Riverpod.
- SyncService is a static orchestrator that registers syncable tables and runs periodic sync jobs.
- Server sync router implements pull and push endpoints, mapping client table names to server models and maintaining a SyncStatus record per user.

Key responsibilities:
- Offline-first storage and querying via Drift.
- Incremental change tracking using timestamps and server generation counters.
- Conflict resolution using Last-Write-Wins semantics.
- Schema evolution through Drift migrations on the client and auto-create on the server.

**Section sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:130-136](file://platform/server/database.py#L130-L136)

## Architecture Overview
The system follows an offline-first pattern:
- All writes happen locally first against the Drift database.
- A background task triggers periodic synchronization.
- The client pushes only changed rows since the last successful sync.
- The server applies changes and increments a server generation counter.
- The client pulls changes since the last synced timestamp and reconciles them locally.

```mermaid
sequenceDiagram
participant App as "App"
participant SyncSvc as "SyncService"
participant LocalDB as "Drift AppDatabase"
participant API as "FastAPI /api/sync"
participant ServerDB as "SQLAlchemy Models + SyncStatus"
App->>SyncSvc : startPeriodicSync(interval)
SyncSvc->>SyncSvc : sync()
SyncSvc->>LocalDB : read changed rows by updated_at
SyncSvc->>API : POST /api/sync/push {last_synced_at, items}
API->>ServerDB : upsert rows, update SyncStatus.server_generation
API-->>SyncSvc : {imported, status}
SyncSvc->>API : GET /api/sync/pull?since=last_synced_at
API->>ServerDB : query rows since since
API-->>SyncSvc : {server_generation, tables...}
SyncSvc->>LocalDB : reconcile and apply server rows
```

**Diagram sources**
- [sync_service.dart:23-43](file://platform/shared/shared_db/lib/sync_service.dart#L23-L43)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)

## Detailed Component Analysis

### Client-Side Sync Service
Responsibilities:
- Register syncable tables with their DAOs and API paths.
- Start and stop periodic sync timers.
- Execute sync cycles across registered tables.

Current implementation notes:
- The sync method iterates over registered tables and logs progress; actual data exchange is not yet implemented in this file.
- Periodic sync uses a Timer to call sync at a fixed interval.

```mermaid
classDiagram
class SyncService {
-static Map~String,_SyncTableConfig~ _tables
-static Timer? _syncTimer
+registerTable(tableName, dao, apiPath) void
+startPeriodicSync(interval) void
+stopPeriodicSync() void
+sync() Future~void~
}
class _SyncTableConfig {
+String tableName
+dynamic dao
+String apiPath
}
SyncService --> _SyncTableConfig : "uses"
```

**Diagram sources**
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)

**Section sources**
- [sync_service.dart:4-56](file://platform/shared/shared_db/lib/sync_service.dart#L4-L56)

### Local Drift Database and Migrations
Responsibilities:
- Define all persistent tables used by the application.
- Provide a unified AppDatabase entry point.
- Manage schema versioning and migrations.

Key aspects:
- Tables include users, favorites, collocations, flashcards, flashcard reviews, sync status, listening history, AI cache, media categories, and media records.
- Schema version is set to 4 with explicit migration steps for adding tables, indexes, and columns.
- Connection layer opens a native database file under the application documents directory.

```mermaid
flowchart TD
Start(["AppDatabase.initialize"]) --> OpenConn["openConnection()<br/>NativeDatabase.createInBackground"]
OpenConn --> CreateDB["AppDatabase(e)"]
CreateDB --> CheckVersion{"schemaVersion"}
CheckVersion --> |4| RunMigrations["MigrationStrategy.onUpgrade<br/>create tables/indexes/add columns"]
RunMigrations --> Ready(["Ready for queries"])
```

**Diagram sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)

**Section sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)

### Server-Side Sync Endpoints
Responsibilities:
- Expose REST endpoints for incremental pull and push.
- Map client table names to server models.
- Maintain SyncStatus per user to track server generation and last synced time.

Pull endpoint behavior:
- Reads SyncStatus to determine server_generation.
- Optionally filters rows by since timestamp if available.
- Returns serialized rows grouped by table.

Push endpoint behavior:
- Upserts rows by id, setting user_id from authenticated context.
- Updates updated_at where applicable.
- Increments server_generation and updates last_synced_at.

```mermaid
sequenceDiagram
participant Client as "SyncService"
participant Pull as "GET /api/sync/pull"
participant Push as "POST /api/sync/push"
participant Models as "SQLAlchemy Models"
participant Status as "SyncStatus"
Client->>Pull : ?since=last_synced_at
Pull->>Status : select by user_id
Pull->>Models : query tables filtered by since
Pull-->>Client : {server_generation, tables...}
Client->>Push : {last_synced_at, items[]}
Push->>Models : upsert by id
Push->>Status : increment server_generation, update last_synced_at
Push-->>Client : {imported, status}
```

**Diagram sources**
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)
- [database.py:130-136](file://platform/server/database.py#L130-L136)

**Section sources**
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:130-136](file://platform/server/database.py#L130-L136)

### Data Consistency and Conflict Resolution
Conflict resolution strategy:
- Last-Write-Wins (LWW) based on timestamps.
- For tables with updated_at, compare timestamps to decide whether to overwrite local rows with server rows.
- For tables without updated_at, fallback to created_at or other relevant timestamps.

Incremental sync protocol:
- Client tracks last_synced_at and sends it during push.
- Server responds with server_generation and returns rows modified after the provided since timestamp.
- Client reconciles server rows locally, applying LWW rules.

```mermaid
flowchart TD
Start(["Reconcile Server Rows"]) --> HasUpdatedAt{"Row has updated_at?"}
HasUpdatedAt --> |Yes| CompareTS["Compare local.updated_at vs server.updated_at"]
HasUpdatedAt --> |No| FallbackTS["Use created_at or reviewed_at"]
CompareTS --> Newer{"Server newer?"}
FallbackTS --> Newer
Newer --> |Yes| Apply["Apply server row locally"]
Newer --> |No| Skip["Keep local row"]
Apply --> Next["Next Row"]
Skip --> Next
Next --> Done(["Done"])
```

**Diagram sources**
- [OPTIMIZATION_PLAN.md:280-296](file://OPTIMIZATION_PLAN.md#L280-L296)

**Section sources**
- [OPTIMIZATION_PLAN.md:280-296](file://OPTIMIZATION_PLAN.md#L280-L296)

### Batch Processing for Large Datasets
Current state:
- The server’s push endpoint processes items one-by-one within a single request body.
- There is no explicit pagination or chunking mechanism in the current implementation.
- For large datasets, consider batching requests or implementing server-side pagination to avoid oversized payloads.

Recommendations:
- Implement client-side batching to split large change sets into multiple push requests.
- Add server-side support for paginated pull responses with cursors or offsets.

[No sources needed since this section provides general guidance]

### Network Retry Logic and Error Recovery
Current state:
- The SyncService does not implement retry logic or exponential backoff.
- No circuit breaker or queue-based persistence for failed sync operations is present.

Recommendations:
- Introduce retry with exponential backoff and jitter for transient network errors.
- Persist pending changes to a local queue and process them when connectivity is restored.
- Add error categorization (network, validation, conflict) to guide recovery strategies.

[No sources needed since this section provides general guidance]

## Dependency Analysis
The following diagram shows the dependencies among core components:

```mermaid
graph LR
SyncSvc["SyncService"] --> API["FastAPI Sync Router"]
API --> Models["SQLAlchemy Models"]
API --> Status["SyncStatus"]
Provider["AppDatabase Provider"] --> DB["Drift AppDatabase"]
DB --> Conn["Connection Layer"]
```

**Diagram sources**
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:130-136](file://platform/server/database.py#L130-L136)
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)

**Section sources**
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)

## Performance Considerations
- Use indexes defined in Drift migrations to optimize queries by user_id and review scheduling fields.
- Limit payload sizes by batching push requests and using incremental pull with since timestamps.
- Avoid unnecessary full-table scans by filtering on updated_at or created_at.
- Consider lazy loading of large text fields (e.g., subtitle content) and caching frequently accessed data.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Sync not starting: Ensure SyncService.startPeriodicSync is called with a valid interval and that tables are registered before starting sync.
- Missing data after sync: Verify that tables have updated_at or appropriate fallback timestamps; confirm server returns rows since last_synced_at.
- Conflicts not resolved: Confirm LWW logic compares timestamps correctly; ensure server updates updated_at on write operations.
- Migration failures: Check schemaVersion and MigrationStrategy steps; ensure new columns and indexes are added in correct order.

Operational checks:
- Validate that AppDatabase.initialize is called before accessing the database.
- Confirm connection layer points to the correct storage path on each platform.
- Inspect server SyncStatus to verify server_generation increments and last_synced_at updates after successful pushes.

**Section sources**
- [sync_service.dart:23-43](file://platform/shared/shared_db/lib/sync_service.dart#L23-L43)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [sync.py:60-146](file://platform/server/routers/sync.py#L60-L146)

## Conclusion
Pixel Listen’s synchronization system adopts an offline-first approach with a clear separation between local Drift storage and FastAPI-backed cloud services. The current implementation provides foundational sync orchestration on the client and robust pull/push endpoints on the server, including timestamp-based conflict resolution and server generation tracking. While the SyncService currently serves as a scaffold for periodic sync, integrating actual change tracking, batching, retry logic, and comprehensive reconciliation will further strengthen reliability and performance. Schema versioning and migrations are well-defined on the client side, ensuring smooth evolution of the data model.