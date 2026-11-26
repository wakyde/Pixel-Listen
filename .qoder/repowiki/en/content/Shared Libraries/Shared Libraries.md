# Shared Libraries

<cite>
**Referenced Files in This Document**   
- [auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [auth_provider.dart](file://platform/shared/shared_auth/lib/auth_provider.dart)
- [auth_interceptor.dart](file://platform/shared/shared_auth/lib/auth_interceptor.dart)
- [models.dart](file://platform/shared/shared_auth/lib/models.dart)
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [database_provider.dart](file://platform/shared/shared_db/lib/database_provider.dart)
- [connection_io.dart](file://platform/shared/shared_db/lib/connection_io.dart)
- [connection_web.dart](file://platform/shared/shared_db/lib/connection_web.dart)
- [connection_stub.dart](file://platform/shared/shared_db/lib/connection_stub.dart)
- [sync_service.dart](file://platform/shared/shared_db/lib/sync_service.dart)
- [responsive.dart](file://platform/shared/shared_ui/lib/responsive.dart)
- [theme.dart](file://platform/shared/shared_ui/lib/theme.dart)
- [plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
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
This document explains Pixel Listen’s shared library ecosystem, focusing on:
- Authentication service for user session management, token handling, and security interceptors
- Database layer built on Drift ORM with cross-platform SQLite support, connection management, and query optimization
- UI component library providing responsive layouts, theming system, and reusable design tokens
- Plugin interface definitions and integration guidelines used across the application
- Dependency injection patterns, service abstractions, and cross-cutting concerns such as logging and error handling

The goal is to help developers integrate shared libraries into plugins or the shell app with clear usage examples and best practices.

## Project Structure
Pixel Listen organizes shared capabilities under platform/shared and plugin implementations under platform/plugins. The key shared packages are:
- shared_auth: authentication service, providers, and HTTP interceptor
- shared_db: Drift database schema, platform-specific connections, provider, and sync service
- shared_ui: responsive layout helpers and theme tokens

```mermaid
graph TB
subgraph "Shared Libraries"
SA["shared_auth<br/>AuthService, Providers, Interceptor"]
SD["shared_db<br/>Drift Schema, Connections, Provider, Sync"]
SU["shared_ui<br/>Responsive Layouts, Theme Tokens"]
end
subgraph "Plugins"
EL["english_listening<br/>PlatformPlugin implementation"]
end
EL --> SA
EL --> SD
EL --> SU
```

**Diagram sources**
- [auth_service.dart:9-168](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L168)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)
- [plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)

**Section sources**
- [auth_service.dart:9-168](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L168)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)
- [plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)

## Core Components
- Authentication Service (shared_auth): Manages current user state, login/register/logout, JWT access/refresh tokens, and a Dio client with an auth interceptor.
- Database Layer (shared_db): Defines Drift tables, migration strategy, platform-specific connection setup, Riverpod provider, and a periodic sync service scaffold.
- UI Library (shared_ui): Provides responsive layout selection and consistent Material 3 theme tokens.
- Plugin Interface: A contract that plugins implement to register themselves with the shell and provide a page builder.

Usage highlights:
- Initialize AuthService before making API calls; use its dio instance for authenticated requests.
- Initialize AppDatabase once at app startup; access it via provider or helper functions.
- Use PlatformTheme and ResponsiveLayout for consistent UI across devices.
- Implement PlatformPlugin and register it in the shell registry.

**Section sources**
- [auth_service.dart:29-109](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L109)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)
- [PLUGIN_SPEC.md:166-197](file://PLUGIN_SPEC.md#L166-L197)

## Architecture Overview
The shared libraries form a layered architecture:
- Presentation layer uses shared_ui for responsive layouts and themes.
- Application logic depends on shared_auth for identity and network access.
- Data persistence relies on shared_db with Drift ORM and platform-specific storage backends.
- Plugins implement a common interface to extend the shell’s functionality.

```mermaid
graph TB
UI["UI Layer<br/>ResponsiveLayout, PlatformTheme"]
Auth["Auth Layer<br/>AuthService, AuthInterceptor"]
DB["Data Layer<br/>AppDatabase, Tables, Migrations"]
ConnIO["Connection IO<br/>NativeDatabase"]
ConnWeb["Connection Web<br/>WasmSqlite3 + IndexedDbFileSystem"]
Plugin["Plugin Contract<br/>PlatformPlugin"]
UI --> Auth
UI --> DB
Auth --> ConnWeb
Auth --> ConnIO
DB --> ConnIO
DB --> ConnWeb
Plugin --> UI
Plugin --> Auth
Plugin --> DB
```

**Diagram sources**
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)
- [auth_service.dart:29-109](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L109)
- [auth_interceptor.dart:4-40](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L4-L40)
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-11](file://platform/shared/shared_db/lib/connection_io.dart#L8-L11)
- [connection_web.dart:5-14](file://platform/shared/shared_db/lib/connection_web.dart#L5-L14)
- [plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)

## Detailed Component Analysis

### Authentication Service (shared_auth)
Responsibilities:
- Manage current user stream and login state
- Provide Dio client configured with base URL, timeouts, and headers
- Handle login, register, logout, and token refresh flows
- Persist tokens using SharedPreferences
- Attach AuthInterceptor to automatically retry failed requests after token refresh

Key behaviors:
- Initialization sets up Dio and optionally loads persisted tokens to restore session
- Password validation enforces minimum length and character requirements
- Token refresh attempts both during initialization and on 401 errors via interceptor

```mermaid
sequenceDiagram
participant App as "App Code"
participant AS as "AuthService"
participant Dio as "Dio Client"
participant AI as "AuthInterceptor"
participant SP as "SharedPreferences"
participant Server as "Backend API"
App->>AS : initialize(baseUrl, mockMode)
AS->>SP : read stored tokens
alt token exists
AS->>Server : GET /api/auth/me
Server-->>AS : User JSON
AS->>AS : set currentUser
else no token or error
AS->>AS : tryRefreshToken()
end
App->>AS : login(email, password)
AS->>Server : POST /api/auth/login
Server-->>AS : AuthTokens
AS->>SP : save tokens
AS->>Server : GET /api/auth/me
Server-->>AS : User JSON
AS->>AS : update currentUser stream
App->>Dio : request(...)
Dio->>AI : onError(401)
AI->>SP : read refresh_token
AI->>Server : POST /api/auth/refresh
Server-->>AI : new tokens
AI->>SP : save new tokens
AI->>Dio : retry original request
```

**Diagram sources**
- [auth_service.dart:29-109](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L109)
- [auth_service.dart:111-140](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L140)
- [auth_interceptor.dart:4-40](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L4-L40)
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)

Integration guidelines:
- Call AuthService.initialize early in app startup with your backend baseUrl
- Use AuthService.dio for all authenticated API calls
- Watch currentUserProvider or isLoggedInProvider for reactive UI updates
- For testing, enable mockMode to bypass network calls

Error handling:
- Invalid passwords throw argument errors during registration
- Network failures trigger automatic token refresh when possible
- If refresh fails, users are logged out and must re-authenticate

**Section sources**
- [auth_service.dart:29-109](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L109)
- [auth_service.dart:111-168](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L168)
- [auth_interceptor.dart:4-40](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L4-L40)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)

### Database Layer (shared_db)
Responsibilities:
- Define Drift tables for core entities (users, favorites, collocations, flashcards, history, media categories/records, etc.)
- Provide migration strategy with index creation and schema evolution
- Abstract platform-specific connection setup (native vs web)
- Expose AppDatabase via Riverpod provider and helper functions
- Offer a SyncService scaffold for periodic synchronization

Schema and migrations:
- Multiple tables define domain models with timestamps and optional fields
- MigrationStrategy adds indexes for performance and adds columns as needed
- Versioned schema ensures safe upgrades

```mermaid
classDiagram
class Users {
+id
+username
+email
+passwordHash
+createdAt
+updatedAt
}
class Favorites {
+id
+userId
+type
+contentText
+context
+cefrLevel
+mediaTime
+cueId
+createdAt
+updatedAt
}
class Collocations {
+id
+userId
+type
+collocationText
+meaning
+sourceCueId
+sourceText
+aiDetected
+createdAt
}
class Flashcards {
+id
+userId
+frontText
+frontHint
+backAnswer
+backMeaning
+backOriginal
+mediaFilePath
+mediaFileId
+mediaTime
+cueId
+sourceTitle
+tags
+reviewCount
+nextReviewAt
+easeFactor
+interval
+aiGenerated
+examples
+createdAt
+updatedAt
}
class FlashcardReviews {
+id
+flashcardId
+rating
+reviewedAt
}
class SyncStatus {
+userId
+lastSyncedAt
+serverGeneration
}
class ListeningHistory {
+id
+userId
+mediaPath
+mediaName
+subtitlePath
+subtitleContent
+progress
+duration
+episodeIndex
+episodeTitle
+lastPlayedAt
+createdAt
}
class AiCache {
+cacheKey
+taskType
+inputHash
+response
+createdAt
+expiresAt
}
class MediaCategories {
+id
+name
+iconName
+type
+platform
+sortOrder
+createdAt
}
class MediaRecords {
+id
+userId
+categoryId
+name
+path
+subtitlePath
+subtitleContent
+thumbnailUrl
+duration
+createdAt
+updatedAt
}
```

**Diagram sources**
- [database.dart:9-156](file://platform/shared/shared_db/lib/database.dart#L9-L156)

Connection management:
- Platform detection selects native or web implementation
- Native uses file-based SQLite via NativeDatabase
- Web uses WASM SQLite with IndexedDB filesystem

```mermaid
flowchart TD
Start(["Initialize AppDatabase"]) --> Detect["Detect platform"]
Detect --> |Native| IO["Open NativeDatabase<br/>ApplicationDocumentsDirectory"]
Detect --> |Web| Wasm["Load WasmSqlite3<br/>Register IndexedDbFileSystem"]
IO --> Open["Create QueryExecutor"]
Wasm --> Open
Open --> Ready(["AppDatabase ready"])
```

**Diagram sources**
- [connection_io.dart:8-11](file://platform/shared/shared_db/lib/connection_io.dart#L8-L11)
- [connection_web.dart:5-14](file://platform/shared/shared_db/lib/connection_web.dart#L5-L14)
- [connection_stub.dart:3-5](file://platform/shared/shared_db/lib/connection_stub.dart#L3-L5)

Query optimization:
- MigrationStrategy creates indexes on frequently queried columns (e.g., user_id, next_review_at)
- Composite indexes improve join-like queries between related tables

Usage guidelines:
- Initialize AppDatabase at app startup with appropriate mode (shared or isolated)
- Access via getAppDatabase() or Riverpod provider
- Use generated DAOs from Drift to perform CRUD operations
- Register tables with SyncService if you need periodic server sync

**Section sources**
- [database.dart:163-223](file://platform/shared/shared_db/lib/database.dart#L163-L223)
- [connection_io.dart:8-11](file://platform/shared/shared_db/lib/connection_io.dart#L8-L11)
- [connection_web.dart:5-14](file://platform/shared/shared_db/lib/connection_web.dart#L5-L14)
- [connection_stub.dart:3-5](file://platform/shared/shared_db/lib/connection_stub.dart#L3-L5)
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)

### UI Component Library (shared_ui)
Responsibilities:
- Provide responsive layout selection based on screen width
- Supply consistent color schemes, text styles, spacing, and Material 3 theme configuration

Key features:
- ResponsiveLayout chooses compact, medium, or expanded builders depending on constraints
- PlatformColors defines light/dark color schemes
- PlatformTextStyles and PlatformSpacing standardize typography and spacing
- PlatformTheme returns ThemeData instances for light and dark modes

Usage guidelines:
- Wrap screens with ResponsiveLayout to adapt to different device sizes
- Use PlatformTheme.light/dark in MaterialApp for consistent appearance
- Reference PlatformColors, PlatformTextStyles, and PlatformSpacing throughout widgets

**Section sources**
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)
- [theme.dart:81-115](file://platform/shared/shared_ui/lib/theme.dart#L81-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

### Plugin Interface and Integration
Responsibilities:
- Define a contract for plugins to expose metadata, routing, and page building
- Enable shell to discover and render plugin pages
- Support standalone execution for individual plugins

Contract highlights:
- id: unique snake_case identifier
- name: display name
- description: short description
- icon: Material icon
- routePath: navigation path
- pageBuilder: widget builder for main screen
- sortOrder: ordering weight

Example plugin:
- EnglishListeningPlugin implements PlatformPlugin and provides a page builder pointing to ImportScreen

Integration steps:
- Add plugin dependency in shell pubspec.yaml
- Register plugin instance in shell registry
- Ensure plugin initializes shared services appropriately (mock auth for standalone, real auth in shell)

**Section sources**
- [PLUGIN_SPEC.md:166-197](file://PLUGIN_SPEC.md#L166-L197)
- [PLUGIN_SPEC.md:211-240](file://PLUGIN_SPEC.md#L211-L240)
- [plugin.dart:5-25](file://platform/plugins/english_listening/lib/plugin.dart#L5-L25)

## Dependency Analysis
Shared libraries have clear boundaries and minimal coupling:
- Plugins depend on shared libraries but not on each other
- shared_auth depends on Dio and SharedPreferences
- shared_db abstracts platform differences through conditional imports
- shared_ui is independent and only depends on Flutter Material

```mermaid
graph LR
PluginA["Plugin A"] --> SA["shared_auth"]
PluginA --> SD["shared_db"]
PluginA --> SU["shared_ui"]
PluginB["Plugin B"] --> SA
PluginB --> SD
PluginB --> SU
SA --> Dio["Dio"]
SA --> SP["SharedPreferences"]
SD --> Drift["Drift ORM"]
SD --> Conn["Platform Connection"]
```

**Diagram sources**
- [auth_service.dart:1-8](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L8)
- [database.dart:1-7](file://platform/shared/shared_db/lib/database.dart#L1-L7)
- [responsive.dart:1-1](file://platform/shared/shared_ui/lib/responsive.dart#L1-L1)
- [theme.dart:1-1](file://platform/shared/shared_ui/lib/theme.dart#L1-L1)

**Section sources**
- [auth_service.dart:1-8](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L8)
- [database.dart:1-7](file://platform/shared/shared_db/lib/database.dart#L1-L7)
- [responsive.dart:1-1](file://platform/shared/shared_ui/lib/responsive.dart#L1-L1)
- [theme.dart:1-1](file://platform/shared/shared_ui/lib/theme.dart#L1-L1)

## Performance Considerations
- Authentication:
  - Reuse Dio instance to avoid overhead; configure connect/receive timeouts
  - Prefer token refresh only on 401 errors to minimize network calls
- Database:
  - Use provided indexes to optimize frequent queries by user_id and review scheduling
  - Batch writes where possible to reduce transaction overhead
  - Choose DatabaseMode.shared for data sharing across plugins; isolated for standalone apps
- UI:
  - Use ResponsiveLayout to avoid unnecessary rebuilds by selecting appropriate builders
  - Leverage PlatformTheme to ensure consistent rendering without custom styling costs

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Uninitialized database:
  - Symptom: StateError indicating AppDatabase not initialized
  - Resolution: Call AppDatabase.initialize() before accessing the database
- Unauthorized requests:
  - Symptom: 401 responses despite being logged in
  - Resolution: Ensure tokens are persisted and refreshed; verify baseUrl matches backend
- Mock mode confusion:
  - Symptom: No network calls in tests
  - Resolution: Set mockMode=true during initialization to bypass network and seed a demo user
- Theme inconsistencies:
  - Symptom: Colors or typography differ across screens
  - Resolution: Use PlatformTheme and PlatformTextStyles consistently

**Section sources**
- [database_provider.dart:5-26](file://platform/shared/shared_db/lib/database_provider.dart#L5-L26)
- [auth_interceptor.dart:4-40](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L4-L40)
- [auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)

## Conclusion
Pixel Listen’s shared libraries provide a cohesive foundation for authentication, data persistence, UI consistency, and extensible plugin architecture. By following the integration guidelines and leveraging the provided abstractions, developers can build robust, cross-platform features with predictable behavior and maintainable code.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Usage Examples and Integration Guidelines

- Authentication
  - Initialize AuthService with your backend baseUrl
  - Use AuthService.dio for authenticated requests
  - Watch currentUserProvider/isLoggedInProvider for reactive UI updates
  - Enable mockMode for local development/testing

- Database
  - Initialize AppDatabase at startup with appropriate mode
  - Access via getAppDatabase() or Riverpod provider
  - Use generated DAOs for CRUD operations
  - Register tables with SyncService for periodic sync

- UI
  - Wrap screens with ResponsiveLayout
  - Apply PlatformTheme.light/dark in MaterialApp
  - Use PlatformColors, PlatformTextStyles, PlatformSpacing for consistency

- Plugins
  - Implement PlatformPlugin with required fields
  - Register plugin in shell registry
  - Ensure proper initialization for standalone vs shell contexts

**Section sources**
- [auth_service.dart:29-109](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L109)
- [database.dart:220-223](file://platform/shared/shared_db/lib/database.dart#L220-L223)
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)
- [PLUGIN_SPEC.md:250-341](file://PLUGIN_SPEC.md#L250-L341)