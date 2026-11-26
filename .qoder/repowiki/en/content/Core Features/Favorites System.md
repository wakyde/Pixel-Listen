# Favorites System

<cite>
**Referenced Files in This Document**
- [favorites.py](file://platform/server/routers/favorites.py)
- [sync.py](file://platform/server/routers/sync.py)
- [database.py](file://platform/server/database.py)
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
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
10. [Appendices](#appendices)

## Introduction
This document explains the favorites system for saving and organizing learning items such as words, collocations, phrases, and sentences. It covers:
- How saved items are categorized and how metadata is preserved
- The database schema for favorites and its relationship to original media sources
- Search and filtering capabilities for large collections
- Synchronization between local storage and cloud backup
- Programmatic favorite management, bulk operations, and export/import patterns
- Data migration strategies and conflict resolution during synchronization

The system consists of a FastAPI server with SQLAlchemy models and a Flutter shared database using Drift, plus a sync service skeleton for periodic synchronization.

## Project Structure
The favorites feature spans both backend and frontend layers:
- Backend API endpoints for listing, creating, and deleting favorites
- Server-side data models defining the favorites table and related entities
- Client-side Drift tables mirroring server schemas
- Sync endpoints and client sync service for local-to-cloud synchronization

```mermaid
graph TB
subgraph "Backend"
FAV_API["FastAPI Favorites Router"]
SYNC_API["FastAPI Sync Router"]
DB_MODEL["SQLAlchemy Models"]
end
subgraph "Frontend"
DRIFT_DB["Drift Database Schema"]
SYNC_CLIENT["SyncService (periodic)"]
end
FAV_API --> DB_MODEL
SYNC_API --> DB_MODEL
SYNC_CLIENT --> SYNC_API
DRIFT_DB --> SYNC_CLIENT
```

**Diagram sources**
- [favorites.py:12-111](file://platform/server/routers/favorites.py#L12-L111)
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [database.dart:21-35](file://platform/shared/shared_db/lib/database.dart#L21-L35)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

**Section sources**
- [favorites.py:12-111](file://platform/server/routers/favorites.py#L12-L111)
- [sync.py:15-146](file://platform/server/routers/sync.py#L15-L146)
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [database.dart:21-35](file://platform/shared/shared_db/lib/database.dart#L21-L35)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

## Core Components
- Favorites API: CRUD endpoints for favorites with user scoping and filters
- Sync API: Pull/push endpoints for syncing multiple tables including favorites
- Server Data Model: SQLAlchemy Favorite model with metadata fields
- Client Data Model: Drift Favorites table mirroring server schema
- Sync Service: Periodic sync orchestration on the client side

Key responsibilities:
- Favorites API handles creation, listing with filters, and deletion
- Sync API coordinates incremental pull and push across tables
- Server and client models define consistent schemas for favorites
- Sync service provides a framework for scheduled synchronization

**Section sources**
- [favorites.py:15-91](file://platform/server/routers/favorites.py#L15-L91)
- [sync.py:18-47](file://platform/server/routers/sync.py#L18-L47)
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [database.dart:21-35](file://platform/shared/shared_db/lib/database.dart#L21-L35)
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

## Architecture Overview
The favorites system integrates with other learning features through shared sync mechanisms. Favorites can be linked to original media via cue identifiers and timestamps, enabling contextual playback and review.

```mermaid
sequenceDiagram
participant Client as "Flutter App"
participant SyncSvc as "SyncService"
participant SyncAPI as "/api/sync"
participant FavAPI as "/api/favorites"
participant DB as "Database"
Client->>FavAPI : POST create favorite
FavAPI->>DB : Insert Favorite
DB-->>FavAPI : Created Favorite
FavAPI-->>Client : FavoriteResponse
Client->>SyncSvc : startPeriodicSync(interval)
SyncSvc->>SyncAPI : GET /api/sync/pull?since=...
SyncAPI->>DB : Query favorites since timestamp
DB-->>SyncAPI : Favorites list
SyncAPI-->>SyncSvc : SyncPullResponse
Client->>SyncSvc : push changes
SyncSvc->>SyncAPI : POST /api/sync/push
SyncAPI->>DB : Upsert favorites + update SyncStatus
DB-->>SyncAPI : OK
SyncAPI-->>SyncSvc : {imported, status}
```

**Diagram sources**
- [favorites.py:59-91](file://platform/server/routers/favorites.py#L59-L91)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)
- [database.py:33-46](file://platform/server/database.py#L33-L46)

## Detailed Component Analysis

### Favorites API
The favorites API exposes endpoints for:
- Listing favorites with optional filters by type and CEFR level
- Creating a new favorite with deduplication based on cue_id
- Deleting a favorite by id scoped to the current user

Data model highlights:
- type: category of the saved item (e.g., word, collocation, phrase, sentence)
- text: the core content
- context: surrounding text or explanation
- cefr_level: proficiency level metadata
- media_time: timestamp within the source media
- cue_id: link to the original media cue

```mermaid
flowchart TD
Start(["Request"]) --> CheckAuth["Authenticate user"]
CheckAuth --> Route{"Endpoint?"}
Route --> |GET /list| ApplyFilters["Apply type/level filters"]
ApplyFilters --> Order["Order by created_at desc"]
Order --> ReturnList["Return list of favorites"]
Route --> |POST /create| DedupeCheck["Check duplicate by cue_id"]
DedupeCheck --> |Duplicate| Conflict["Return 409 Conflict"]
DedupeCheck --> |Unique| Create["Create Favorite record"]
Create --> ReturnCreated["Return FavoriteResponse"]
Route --> |DELETE /{id}| DeleteScoped["Delete by id and user_id"]
DeleteScoped --> NotFound{"Row affected?"}
NotFound --> |No| NotFoundErr["Return 404 Not Found"]
NotFound --> |Yes| NoContent["Return 204 No Content"]
```

**Diagram sources**
- [favorites.py:40-56](file://platform/server/routers/favorites.py#L40-L56)
- [favorites.py:59-91](file://platform/server/routers/favorites.py#L59-L91)
- [favorites.py:94-111](file://platform/server/routers/favorites.py#L94-L111)

**Section sources**
- [favorites.py:15-91](file://platform/server/routers/favorites.py#L15-L91)
- [favorites.py:94-111](file://platform/server/routers/favorites.py#L94-L111)

### Sync API
The sync API supports:
- Pulling changes since a given timestamp or server generation
- Pushing local changes to the server with upsert behavior
- Tracking sync status per user

Table mapping includes favorites alongside flashcards, reviews, collocations, typing results, and AB history.

```mermaid
sequenceDiagram
participant Client as "Flutter App"
participant SyncAPI as "SyncRouter"
participant DB as "Database"
Client->>SyncAPI : GET /api/sync/pull?since=...
SyncAPI->>DB : Read SyncStatus
SyncAPI->>DB : Query favorites where user_id=? and updated_at > since
DB-->>SyncAPI : Rows
SyncAPI-->>Client : SyncPullResponse(server_generation, favorites, ...)
Client->>SyncAPI : POST /api/sync/push {items}
loop For each item
SyncAPI->>DB : Select by id
alt Exists
SyncAPI->>DB : Update fields + set updated_at
else Not exists
SyncAPI->>DB : Insert new row
end
end
SyncAPI->>DB : Increment server_generation + update last_synced_at
SyncAPI-->>Client : {imported, status}
```

**Diagram sources**
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)

**Section sources**
- [sync.py:18-47](file://platform/server/routers/sync.py#L18-L47)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)

### Server Data Model: Favorite
The Favorite model stores:
- Primary key id
- user_id for multi-user isolation
- type for categorization
- text for content
- context for additional explanation
- cefr_level for proficiency tagging
- media_time for media position
- cue_id for linking to original media cues
- created_at and updated_at timestamps

Relationships:
- cue_id references a media cue; while not enforced as a foreign key here, it semantically links favorites to original media sources
- user_id scopes favorites per user

```mermaid
classDiagram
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
```

**Diagram sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)

**Section sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)

### Client Data Model: Favorites (Drift)
The Drift Favorites table mirrors the server schema:
- id, userId, type, contentText, context, cefrLevel, mediaTime, cueId
- createdAt, updatedAt

This ensures consistent serialization and deserialization during sync.

```mermaid
classDiagram
class Favorites {
+string id
+string userId
+string type
+string contentText
+string context
+string cefrLevel
+double mediaTime
+string cueId
+DateTime createdAt
+DateTime updatedAt
}
```

**Diagram sources**
- [database.dart:21-35](file://platform/shared/shared_db/lib/database.dart#L21-L35)

**Section sources**
- [database.dart:21-35](file://platform/shared/shared_db/lib/database.dart#L21-L35)

### Sync Service (Client)
The SyncService provides:
- Registration of tables to sync
- Periodic sync scheduling
- Logging and error handling scaffolding

It currently outlines the structure for orchestrating sync tasks but does not implement full push/pull logic in this snippet.

```mermaid
flowchart TD
Init["Initialize SyncService"] --> Register["Register tables"]
Register --> Schedule["startPeriodicSync(interval)"]
Schedule --> Loop["Timer.periodic -> sync()"]
Loop --> Iterate["Iterate registered tables"]
Iterate --> Log["Log progress/errors"]
Log --> Complete["Sync completed"]
```

**Diagram sources**
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

**Section sources**
- [sync_service.dart:4-43](file://platform/shared/shared_db/lib/sync_service.dart#L4-L43)

## Dependency Analysis
Favorites depend on:
- Authentication middleware for user scoping
- Database session management for async queries
- Sync infrastructure for cross-device consistency

```mermaid
graph LR
Auth["Auth Middleware"] --> FavAPI["Favorites Router"]
Session["AsyncSession"] --> FavAPI
Session --> SyncAPI["Sync Router"]
FavAPI --> DBModel["Favorite Model"]
SyncAPI --> DBModel
```

**Diagram sources**
- [favorites.py:9-10](file://platform/server/routers/favorites.py#L9-L10)
- [sync.py:9-13](file://platform/server/routers/sync.py#L9-L13)
- [database.py:33-46](file://platform/server/database.py#L33-L46)

**Section sources**
- [favorites.py:9-10](file://platform/server/routers/favorites.py#L9-L10)
- [sync.py:9-13](file://platform/server/routers/sync.py#L9-L13)
- [database.py:33-46](file://platform/server/database.py#L33-L46)

## Performance Considerations
- Indexing: Ensure indexes exist on frequently filtered columns like user_id and timestamps to optimize query performance for large collections
- Pagination: For very large lists, consider adding pagination to the list endpoint to reduce payload size
- Bulk operations: Use batch insert/update endpoints to minimize round trips during import/export
- Sync efficiency: Leverage incremental pulls using timestamps to avoid transferring unchanged records

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Duplicate favorites: When creating a favorite with an existing cue_id, the API returns a 409 Conflict. Resolve by updating the existing favorite or using a different cue identifier.
- Not found errors: Deleting a non-existent favorite returns 404. Verify the favorite id and user scope.
- Sync conflicts: During push, existing records are updated with incoming fields; ensure field-level conflict resolution aligns with business rules. If necessary, implement versioning or merge strategies.

Operational tips:
- Validate input types for media_time and cefr_level before sending requests
- Monitor SyncStatus updates to track server_generation and last_synced_at for diagnosing sync state

**Section sources**
- [favorites.py:65-76](file://platform/server/routers/favorites.py#L65-L76)
- [favorites.py:100-111](file://platform/server/routers/favorites.py#L100-L111)
- [sync.py:118-127](file://platform/server/routers/sync.py#L118-L127)
- [sync.py:130-146](file://platform/server/routers/sync.py#L130-L146)

## Conclusion
The favorites system provides a robust foundation for saving and organizing learning materials with rich metadata and clear relationships to original media sources. The API supports filtering and safe creation with deduplication, while the sync layer enables consistent state across devices. Extending the system with pagination, bulk operations, and advanced conflict resolution will further improve scalability and usability.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Categorization and Metadata Preservation
- Categories:
  - Words: short lexical items
  - Collocations: common word pairings
  - Phrases: meaningful multi-word expressions
  - Sentences: complete utterances
- Metadata:
  - context: explanatory notes or surrounding text
  - cefr_level: CEFR proficiency tag
  - media_time: timestamp within the source media
  - cue_id: reference to the original media cue

These fields are stored consistently in both server and client models to preserve context during sync.

**Section sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [database.dart:21-35](file://platform/shared/shared_db/lib/database.dart#L21-L35)

### Search and Filtering Capabilities
- Type filter: narrow results by category (word, collocation, phrase, sentence)
- Level filter: narrow results by CEFR proficiency level
- Ordering: default ordering by creation time descending

To extend search:
- Add text search on content fields
- Implement range filters for media_time
- Support tag-based filtering if tags are added to favorites

**Section sources**
- [favorites.py:40-56](file://platform/server/routers/favorites.py#L40-L56)

### Programmatic Management Examples
- Create a favorite:
  - Endpoint: POST /api/favorites
  - Payload includes type, text, context, cefr_level, media_time, cue_id
  - Response includes generated id and timestamps
- List favorites:
  - Endpoint: GET /api/favorites?type=...&level=...
  - Returns ordered list of favorites
- Delete a favorite:
  - Endpoint: DELETE /api/favorites/{favorite_id}
  - Returns 204 on success or 404 if not found

For bulk operations:
- Extend the API with a batch create endpoint that accepts a list of items
- Implement server-side validation and atomic transactions for consistency

Export/Import patterns:
- Export: serialize favorites to JSON including all metadata
- Import: parse JSON and use batch create or sync push to apply changes

**Section sources**
- [favorites.py:59-91](file://platform/server/routers/favorites.py#L59-L91)
- [favorites.py:40-56](file://platform/server/routers/favorites.py#L40-L56)
- [favorites.py:94-111](file://platform/server/routers/favorites.py#L94-L111)

### Data Migration Strategies
- Server migrations:
  - Use SQLAlchemy engine initialization to create tables
  - Introduce backward-compatible schema changes (nullable fields, defaults)
- Client migrations:
  - Drift schema versioning with MigrationStrategy
  - Add indexes and columns incrementally
  - Ensure client and server schemas remain aligned

Conflict resolution during sync:
- Prefer server-generated timestamps for authoritative updates
- On push, update only fields present in the payload
- Track server_generation to detect out-of-date clients and prompt re-sync

**Section sources**
- [database.py:169-176](file://platform/server/database.py#L169-L176)
- [database.dart:178-218](file://platform/shared/shared_db/lib/database.dart#L178-L218)
- [sync.py:130-146](file://platform/server/routers/sync.py#L130-L146)