# Connection Management

<cite>
**Referenced Files in This Document**
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [connection_io.dart](file://platform/shared/shared_db/lib/connection_io.dart)
- [connection_web.dart](file://platform/shared/shared_db/lib/connection_web.dart)
- [connection_stub.dart](file://platform/shared/shared_db/lib/connection_stub.dart)
- [database_provider.dart](file://platform/shared/shared_db/lib/database_provider.dart)
- [sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
- [shared_db.dart](file://platform/shared/shared_db/lib/shared_db.dart)
- [main.dart](file://platform/shell/lib/main.dart)
- [standalone.dart (english_listening)](file://platform/plugins/english_listening/lib/standalone.dart)
- [standalone.dart (english_songs)](file://platform/plugins/english_songs/lib/standalone.dart)
- [standalone.dart (flashcards)](file://platform/plugins/flashcards/lib/standalone.dart)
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
This document explains the cross-platform database connection management system used by the shared database module. It focuses on how the abstraction layer selects platform-specific implementations for IO (desktop/mobile), Web, and Stub environments; how connections are created and managed; and how lifecycle and initialization patterns are applied across the application shell and plugins.

The system uses a conditional import strategy to resolve the correct connection implementation at compile time based on the target platform. A factory-like entry point opens a QueryExecutor that Drift uses to back an AppDatabase instance. The provider layer exposes a single global database instance for reuse across the app.

## Project Structure
The relevant code is organized under the shared database package and consumed by the shell and plugin applications:

```mermaid
graph TB
subgraph "Shared Database Package"
DB["database.dart<br/>Drift schema + AppDatabase"]
ConnIO["connection_io.dart<br/>NativeDatabase (IO)"]
ConnWeb["connection_web.dart<br/>WasmSqlite3 + IndexedDbFileSystem (Web)"]
ConnStub["connection_stub.dart<br/>Conditional re-export"]
Provider["database_provider.dart<br/>Global AppDatabase accessor"]
Sync["sync_service.dart<br/>Periodic sync scaffolding"]
Export["shared_db.dart<br/>Public exports"]
end
subgraph "Shell App"
ShellMain["shell/lib/main.dart<br/>Initialize AppDatabase"]
end
subgraph "Plugins"
ELStandalone["english_listening/lib/standalone.dart"]
ESStandalone["english_songs/lib/standalone.dart"]
FCStandalone["flashcards/lib/standalone.dart"]
end
DB --> ConnStub
ConnStub --> ConnIO
ConnStub --> ConnWeb
DB --> Provider
DB --> Sync
Export --> DB
Export --> Provider
Export --> Sync
ShellMain --> DB
ELStandalone --> DB
ESStandalone --> DB
FCStandalone --> DB
```

**Diagram sources**
- [database.dart:1-225](file://platform/shared/shared_db/lib/database.dart#L1-L225)
- [connection_io.dart:1-12](file://platform/shared/shared_db/lib/connection_io.dart#L1-L12)
- [connection_web.dart:1-15](file://platform/shared/shared_db/lib/connection_web.dart#L1-L15)
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [sync_service.dart:1-56](file://platform/shared/shared_db/lib/sync_service.dart#L1-L56)
- [shared_db.dart:1-3](file://platform/shared/shared_db/lib/shared_db.dart#L1-L3)
- [main.dart:1-25](file://platform/shell/lib/main.dart#L1-L25)
- [standalone.dart (english_listening):1-29](file://platform/plugins/english_listening/lib/standalone.dart#L1-L29)
- [standalone.dart (english_songs):1-65](file://platform/plugins/english_songs/lib/standalone.dart#L1-L65)
- [standalone.dart (flashcards):1-27](file://platform/plugins/flashcards/lib/standalone.dart#L1-L27)

**Section sources**
- [database.dart:1-225](file://platform/shared/shared_db/lib/database.dart#L1-L225)
- [connection_io.dart:1-12](file://platform/shared/shared_db/lib/connection_io.dart#L1-L12)
- [connection_web.dart:1-15](file://platform/shared/shared_db/lib/connection_web.dart#L1-L15)
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [sync_service.dart:1-56](file://platform/shared/shared_db/lib/sync_service.dart#L1-L56)
- [shared_db.dart:1-3](file://platform/shared/shared_db/lib/shared_db.dart#L1-L3)
- [main.dart:1-25](file://platform/shell/lib/main.dart#L1-L25)
- [standalone.dart (english_listening):1-29](file://platform/plugins/english_listening/lib/standalone.dart#L1-L29)
- [standalone.dart (english_songs):1-65](file://platform/plugins/english_songs/lib/standalone.dart#L1-L65)
- [standalone.dart (flashcards):1-27](file://platform/plugins/flashcards/lib/standalone.dart#L1-L27)

## Core Components
- AppDatabase and tables: Declares the Drift schema and migration strategy. Provides a static initializer that opens a connection via a platform-aware factory function.
- Conditional connection factory: Uses Dart’s conditional imports to select the correct openConnection implementation for IO or Web. A stub file delegates to the selected implementation.
- Global provider: Exposes a singleton AppDatabase instance through a provider and helper functions for safe access.
- Sync service: Scaffolding for periodic synchronization with a server, including registration of tables and timer control.

Key responsibilities:
- Platform detection and selection: Handled via conditional imports and library checks.
- Connection creation: Encapsulated in openConnection, returning a QueryExecutor.
- Lifecycle management: Initialization occurs before running the app; consumers retrieve the shared instance.

**Section sources**
- [database.dart:163-225](file://platform/shared/shared_db/lib/database.dart#L163-L225)
- [connection_stub.dart:1-7](file://platform/shared/shared_db/lib/connection_stub.dart#L1-L7)
- [database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [sync_service.dart:1-56](file://platform/shared/shared_db/lib/sync_service.dart#L1-L56)

## Architecture Overview
The architecture separates concerns into three layers:
- Abstraction layer: AppDatabase and table definitions.
- Platform adapters: connection_io.dart and connection_web.dart implement openConnection for their respective platforms.
- Consumer layer: Shell and plugins initialize AppDatabase once and then use getAppDatabase() to access it.

```mermaid
sequenceDiagram
participant Main as "App main()"
participant DB as "AppDatabase.initialize()"
participant Factory as "openConnection()"
participant ImplIO as "connection_io.dart"
participant ImplWeb as "connection_web.dart"
participant Provider as "setAppDatabase()"
participant Consumers as "Providers / Services"
Main->>DB : initialize()
DB->>Factory : openConnection()
alt IO/Desktop/Mobile
Factory->>ImplIO : create NativeDatabase
ImplIO-->>Factory : QueryExecutor
else Web
Factory->>ImplWeb : load WasmSqlite3 + IndexedDbFileSystem
ImplWeb-->>Factory : QueryExecutor
end
Factory-->>DB : QueryExecutor
DB-->>Main : AppDatabase instance
Main->>Provider : setAppDatabase(db)
Consumers->>Provider : getAppDatabase()
Provider-->>Consumers : AppDatabase instance
```

**Diagram sources**
- [database.dart:220-222](file://platform/shared/shared_db/lib/database.dart#L220-L222)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)
- [database_provider.dart:14-26](file://platform/shared/shared_db/lib/database_provider.dart#L14-L26)
- [main.dart:17-18](file://platform/shell/lib/main.dart#L17-L18)

## Detailed Component Analysis

### Platform Detection and Conditional Compilation
The system uses Dart’s conditional imports to select the appropriate implementation at compile time:
- In the database module, a conditional import chooses between connection_io.dart and connection_web.dart based on dart.library.io and dart.library.js.
- The stub file re-exports the selected implementation’s openConnection function.

```mermaid
flowchart TD
Start(["Compile Target"]) --> CheckIO{"dart.library.io?"}
CheckIO --> |Yes| UseIO["Use connection_io.dart"]
CheckIO --> |No| CheckJS{"dart.library.js?"}
CheckJS --> |Yes| UseWeb["Use connection_web.dart"]
CheckJS --> |No| Fallback["Use connection_stub.dart fallback"]
UseIO --> End(["openConnection() resolved"])
UseWeb --> End
Fallback --> End
```

**Diagram sources**
- [database.dart:3-5](file://platform/shared/shared_db/lib/database.dart#L3-L5)
- [connection_stub.dart:3-5](file://platform/shared/shared_db/lib/connection_stub.dart#L3-L5)

**Section sources**
- [database.dart:3-5](file://platform/shared/shared_db/lib/database.dart#L3-L5)
- [connection_stub.dart:3-5](file://platform/shared/shared_db/lib/connection_stub.dart#L3-L5)

### Connection Factory Pattern
The openConnection function is the central factory for creating a QueryExecutor:
- IO path: Creates a NativeDatabase backed by a file in the application documents directory.
- Web path: Loads sqlite3.wasm and registers an IndexedDbFileSystem virtual file system, then returns a WasmDatabase.

```mermaid
classDiagram
class AppDatabase {
+initialize(mode) Future<AppDatabase>
+schemaVersion int
+migration MigrationStrategy
}
class QueryExecutor
class NativeDatabase {
+createInBackground(file) QueryExecutor
}
class WasmSqlite3 {
+loadFromUrl(uri) WasmSqlite3
+registerVirtualFileSystem(fs, makeDefault) void
}
class WasmDatabase {
+constructor(sqlite3, path)
}
AppDatabase --> QueryExecutor : "uses"
QueryExecutor <|-- NativeDatabase
QueryExecutor <|-- WasmDatabase
```

**Diagram sources**
- [database.dart:220-222](file://platform/shared/shared_db/lib/database.dart#L220-L222)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)

**Section sources**
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)
- [database.dart:220-222](file://platform/shared/shared_db/lib/database.dart#L220-L222)

### Lifecycle Management and Initialization
Initialization flow:
- Shell app initializes services and calls AppDatabase.initialize(), then sets the global instance via setAppDatabase.
- Plugin apps also call AppDatabase.initialize() with isolated mode when needed.

```mermaid
sequenceDiagram
participant ShellMain as "shell/main.dart"
participant Plugins as "plugin standalone.dart"
participant DB as "AppDatabase"
participant Provider as "database_provider.dart"
ShellMain->>DB : initialize()
DB-->>ShellMain : AppDatabase
ShellMain->>Provider : setAppDatabase(AppDatabase)
Plugins->>DB : initialize(mode : isolated)
DB-->>Plugins : AppDatabase
```

**Diagram sources**
- [main.dart:17-18](file://platform/shell/lib/main.dart#L17-L18)
- [standalone.dart (english_listening):17-17](file://platform/plugins/english_listening/lib/standalone.dart#L17-L17)
- [standalone.dart (english_songs):20-20](file://platform/plugins/english_songs/lib/standalone.dart#L20-L20)
- [standalone.dart (flashcards):15-15](file://platform/plugins/flashcards/lib/standalone.dart#L15-L15)

**Section sources**
- [main.dart:17-18](file://platform/shell/lib/main.dart#L17-L18)
- [standalone.dart (english_listening):17-17](file://platform/plugins/english_listening/lib/standalone.dart#L17-L17)
- [standalone.dart (english_songs):20-20](file://platform/plugins/english_songs/lib/standalone.dart#L20-L20)
- [standalone.dart (flashcards):15-15](file://platform/plugins/flashcards/lib/standalone.dart#L15-L15)

### Connection Pooling Strategies
- No explicit connection pool is implemented in the shared database module.
- Each AppDatabase instance wraps a single QueryExecutor.
- For concurrent access, consider using Drift’s built-in concurrency features or wrapping operations with appropriate isolation if needed.

[No sources needed since this section provides general guidance]

### Data Model and Schema
The AppDatabase defines multiple tables for users, favorites, collocations, flashcards, reviews, sync status, listening history, AI cache, media categories, and media records. Migrations add indexes and columns across versions.

```mermaid
erDiagram
USERS {
text id PK
text username UK
text email UK
text password_hash
datetime created_at
datetime updated_at
}
FAVORITES {
text id PK
text user_id
text type
text content_text
text context
text cefr_level
real media_time
text cue_id
datetime created_at
datetime updated_at
}
COLLOCATIONS {
text id PK
text user_id
text type
text collocation_text
text meaning
text source_cue_id
text source_text
boolean ai_detected
datetime created_at
}
FLASHCARDS {
text id PK
text user_id
text front_text
text front_hint
text back_answer
text back_meaning
text back_original
text media_file_path
text media_file_id
real media_time
text cue_id
text source_title
text tags
integer review_count
datetime next_review_at
real ease_factor
real interval
boolean ai_generated
text examples
datetime created_at
datetime updated_at
}
FLASHCARD_REVIEWS {
text id PK
text flashcard_id
integer rating
datetime reviewed_at
}
SYNC_STATUS {
text user_id PK
datetime last_synced_at
integer server_generation
}
LISTENING_HISTORY {
text id PK
text user_id
text media_path
text media_name
text subtitle_path
text subtitle_content
real progress
real duration
text episode_index
text episode_title
datetime last_played_at
datetime created_at
}
AI_CACHE {
text cache_key PK
text task_type
text input_hash
text response
datetime created_at
datetime expires_at
}
MEDIA_CATEGORIES {
text id PK
text name
text icon_name
text type
text platform
integer sort_order
datetime created_at
}
MEDIA_RECORDS {
text id PK
text user_id
text category_id
text name
text path
text subtitle_path
text subtitle_content
text thumbnail_url
real duration
datetime created_at
datetime updated_at
}
USERS ||--o{ FAVORITES : "has many"
USERS ||--o{ COLLOCATIONS : "has many"
USERS ||--o{ FLASHCARDS : "has many"
FLASHCARDS ||--o{ FLASHCARD_REVIEWS : "has many"
USERS ||--o{ LISTENING_HISTORY : "has many"
USERS ||--o{ MEDIA_RECORDS : "has many"
```

**Diagram sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)

**Section sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)

### Error Handling and State Management
- Provider guard: getAppDatabase throws a descriptive error if the database has not been initialized.
- Initialization errors: AppDatabase.initialize propagates underlying connection errors from openConnection.
- Sync service: Includes basic logging around sync attempts and iteration over registered tables.

```mermaid
flowchart TD
Start(["Access DB"]) --> CheckInit{"Initialized?"}
CheckInit --> |No| ThrowError["Throw StateError"]
CheckInit --> |Yes| ReturnDB["Return AppDatabase"]
```

**Diagram sources**
- [database_provider.dart:18-25](file://platform/shared/shared_db/lib/database_provider.dart#L18-L25)

**Section sources**
- [database_provider.dart:18-25](file://platform/shared/shared_db/lib/database_provider.dart#L18-L25)
- [sync_service.dart:33-43](file://platform/shared/shared_db/lib/sync_service.dart#L33-L43)

## Dependency Analysis
The shared database module depends on Drift and platform-specific packages:
- IO: drift/native, path_provider, path.
- Web: drift/wasm, sqlite3/wasm.

```mermaid
graph LR
DBMod["database.dart"] --> Cond["conditional imports"]
Cond --> IO["connection_io.dart"]
Cond --> WEB["connection_web.dart"]
IO --> DriftNative["drift/native"]
IO --> PathProv["path_provider"]
IO --> PathPkg["path"]
WEB --> DriftWasm["drift/wasm"]
WEB --> SqliteWasm["sqlite3/wasm"]
```

**Diagram sources**
- [database.dart:3-5](file://platform/shared/shared_db/lib/database.dart#L3-L5)
- [connection_io.dart:1-6](file://platform/shared/shared_db/lib/connection_io.dart#L1-L6)
- [connection_web.dart:1-3](file://platform/shared/shared_db/lib/connection_web.dart#L1-L3)

**Section sources**
- [database.dart:3-5](file://platform/shared/shared_db/lib/database.dart#L3-L5)
- [connection_io.dart:1-6](file://platform/shared/shared_db/lib/connection_io.dart#L1-L6)
- [connection_web.dart:1-3](file://platform/shared/shared_db/lib/connection_web.dart#L1-L3)

## Performance Considerations
- IO path uses NativeDatabase.createInBackground to avoid blocking the UI thread during database operations.
- Web path loads sqlite3.wasm and uses IndexedDbFileSystem for persistence; ensure the wasm asset is correctly served and cached.
- Avoid creating multiple AppDatabase instances unless isolation is required; prefer the global instance for reuse.
- Use migrations judiciously; pre-create indexes where necessary to optimize query performance.
- For high-concurrency scenarios, consider batching writes and leveraging Drift’s transaction APIs.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Uninitialized database: Ensure AppDatabase.initialize is called before runApp and setAppDatabase is invoked.
- Web build failures: Verify sqlite3.wasm is available at the expected URL and IndexedDbFileSystem can be opened.
- File permissions on desktop/mobile: Confirm the application documents directory is writable and the database file path is valid.
- Sync service not executing: Verify startPeriodicSync is called with a reasonable interval and stopPeriodicSync is not canceling prematurely.

Operational references:
- Initialization in shell: [main.dart:17-18](file://platform/shell/lib/main.dart#L17-L18)
- Initialization in plugins: [standalone.dart (english_listening):17-17](file://platform/plugins/english_listening/lib/standalone.dart#L17-L17), [standalone.dart (english_songs):20-20](file://platform/plugins/english_songs/lib/standalone.dart#L20-L20), [standalone.dart (flashcards):15-15](file://platform/plugins/flashcards/lib/standalone.dart#L15-L15)
- Provider guard: [database_provider.dart:18-25](file://platform/shared/shared_db/lib/database_provider.dart#L18-L25)
- IO connection setup: [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- Web connection setup: [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)

**Section sources**
- [main.dart:17-18](file://platform/shell/lib/main.dart#L17-L18)
- [standalone.dart (english_listening):17-17](file://platform/plugins/english_listening/lib/standalone.dart#L17-L17)
- [standalone.dart (english_songs):20-20](file://platform/plugins/english_songs/lib/standalone.dart#L20-L20)
- [standalone.dart (flashcards):15-15](file://platform/plugins/flashcards/lib/standalone.dart#L15-L15)
- [database_provider.dart:18-25](file://platform/shared/shared_db/lib/database_provider.dart#L18-L25)
- [connection_io.dart:8-12](file://platform/shared/shared_db/lib/connection_io.dart#L8-L12)
- [connection_web.dart:5-15](file://platform/shared/shared_db/lib/connection_web.dart#L5-L15)

## Conclusion
The shared database module provides a clean, cross-platform abstraction for database connectivity. By leveraging conditional imports, it seamlessly switches between native and Web implementations without changing consumer code. The global provider pattern ensures efficient reuse of the database instance, while clear initialization and error-handling practices help maintain robustness across platforms. For production systems, consider adding explicit connection pooling, comprehensive error propagation, and structured logging to further enhance reliability and observability.