# Favorites Management API

<cite>
**Referenced Files in This Document**
- [main.py](file://platform/server/main.py)
- [favorites.py](file://platform/server/routers/favorites.py)
- [database.py](file://platform/server/database.py)
- [auth.py](file://platform/server/middleware/auth.py)
- [sync.py](file://platform/server/routers/sync.py)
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
This document provides detailed API documentation for the Favorites management endpoints, including CRUD operations, categorization and tagging mechanisms, search and filtering options, relationship management with underlying media records or flashcards, bulk operations, import/export capabilities, data synchronization strategies, and performance considerations for large collections. It also includes examples of programmatic organization and automated categorization workflows.

The Favorites feature allows users to save text snippets with optional metadata such as CEFR level, media timestamp, context, and a cue identifier that can link favorites to specific cues in other features like flashcards or video content.

## Project Structure
The server is built with FastAPI and uses SQLAlchemy async models. The main application registers routers for various features, including favorites. The database layer defines the Favorite model and related entities. Authentication middleware secures endpoints using JWT tokens.

```mermaid
graph TB
App["FastAPI App<br/>platform/server/main.py"] --> FavRouter["Favorites Router<br/>platform/server/routers/favorites.py"]
App --> FlashcardsRouter["Flashcards Router<br/>platform/server/routers/flashcards.py"]
App --> SyncRouter["Sync Router<br/>platform/server/routers/sync.py"]
FavRouter --> DB["Database Models<br/>platform/server/database.py"]
FlashcardsRouter --> DB
SyncRouter --> DB
FavRouter --> Auth["Auth Middleware<br/>platform/server/middleware/auth.py"]
FlashcardsRouter --> Auth
SyncRouter --> Auth
```

**Diagram sources**
- [main.py:30-37](file://platform/server/main.py#L30-L37)
- [favorites.py:12-12](file://platform/server/routers/favorites.py#L12-L12)
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)

**Section sources**
- [main.py:1-42](file://platform/server/main.py#L1-L42)
- [favorites.py:1-111](file://platform/server/routers/favorites.py#L1-L111)
- [database.py:1-176](file://platform/server/database.py#L1-L176)
- [auth.py:1-69](file://platform/server/middleware/auth.py#L1-L69)

## Core Components
- Favorites Router: Provides endpoints to list, create, and delete favorites. Supports filtering by type and CEFR level, and returns results sorted by creation time descending.
- Database Models: Defines the Favorite entity with fields for user_id, type, text, context, cefr_level, media_time, cue_id, timestamps.
- Authentication Middleware: Secures endpoints via JWT bearer tokens; supports a mock token for development.
- Sync Router: Offers pull/push synchronization for favorites and other tables, enabling import/export and multi-device sync.

Key responsibilities:
- Favorites CRUD: Create, read (list), delete.
- Categorization: Via type and cefr_level fields.
- Tagging: Not directly implemented for favorites; tags are available on flashcards.
- Search: Basic filtering by type and level; no full-text search currently.
- Relationships: cue_id links favorites to cues in other features.
- Bulk operations: Batch create model exists but not exposed as an endpoint.
- Import/Export: Through sync endpoints.
- Sorting: By created_at descending.

**Section sources**
- [favorites.py:15-56](file://platform/server/routers/favorites.py#L15-L56)
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [sync.py:18-95](file://platform/server/routers/sync.py#L18-L95)

## Architecture Overview
The Favorites API follows a layered architecture:
- HTTP Layer: FastAPI routes define endpoints and request/response schemas.
- Service Layer: Business logic within route handlers (e.g., duplicate checks).
- Data Access Layer: SQLAlchemy queries against the database.
- Security Layer: JWT-based authentication ensures user isolation.

```mermaid
sequenceDiagram
participant Client as "Client"
participant Router as "Favorites Router"
participant Auth as "Auth Middleware"
participant DB as "Database"
Client->>Router : GET /api/favorites?type=&level=
Router->>Auth : get_current_user()
Auth-->>Router : user_id
Router->>DB : select(Favorite).where(user_id, filters)
DB-->>Router : rows
Router-->>Client : list[FavoriteResponse]
```

**Diagram sources**
- [favorites.py:40-56](file://platform/server/routers/favorites.py#L40-L56)
- [auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [database.py:33-46](file://platform/server/database.py#L33-L46)

## Detailed Component Analysis

### Favorites Endpoints

#### List Favorites
- Method: GET
- Path: /api/favorites
- Query Parameters:
  - type: Filter by favorite type
  - level: Filter by CEFR level
- Response: Array of FavoriteResponse objects
- Behavior:
  - Filters by user_id automatically via authentication
  - Applies optional filters for type and level
  - Orders by created_at descending

Example usage:
- GET /api/favorites?type=collocation&level=B2

**Section sources**
- [favorites.py:40-56](file://platform/server/routers/favorites.py#L40-L56)

#### Create Favorite
- Method: POST
- Path: /api/favorites
- Request Body: FavoriteCreate object
- Response: FavoriteResponse object
- Status Codes:
  - 201 Created: Success
  - 409 Conflict: Duplicate cue_id for same user
- Behavior:
  - Checks for existing favorite with same cue_id
  - Generates UUID for id
  - Sets user_id from authenticated user
  - Saves to database and returns created favorite

Request schema:
- type: string (required)
- text: string (required)
- context: string (optional)
- cefr_level: string (optional)
- media_time: number (optional)
- cue_id: string (optional)

**Section sources**
- [favorites.py:59-91](file://platform/server/routers/favorites.py#L59-L91)

#### Delete Favorite
- Method: DELETE
- Path: /api/favorites/{favorite_id}
- Response: 204 No Content on success
- Status Codes:
  - 204 No Content: Success
  - 404 Not Found: Favorite not found or not owned by user
- Behavior:
  - Deletes favorite by id and user_id
  - Returns error if no rows affected

**Section sources**
- [favorites.py:94-111](file://platform/server/routers/favorites.py#L94-L111)

### Data Models

#### Favorite Model
- Table: favorites
- Fields:
  - id: string (primary key, auto-generated UUID)
  - user_id: string (foreign key reference conceptually to users)
  - type: string (categorization)
  - text: text (content)
  - context: text (optional context)
  - cefr_level: string (CEFR proficiency level)
  - media_time: float (timestamp in media file)
  - cue_id: string (link to external cue)
  - created_at: datetime (auto-set)
  - updated_at: datetime (auto-updated)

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
```

**Diagram sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)

**Section sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)

### Relationship Management

#### Linking Favorites to Cues
- cue_id field allows linking favorites to cues in other features like flashcards or video subtitles.
- When creating a favorite, ensure cue_id matches an existing cue to maintain referential integrity at the application level.

#### Relationship with Flashcards
- Flashcards have their own cue_id field and tags, but favorites do not directly inherit these.
- Use cue_id to correlate favorites with flashcard cues programmatically.

**Section sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [database.py:62-84](file://platform/server/database.py#L62-L84)

### Categorization and Tagging

#### Categorization
- type field: Used to categorize favorites (e.g., collocation, phrase, word).
- cefr_level field: Indicates CEFR proficiency level (e.g., A1, B2, C1).

#### Tagging
- Favorites do not have a dedicated tags field.
- Tags are available on flashcards; consider using context or type fields for similar functionality in favorites.

**Section sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)
- [database.py:62-84](file://platform/server/database.py#L62-L84)

### Search and Filtering

#### Current Filtering Options
- type: Exact match filter
- level: Exact match filter on cefr_level

#### Sorting
- Default sorting by created_at descending

#### Future Enhancements
- Full-text search on text and context fields
- Additional filters for media_time ranges
- Support for tags if added to favorites

**Section sources**
- [favorites.py:40-56](file://platform/server/routers/favorites.py#L40-L56)

### Bulk Operations

#### Batch Create Model
- FavoriteBatchCreate model exists but is not exposed as an endpoint.
- Can be used internally or extended to add a bulk create endpoint.

**Section sources**
- [favorites.py:24-26](file://platform/server/routers/favorites.py#L24-L26)

### Import/Export and Synchronization

#### Sync Pull
- Endpoint: GET /api/sync/pull
- Purpose: Retrieve changes since last sync
- Response includes favorites, flashcards, reviews, etc.
- Uses SyncStatus table to track server generation and last synced time

#### Sync Push
- Endpoint: POST /api/sync/push
- Purpose: Push local changes to server
- Handles upserts for favorites and other tables
- Updates SyncStatus after successful push

```mermaid
flowchart TD
Start([Sync Process]) --> Pull["GET /api/sync/pull"]
Pull --> CheckSince{"Since timestamp?"}
CheckSince --> |Yes| FilterByTime["Filter by updated_at or created_at"]
CheckSince --> |No| GetAll["Get all records"]
FilterByTime --> ReturnPull["Return filtered data"]
GetAll --> ReturnPull
ReturnPull --> ClientUpdate["Client updates local data"]
ClientUpdate --> Push["POST /api/sync/push"]
Push --> Upsert["Upsert items to server"]
Upsert --> UpdateStatus["Update SyncStatus"]
UpdateStatus --> End([Sync Complete])
```

**Diagram sources**
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)

**Section sources**
- [sync.py:18-95](file://platform/server/routers/sync.py#L18-L95)
- [sync.py:98-146](file://platform/server/routers/sync.py#L98-L146)

### Programmatic Organization and Automated Categorization

#### Examples
- Automatically set cefr_level based on vocabulary difficulty
- Assign type based on content patterns (e.g., regex matching for collocations)
- Link favorites to cues when importing from external sources

**Section sources**
- [database.py:33-46](file://platform/server/database.py#L33-L46)

## Dependency Analysis

```mermaid
graph LR
FavoritesRouter["Favorites Router"] --> DatabaseModel["Favorite Model"]
FavoritesRouter --> AuthMiddleware["Auth Middleware"]
SyncRouter["Sync Router"] --> DatabaseModel
SyncRouter --> AuthMiddleware
DatabaseModel --> User["User Model"]
```

**Diagram sources**
- [favorites.py:9-10](file://platform/server/routers/favorites.py#L9-L10)
- [sync.py:9-13](file://platform/server/routers/sync.py#L9-L13)
- [database.py:22-46](file://platform/server/database.py#L22-L46)

**Section sources**
- [favorites.py:1-111](file://platform/server/routers/favorites.py#L1-L111)
- [sync.py:1-146](file://platform/server/routers/sync.py#L1-L146)
- [database.py:1-176](file://platform/server/database.py#L1-L176)

## Performance Considerations

### Current Optimizations
- Indexes: Consider adding indexes on user_id, type, cefr_level, and cue_id for faster queries.
- Pagination: Implement pagination for list endpoints to handle large collections.
- Query Optimization: Use selective column fetching if needed.

### Recommendations
- Add database indexes:
  - CREATE INDEX idx_favorites_user_id ON favorites(user_id);
  - CREATE INDEX idx_favorites_type ON favorites(type);
  - CREATE INDEX idx_favorites_cefr_level ON favorites(cefr_level);
  - CREATE INDEX idx_favorites_cue_id ON favorites(cue_id);
- Implement pagination:
  - Add limit and offset parameters to list endpoint
  - Return total count for client-side navigation
- Optimize sync:
  - Use incremental sync with timestamps
  - Batch operations for large datasets

**Section sources**
- [favorites.py:40-56](file://platform/server/routers/favorites.py#L40-L56)
- [sync.py:60-95](file://platform/server/routers/sync.py#L60-L95)

## Troubleshooting Guide

### Common Issues

#### Duplicate Cue Error
- Error: 409 Conflict when creating favorite with existing cue_id
- Solution: Check if favorite already exists for the cue before creating

#### Unauthorized Access
- Error: 401 Unauthorized for invalid or missing JWT token
- Solution: Ensure valid JWT token is included in Authorization header

#### Not Found Errors
- Error: 404 Not Found when deleting non-existent favorite
- Solution: Verify favorite_id exists and belongs to current user

#### Sync Issues
- Error: Sync conflicts due to concurrent modifications
- Solution: Implement conflict resolution strategies (last-write-wins, manual merge)

**Section sources**
- [favorites.py:65-76](file://platform/server/routers/favorites.py#L65-L76)
- [favorites.py:107-111](file://platform/server/routers/favorites.py#L107-L111)
- [auth.py:30-52](file://platform/server/middleware/auth.py#L30-L52)

## Conclusion
The Favorites Management API provides essential CRUD operations with basic filtering and categorization capabilities. While it lacks advanced features like full-text search and tagging, it offers a solid foundation that can be extended with additional endpoints and optimizations. The sync functionality enables robust data synchronization across devices, making it suitable for multi-platform applications.

Future enhancements should focus on:
- Adding comprehensive search and filtering capabilities
- Implementing pagination for better performance
- Expanding tagging and categorization features
- Adding more sophisticated conflict resolution for sync operations

## Appendices

### API Reference Summary

#### Favorites Endpoints
- GET /api/favorites: List favorites with optional filters
- POST /api/favorites: Create new favorite
- DELETE /api/favorites/{id}: Delete favorite

#### Sync Endpoints
- GET /api/sync/pull: Pull changes since last sync
- POST /api/sync/push: Push local changes to server

**Section sources**
- [favorites.py:40-111](file://platform/server/routers/favorites.py#L40-L111)
- [sync.py:60-146](file://platform/server/routers/sync.py#L60-L146)