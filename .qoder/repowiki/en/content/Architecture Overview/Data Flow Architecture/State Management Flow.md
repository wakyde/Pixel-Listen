# State Management Flow

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [platform/shared/shared_auth/lib/auth_provider.dart](file://platform/shared/shared_auth/lib/auth_provider.dart)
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
This document explains the reactive state management flow using Riverpod in Pixel Listen, focusing on provider hierarchy, dependency injection patterns, and state propagation across the plugin architecture. It covers how UI components subscribe to state changes, handle asynchronous operations, and maintain consistency across screens. It also documents the plugin registration system, inter-plugin communication via shared data, and global state coordination. Common patterns such as loading states, error handling, and real-time updates are addressed, along with performance considerations, memory management, and debugging techniques for complex state interactions.

Pixel Listen is a Flutter multi-plugin desktop/mobile client with a FastAPI backend. The client uses Riverpod for state management and Drift for local-first offline storage with optional sync.

**Section sources**
- [README.md:1-24](file://README.md#L1-L24)

## Project Structure
At a high level, the application shell hosts multiple plugins. Each plugin implements a common interface and exposes a page builder. The shell configures routing and injects providers (e.g., theme, router). Shared packages provide authentication, database, and UI primitives.

```mermaid
graph TB
subgraph "Shell"
ShellApp["ShellApp<br/>MaterialApp.router + GoRouter"]
RouterProvider["_routerProvider<br/>GoRouter instance"]
Registry["pluginRegistry<br/>List<PlatformPlugin>"]
end
subgraph "Plugins"
EL["EnglishListeningPlugin"]
FC["FlashcardsPlugin"]
ES["SongLearningPlugin"]
end
subgraph "Shared"
AuthProv["currentUserProvider / isLoggedInProvider"]
ThemeProv["themeModeProvider"]
end
ShellApp --> RouterProvider
RouterProvider --> Registry
Registry --> EL
Registry --> FC
Registry --> ES
ShellApp --> ThemeProv
EL --> AuthProv
FC --> AuthProv
ES --> AuthProv
```

**Diagram sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

**Section sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Core Components
- PlatformPlugin interface: Defines id, name, description, icon, routePath, pageBuilder, sortOrder. All plugins implement this contract.
- Plugin registry: A list of PlatformPlugin instances used by the shell to generate routes dynamically.
- Shell app and router: The shell creates a GoRouter with built-in routes and dynamic plugin routes.
- Shared auth providers: currentUserProvider and isLoggedInProvider expose current user state via Riverpod.

Key responsibilities:
- Plugins declare metadata and render their main screen through pageBuilder.
- Shell wires plugin routes into the global navigation.
- Shared providers offer cross-cutting state like authentication.

**Section sources**
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

## Architecture Overview
The reactive state management follows a layered approach:
- Providers layer: Riverpod providers encapsulate state and logic (auth, theme, plugin-specific state).
- Services layer: Business logic and I/O (network, DB) are isolated from UI.
- UI layer: Widgets consume providers via ref.watch/ref.read and reactively rebuild.

```mermaid
sequenceDiagram
participant Widget as "UI Widget"
participant Provider as "Riverpod Provider"
participant Service as "Service Layer"
participant DB as "Local DB / Sync"
participant API as "Backend API"
Widget->>Provider : ref.watch(stateProvider)
Provider->>Service : loadData()
Service->>DB : read/write
Service->>API : network request
API-->>Service : response
Service->>DB : persist result
Service-->>Provider : state update
Provider-->>Widget : notify rebuild
Widget->>Provider : trigger action (async)
```

[No diagram sources needed since this diagram shows conceptual workflow, not actual code structure]

## Detailed Component Analysis

### Provider Hierarchy and Dependency Injection
- Global providers:
  - _routerProvider: Creates and holds the GoRouter instance; consumed by ShellApp.
  - themeModeProvider: Provides current theme mode; consumed by ShellApp.
- Shared auth providers:
  - currentUserProvider: Exposes current user object or null.
  - isLoggedInProvider: Derived boolean based on currentUserProvider.

Dependency injection pattern:
- ShellApp consumes providers via ConsumerWidget and ref.watch.
- Plugins can depend on shared providers (e.g., auth) without tight coupling.

```mermaid
classDiagram
class ShellApp {
+build(context, ref)
}
class RouterProvider {
+_routerProvider : Provider~GoRouter~
}
class ThemeProvider {
+themeModeProvider : Provider~ThemeMode~
}
class AuthProviders {
+currentUserProvider : Provider~User?~
+isLoggedInProvider : Provider~bool~
}
ShellApp --> RouterProvider : "consumes"
ShellApp --> ThemeProvider : "consumes"
Plugins --> AuthProviders : "consumes"
```

**Diagram sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

**Section sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

### Plugin Registration System
- Registry: pluginRegistry lists all registered plugins.
- Shell routes: For each plugin, a GoRoute is created with path plugin.routePath and builder plugin.pageBuilder.
- Plugin implementations: EnglishListeningPlugin, FlashcardsPlugin, SongLearningPlugin implement PlatformPlugin and return their main screen via pageBuilder.

```mermaid
flowchart TD
Start(["App Launch"]) --> BuildRegistry["Build pluginRegistry"]
BuildRegistry --> CreateRoutes["Create GoRoutes for each plugin"]
CreateRoutes --> RenderHome["Render HomeScreen"]
RenderHome --> UserTap["User taps plugin card"]
UserTap --> Navigate["Navigate to plugin.routePath"]
Navigate --> BuildPage["Call plugin.pageBuilder(context)"]
BuildPage --> ShowPlugin["Show plugin screen"]
```

**Diagram sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

**Section sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

### Inter-Plugin Communication Patterns
- Data sharing: Plugins share data through tables defined in shared_db. Direct package dependencies between plugins are disallowed.
- Access control: Shared DAOs are accessible to all plugins; plugin-private DAOs remain encapsulated.
- Schema compatibility: Changes to shared_db schema follow backward-compatibility rules to avoid breaking existing plugins.

```mermaid
graph LR
PluginA["Plugin A"] --> SharedDB["shared_db Tables"]
PluginB["Plugin B"] --> SharedDB
SharedDB --> Backend["Optional Sync to Backend"]
```

**Diagram sources**
- [PLUGIN_SPEC.md:29-37](file://PLUGIN_SPEC.md#L29-L37)
- [PLUGIN_SPEC.md:291-310](file://PLUGIN_SPEC.md#L291-L310)

**Section sources**
- [PLUGIN_SPEC.md:29-37](file://PLUGIN_SPEC.md#L29-L37)
- [PLUGIN_SPEC.md:291-310](file://PLUGIN_SPEC.md#L291-L310)

### Global State Coordination and Authentication Flow
- currentUserProvider exposes the current user; isLoggedInProvider derives login status.
- UI components watch these providers to conditionally show content or redirect to login.

```mermaid
sequenceDiagram
participant Screen as "Plugin Screen"
participant AuthProv as "currentUserProvider"
participant AuthService as "AuthService"
Screen->>AuthProv : ref.watch(currentUserProvider)
AuthProv->>AuthService : read currentUser
AuthService-->>AuthProv : User?
AuthProv-->>Screen : notify rebuild if changed
```

**Diagram sources**
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

**Section sources**
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

### UI Subscription and Asynchronous Operations
- Subscriptions: Widgets use ref.watch to subscribe to provider state changes and rebuild when state updates.
- Async operations: Use async functions within services or providers; update provider state upon completion; handle errors explicitly.
- Real-time updates: Combine streams or periodic refreshers in providers to reflect live data.

Common patterns:
- Loading states: Wrap async calls with a loading flag in the provider; UI shows progress indicator while loading.
- Error handling: Catch exceptions and set an error state; UI displays retry actions or fallback views.
- Optimistic updates: Update local state immediately, then reconcile with server responses.

[No sources needed since this section provides general guidance]

### Example Workflows

#### Navigation to Plugin Page
```mermaid
sequenceDiagram
participant Home as "HomeScreen"
participant Router as "GoRouter"
participant Registry as "pluginRegistry"
participant Plugin as "plugin.pageBuilder"
Home->>Router : navigate(plugin.routePath)
Router->>Registry : iterate plugins
Router->>Plugin : call pageBuilder(context)
Plugin-->>Router : return Widget
Router-->>Home : display plugin screen
```

**Diagram sources**
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

**Section sources**
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

#### Data Sync Workflow
```mermaid
flowchart TD
Start(["Sync Trigger"]) --> Register["Register table with SyncService"]
Register --> Schedule["Schedule background sync"]
Schedule --> Fetch["Fetch remote data"]
Fetch --> Merge{"Merge strategy"}
Merge --> |Conflict| Resolve["Resolve conflicts"]
Merge --> |OK| Persist["Persist to local DB"]
Resolve --> Persist
Persist --> Notify["Notify providers"]
Notify --> End(["UI updates"])
```

**Diagram sources**
- [PLUGIN_SPEC.md:345-364](file://PLUGIN_SPEC.md#L345-L364)

**Section sources**
- [PLUGIN_SPEC.md:345-364](file://PLUGIN_SPEC.md#L345-L364)

## Dependency Analysis
- Shell depends on:
  - shared_ui for theme and responsive layout.
  - go_router for navigation.
  - plugin packages for routes and pages.
- Plugins depend on:
  - shared_auth for authentication state.
  - shared_db for local-first data and sync.
  - shared_ui for consistent UI.
- No direct dependencies between plugins; they communicate via shared_db tables.

```mermaid
graph TB
Shell["Shell App"] --> SharedUI["shared_ui"]
Shell --> GoRouter["go_router"]
Shell --> EL["english_listening"]
Shell --> FC["flashcards"]
Shell --> ES["english_songs"]
EL --> SharedAuth["shared_auth"]
EL --> SharedDB["shared_db"]
EL --> SharedUI
FC --> SharedAuth
FC --> SharedDB
FC --> SharedUI
ES --> SharedAuth
ES --> SharedDB
ES --> SharedUI
```

**Diagram sources**
- [platform/shell/lib/app.dart:1-18](file://platform/shell/lib/app.dart#L1-L18)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/plugins/english_listening/lib/plugin.dart:1-3](file://platform/plugins/english_listening/lib/plugin.dart#L1-L3)
- [platform/plugins/flashcards/lib/plugin.dart:1-6](file://platform/plugins/flashcards/lib/plugin.dart#L1-L6)
- [platform/plugins/english_songs/lib/plugin.dart:1-3](file://platform/plugins/english_songs/lib/plugin.dart#L1-L3)

**Section sources**
- [platform/shell/lib/app.dart:1-18](file://platform/shell/lib/app.dart#L1-L18)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/plugins/english_listening/lib/plugin.dart:1-3](file://platform/plugins/english_listening/lib/plugin.dart#L1-L3)
- [platform/plugins/flashcards/lib/plugin.dart:1-6](file://platform/plugins/flashcards/lib/plugin.dart#L1-L6)
- [platform/plugins/english_songs/lib/plugin.dart:1-3](file://platform/plugins/english_songs/lib/plugin.dart#L1-L3)

## Performance Considerations
- Provider scoping: Use ProviderScope at appropriate boundaries to limit rebuilds.
- Memoization: Prefer family/autoDispose providers where applicable to reduce memory footprint.
- Stream-based state: For real-time data, use streams to push updates efficiently.
- Debounce/throttle: Apply debouncing for frequent UI-triggered actions (e.g., search).
- Lazy loading: Load heavy data only when needed; cache results in providers.
- Avoid unnecessary rebuilds: Split providers into fine-grained units; use ref.select where possible.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Authentication issues:
  - Verify currentUserProvider returns expected values.
  - Ensure token interceptor is configured in shared_auth dio instance.
- Navigation problems:
  - Confirm plugin.routePath does not conflict with other routes.
  - Check pluginRegistry includes the new plugin.
- Data sync failures:
  - Validate SyncService.registerTable configuration.
  - Inspect backend endpoints and schema migrations.
- Memory leaks:
  - Use autoDispose for long-lived providers that should be released.
  - Avoid holding references to large objects in provider state.

**Section sources**
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [PLUGIN_SPEC.md:345-364](file://PLUGIN_SPEC.md#L345-L364)

## Conclusion
Pixel Listen’s state management leverages Riverpod to create a clear separation between state, services, and UI. The plugin architecture ensures modularity and reusability, while shared providers and shared_db enable consistent global state and inter-plugin communication. By following the documented patterns for loading states, error handling, and real-time updates, developers can build robust, performant features across screens and plugins. Proper provider scoping, memoization, and lifecycle management help maintain performance and memory efficiency in complex applications.