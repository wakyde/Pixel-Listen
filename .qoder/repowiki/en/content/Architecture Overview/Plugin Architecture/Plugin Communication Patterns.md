# Plugin Communication Patterns

<cite>
**Referenced Files in This Document**
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/shared/shared_ui/lib/plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [platform/shared/shared_auth/lib/auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [platform/shared/shared_db/lib/database_provider.dart](file://platform/shared/shared_db/lib/database_provider.dart)
- [platform/shared/shared_db/lib/database.dart](file://platform/shared/shared_db/lib/database.dart)
- [platform/plugins/flashcards/lib/standalone.dart](file://platform/plugins/flashcards/lib/standalone.dart)
- [platform/plugins/english_songs/lib/standalone.dart](file://platform/plugins/english_songs/lib/standalone.dart)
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
This document explains how plugins communicate with the shell application and other plugins in Pixel Listen. It focuses on:
- The plugin registry and discovery mechanism
- Dependency injection for shared services (authentication, database, UI)
- Event-driven communication patterns using streams
- Data sharing through a shared database schema
- Security considerations, API versioning, and backward compatibility
- Guidelines for designing clean interfaces and avoiding tight coupling

The goal is to help developers build plugins that are modular, secure, and maintainable while enabling efficient cross-plugin collaboration.

## Project Structure
Pixel Listen uses a layered architecture:
- Shell app: hosts plugins, provides routing, theme, and navigation
- Plugins: feature packages implementing a common interface
- Shared packages: reusable infrastructure (auth, database, UI)
- Backend server: REST APIs and persistence for sync

```mermaid
graph TB
subgraph "Shell"
ShellApp["Shell App<br/>Routing + Theme"]
Registry["Plugin Registry<br/>List of PlatformPlugin"]
end
subgraph "Plugins"
EL["English Listening Plugin"]
FC["Flashcards Plugin"]
ES["English Songs Plugin"]
end
subgraph "Shared Infrastructure"
Auth["AuthService<br/>Auth Stream + Dio"]
DB["AppDatabase<br/>Drift Schema"]
UI["PlatformTheme<br/>Responsive Layout"]
end
subgraph "Backend"
Server["FastAPI Server<br/>REST Endpoints"]
end
ShellApp --> Registry
Registry --> EL
Registry --> FC
Registry --> ES
EL --> Auth
FC --> Auth
ES --> Auth
EL --> DB
FC --> DB
ES --> DB
EL --> UI
FC --> UI
ES --> UI
Auth --> Server
DB --> Server
```

**Diagram sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)

**Section sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

## Core Components
- PlatformPlugin interface: defines plugin metadata and page builder contract
- Plugin registry: central list of all registered plugins
- AuthService: authentication state stream, token management, HTTP client
- AppDatabase: shared Drift database schema and initialization modes
- Shared UI: theme and responsive layout utilities

Key responsibilities:
- Shell app discovers plugins via the registry and registers routes dynamically
- Plugins implement PlatformPlugin and use shared services through dependency injection or static accessors
- Data sharing occurs via shared tables defined in the shared database package

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)

## Architecture Overview
The shell app bootstraps GoRouter and iterates over the plugin registry to register plugin routes. Each plugin exposes a pageBuilder that renders its main screen. Plugins consume shared services:
- Authentication via AuthService.streams and Dio instance
- Database via AppDatabase and DAOs
- UI via PlatformTheme and responsive helpers

```mermaid
sequenceDiagram
participant User as "User"
participant Shell as "Shell App"
participant Router as "GoRouter"
participant Reg as "Registry"
participant Plugin as "PlatformPlugin"
participant Service as "AuthService / AppDatabase"
User->>Shell : Open App
Shell->>Reg : Read pluginRegistry
Reg-->>Shell : List<PlatformPlugin>
Shell->>Router : Register routes for each plugin.routePath
User->>Router : Navigate to /plugin-route
Router->>Plugin : pageBuilder(context)
Plugin->>Service : Use auth/db/ui services
Service-->>Plugin : State/data responses
Plugin-->>User : Render UI
```

**Diagram sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)

## Detailed Component Analysis

### Plugin Interface and Registration
- All plugins must implement PlatformPlugin, providing id, name, description, icon, routePath, pageBuilder, and sortOrder.
- The shell’s registry holds instances of these plugins; the shell dynamically registers routes based on plugin.routePath.
- Example plugins: EnglishListeningPlugin, FlashcardsPlugin, SongLearningPlugin.

```mermaid
classDiagram
class PlatformPlugin {
+String id
+String name
+String description
+IconData icon
+String routePath
+WidgetBuilder pageBuilder
+int sortOrder
}
class EnglishListeningPlugin
class FlashcardsPlugin
class SongLearningPlugin
PlatformPlugin <|.. EnglishListeningPlugin
PlatformPlugin <|.. FlashcardsPlugin
PlatformPlugin <|.. SongLearningPlugin
```

**Diagram sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

### Shell Routing and Plugin Discovery
- The shell constructs GoRouter routes for each plugin by iterating over pluginRegistry.
- Navigation to plugin pages is handled uniformly via routePath.

```mermaid
flowchart TD
Start(["Shell Boot"]) --> LoadRegistry["Load pluginRegistry"]
LoadRegistry --> ForEachPlugin{"For each plugin"}
ForEachPlugin --> |Yes| RegisterRoute["Register GoRoute(plugin.routePath)"]
ForEachPlugin --> |No| BuildApp["Build MaterialApp.router"]
RegisterRoute --> ForEachPlugin
BuildApp --> Ready(["App Ready"])
```

**Diagram sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

**Section sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

### Authentication Service and Event-Driven State
- AuthService exposes a broadcast stream of current user state and a Dio client configured with an auth interceptor.
- Plugins can subscribe to userStream to react to login/logout events and obtain the current user or token.

```mermaid
sequenceDiagram
participant Plugin as "Plugin"
participant Auth as "AuthService"
participant Prefs as "SharedPreferences"
participant Server as "Backend"
Plugin->>Auth : initialize(mockMode : true/false)
Auth->>Prefs : read tokens
Auth->>Server : GET /api/auth/me
Server-->>Auth : User JSON
Auth-->>Plugin : userStream emits User
Plugin->>Auth : dio.get('/api/resource')
Auth->>Server : Request with Authorization header
Server-->>Auth : Response
Auth-->>Plugin : Data
```

**Diagram sources**
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)

**Section sources**
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)

### Database Access and Data Sharing
- AppDatabase defines shared tables (e.g., favorites, collocations, flashcards) and migration strategy.
- Plugins share data by reading/writing these tables via DAOs provided by shared_db.
- Two modes:
  - shared: single database file used by shell and all plugins
  - isolated: per-plugin database when running standalone

```mermaid
flowchart TD
Init(["Initialize AppDatabase"]) --> Mode{"DatabaseMode?"}
Mode --> |shared| SharedDB["Open shared.db"]
Mode --> |isolated| IsolatedDB["Open standalone_{id}.db"]
SharedDB --> DAOs["DAOs for shared tables"]
IsolatedDB --> DAOs
DAOs --> PluginRead["Plugin reads shared tables"]
DAOs --> PluginWrite["Plugin writes shared tables"]
```

**Diagram sources**
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)

**Section sources**
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)
- [platform/shared/shared_db/lib/database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)

### Standalone Plugin Initialization
- Standalone entry points initialize AuthService and AppDatabase in isolated mode, then run their own Flutter app.
- This allows plugins to be tested and run independently from the shell.

```mermaid
sequenceDiagram
participant Main as "Standalone main()"
participant Auth as "AuthService"
participant DB as "AppDatabase"
participant Flutter as "Flutter Engine"
Main->>Flutter : ensureInitialized()
Main->>Auth : initialize(baseUrl, mockMode : true)
Main->>DB : initialize(mode : isolated)
Main->>Flutter : runApp(MaterialApp(...))
```

**Diagram sources**
- [platform/plugins/flashcards/lib/standalone.dart:8-27](file://platform/plugins/flashcards/lib/standalone.dart#L8-L27)
- [platform/plugins/english_songs/lib/standalone.dart:13-65](file://platform/plugins/english_songs/lib/standalone.dart#L13-L65)

**Section sources**
- [platform/plugins/flashcards/lib/standalone.dart:8-27](file://platform/plugins/flashcards/lib/standalone.dart#L8-L27)
- [platform/plugins/english_songs/lib/standalone.dart:13-65](file://platform/plugins/english_songs/lib/standalone.dart#L13-L65)

### Plugin-to-Service Communication Examples
- Authentication:
  - Subscribe to AuthService.userStream to react to user changes
  - Use AuthService.dio for authenticated HTTP requests
- Database:
  - Read/write shared tables via DAOs exposed by shared_db
  - Use DatabaseMode.shared in shell context and DatabaseMode.isolated in standalone contexts
- UI:
  - Use PlatformTheme and responsive utilities from shared_ui for consistent styling

Guidelines:
- Avoid direct imports between plugins; use shared_db for data sharing
- Keep plugin logic decoupled from shell implementation details
- Prefer reactive patterns (streams) for event-driven updates

**Section sources**
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shared/shared_db/lib/database.dart:163-222](file://platform/shared/shared_db/lib/database.dart#L163-L222)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

## Dependency Analysis
- Shell depends on:
  - Plugin implementations (registered in registry.dart)
  - Shared UI for theming and responsive layout
- Plugins depend on:
  - shared_auth for authentication and HTTP client
  - shared_db for data models and DAOs
  - shared_ui for UI primitives
- No direct dependencies between plugins are allowed; data sharing is enforced via shared_db.

```mermaid
graph LR
Shell["Shell App"] --> EL["English Listening Plugin"]
Shell --> FC["Flashcards Plugin"]
Shell --> ES["English Songs Plugin"]
EL --> Auth["shared_auth"]
FC --> Auth
ES --> Auth
EL --> DB["shared_db"]
FC --> DB
ES --> DB
EL --> UI["shared_ui"]
FC --> UI
ES --> UI
```

**Diagram sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

## Performance Considerations
- Minimize network calls by leveraging AuthService.dio interceptors and caching strategies where appropriate.
- Use streams to avoid polling; react to user state changes efficiently.
- Batch database operations and leverage indexes defined in migrations for faster queries.
- Avoid heavy computations on the UI thread; offload work to background isolates or services.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Uninitialized database:
  - Ensure AppDatabase.initialize() is called before accessing DAOs.
  - In Riverpod contexts, verify provider setup and initialization order.
- Authentication errors:
  - Confirm baseUrl configuration and token persistence.
  - Check mockMode behavior during development.
- Route conflicts:
  - Ensure plugin.routePath values are unique across plugins.
- Cross-plugin coupling:
  - Do not import other plugins’ packages; use shared_db for data sharing.

**Section sources**
- [platform/shared/shared_db/lib/database_provider.dart:1-26](file://platform/shared/shared_db/lib/database_provider.dart#L1-L26)
- [platform/shared/shared_auth/lib/auth_service.dart:9-76](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L76)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)

## Conclusion
Pixel Listen’s plugin architecture emphasizes modularity, clear contracts, and safe data sharing:
- Plugins implement a well-defined interface and are discovered via a central registry
- Shared services provide authentication, database, and UI capabilities
- Event-driven patterns enable reactive updates without tight coupling
- Strict rules prevent direct plugin-to-plugin dependencies, ensuring maintainability and scalability

Adhering to these patterns will help you design clean interfaces, avoid coupling, and maintain efficient communication across the system.

[No sources needed since this section summarizes without analyzing specific files]