# Plugin Lifecycle Management

<cite>
**Referenced Files in This Document**
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [platform/shared/shared_ui/lib/plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/shell/lib/screens/home_screen.dart](file://platform/shell/lib/screens/home_screen.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_listening/lib/standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/plugins/flashcards/lib/standalone.dart](file://platform/plugins/flashcards/lib/standalone.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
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
This document explains the plugin lifecycle management system in Pixel Listen. It covers how plugins are defined, registered with the shell application, and rendered at runtime. It also documents initialization patterns for standalone execution, resource setup, and state handling during the app lifecycle. The current implementation uses a declarative plugin contract rather than explicit lifecycle hooks like initialize(), start(), stop(), or dispose(). Plugins register metadata and a page builder; the shell resolves routes and renders plugin pages on demand.

## Project Structure
The plugin system is composed of:
- A shared plugin interface that all plugins implement
- A shell registry that lists available plugins
- Shell routing that dynamically mounts plugin routes
- Home screen that displays and navigates to plugin pages
- Plugin implementations that provide metadata and UI
- Standalone entry points for running plugins independently

```mermaid
graph TB
subgraph "Shell"
Main["main.dart<br/>App bootstrap"]
App["app.dart<br/>GoRouter + ShellApp"]
Registry["registry.dart<br/>pluginRegistry"]
Home["screens/home_screen.dart<br/>Plugin cards"]
end
subgraph "Shared"
Interface["shared_ui/plugin.dart<br/>PlatformPlugin"]
end
subgraph "Plugins"
EL["english_listening/plugin.dart"]
ES["english_songs/plugin.dart"]
FC["flashcards/plugin.dart"]
end
Main --> App
App --> Registry
App --> Home
Home --> Registry
Registry --> EL
Registry --> ES
Registry --> FC
EL --> Interface
ES --> Interface
FC --> Interface
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/screens/home_screen.dart:49-69](file://platform/shell/lib/screens/home_screen.dart#L49-L69)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/screens/home_screen.dart:49-69](file://platform/shell/lib/screens/home_screen.dart#L49-L69)

## Core Components
- PlatformPlugin interface: Defines plugin identity, display metadata, route path, page builder, and sort order.
- Plugin registry: Central list of plugin instances consumed by the shell.
- Shell routing: Dynamically registers GoRoute entries for each plugin’s routePath and delegates rendering to plugin.pageBuilder.
- Home screen: Sorts plugins by sortOrder and navigates to plugin.routePath when a card is tapped.
- Standalone entry points: Initialize shared services (auth, database) and run the plugin as an independent Flutter app.

Key responsibilities:
- Initialization: Handled by shell main() and plugin standalone() to set up shared services and providers.
- Registration: Done by adding plugin instances to pluginRegistry.
- Routing: Shell builds routes from pluginRegistry at startup.
- Rendering: Home screen shows plugin cards; navigation triggers plugin.pageBuilder(context).

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/screens/home_screen.dart:49-69](file://platform/shell/lib/screens/home_screen.dart#L49-L69)

## Architecture Overview
The plugin lifecycle in this codebase is declarative and event-driven by navigation:
- Startup: Shell initializes shared services and runs ShellApp.
- Registration: pluginRegistry contains plugin instances.
- Route resolution: GoRouter includes dynamic routes for each plugin.
- Navigation: User taps a plugin card; shell navigates to plugin.routePath and invokes plugin.pageBuilder(context).
- Teardown: No explicit lifecycle hooks exist; resources are managed within plugin screens/providers/services.

```mermaid
sequenceDiagram
participant Boot as "Shell main()"
participant Router as "Shell app.dart"
participant Home as "HomeScreen"
participant Reg as "pluginRegistry"
participant Plugin as "PlatformPlugin"
Boot->>Boot : Initialize AuthService, AppDatabase
Boot->>Router : runApp(ShellApp)
Router->>Router : Build GoRouter with dynamic plugin routes
Home->>Reg : Read pluginRegistry
Home->>Home : Sort by sortOrder
Home->>Plugin : Navigate to plugin.routePath
Router->>Plugin : Invoke plugin.pageBuilder(context)
Plugin-->>Router : Return Widget tree
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/screens/home_screen.dart:49-69](file://platform/shell/lib/screens/home_screen.dart#L49-L69)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Detailed Component Analysis

### PlatformPlugin Interface
- Purpose: Contract for all plugins to expose identity, metadata, route, and page builder.
- Fields: id, name, description, icon, routePath, pageBuilder, sortOrder.
- Notes: No lifecycle methods (initialize/start/stop/dispose) are defined here.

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
```

**Diagram sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

### Shell Bootstrap and Routing
- main(): Initializes Flutter bindings, media engine, auth service, and database, then runs ShellApp.
- app.dart: Builds GoRouter with static routes and dynamic plugin routes from pluginRegistry. Each plugin gets a route using its routePath and pageBuilder.
- home_screen.dart: Reads pluginRegistry, sorts by sortOrder, and navigates to plugin.routePath on tap.

```mermaid
flowchart TD
Start(["App Start"]) --> Init["Initialize Services"]
Init --> RunApp["Run ShellApp"]
RunApp --> BuildRouter["Build GoRouter"]
BuildRouter --> AddRoutes["Add Static Routes"]
AddRoutes --> AddPluginRoutes["For each plugin in pluginRegistry:<br/>Add route(plugin.routePath, plugin.pageBuilder)"]
AddPluginRoutes --> RenderHome["Render HomeScreen"]
RenderHome --> TapCard["User taps plugin card"]
TapCard --> Navigate["Navigate to plugin.routePath"]
Navigate --> BuildPage["Invoke plugin.pageBuilder(context)"]
BuildPage --> End(["Plugin UI Shown"])
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/screens/home_screen.dart:49-69](file://platform/shell/lib/screens/home_screen.dart#L49-L69)

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/screens/home_screen.dart:49-69](file://platform/shell/lib/screens/home_screen.dart#L49-L69)

### Plugin Implementations
- EnglishListeningPlugin: Implements PlatformPlugin with id, name, description, icon, routePath, pageBuilder returning ImportScreen, and sortOrder.
- FlashcardsPlugin: Implements PlatformPlugin and provides a home StatefulWidget that initializes notification services in initState.
- SongLearningPlugin: Implements PlatformPlugin with id, name, description, icon, routePath, pageBuilder returning SongListScreen, and sortOrder.

```mermaid
classDiagram
class EnglishListeningPlugin {
+String id
+String name
+String description
+IconData icon
+String routePath
+WidgetBuilder pageBuilder
+int sortOrder
}
class FlashcardsPlugin {
+String id
+String name
+String description
+IconData icon
+String routePath
+WidgetBuilder pageBuilder
+int sortOrder
}
class SongLearningPlugin {
+String id
+String name
+String description
+IconData icon
+String routePath
+WidgetBuilder pageBuilder
+int sortOrder
}
PlatformPlugin <|-- EnglishListeningPlugin
PlatformPlugin <|-- FlashcardsPlugin
PlatformPlugin <|-- SongLearningPlugin
```

**Diagram sources**
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

**Section sources**
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

### Standalone Initialization Patterns
Each plugin can be run independently by initializing shared services and running its own MaterialApp. Typical steps:
- Ensure Flutter binding and platform-specific engines (e.g., MediaKit).
- Initialize AuthService with base URL and mock mode.
- Initialize AppDatabase in isolated mode.
- Optionally initialize plugin-specific databases or routers.
- Run runApp with ProviderScope and MaterialApp.

```mermaid
flowchart TD
SStart(["Standalone main()"]) --> Bind["Ensure FlutterBinding + Engine"]
Bind --> AuthInit["AuthService.initialize(baseUrl, mockMode)"]
AuthInit --> DBInit["AppDatabase.initialize(mode=isolated)"]
DBInit --> OptionalInit["Optional plugin-specific init (e.g., SongsDatabase)"]
OptionalInit --> RunApp["runApp(MaterialApp)"]
RunApp --> SEnd(["Standalone App Running"])
```

**Diagram sources**
- [platform/plugins/english_listening/lib/standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)
- [platform/plugins/flashcards/lib/standalone.dart:8-27](file://platform/plugins/flashcards/lib/standalone.dart#L8-L27)
- [platform/plugins/english_songs/lib/standalone.dart:13-65](file://platform/plugins/english_songs/lib/standalone.dart#L13-L65)

**Section sources**
- [platform/plugins/english_listening/lib/standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)
- [platform/plugins/flashcards/lib/standalone.dart:8-27](file://platform/plugins/flashcards/lib/standalone.dart#L8-L27)
- [platform/plugins/english_songs/lib/standalone.dart:13-65](file://platform/plugins/english_songs/lib/standalone.dart#L13-L65)

### Example: Flashcards Plugin Lifecycle Behavior
- Plugin registration: Declared in pluginRegistry.
- Shell routing: Mounted under /flashcards via routePath.
- UI lifecycle: FlashcardsHomeScreen.initState initializes ReviewNotificationService.
- Navigation: HomeScreen navigates to plugin.routePath and renders FlashcardsHomeScreen.

```mermaid
sequenceDiagram
participant Home as "HomeScreen"
participant Router as "GoRouter"
participant Plugin as "FlashcardsPlugin"
participant Screen as "FlashcardsHomeScreen"
Home->>Router : context.go("/flashcards")
Router->>Plugin : Resolve routePath "/flashcards"
Router->>Plugin : Call pageBuilder(context)
Plugin-->>Router : Return FlashcardsHomeScreen
Router->>Screen : Build widget
Screen->>Screen : initState -> NotificationService.initialize()
```

**Diagram sources**
- [platform/shell/lib/screens/home_screen.dart:72-111](file://platform/shell/lib/screens/home_screen.dart#L72-L111)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/flashcards/lib/plugin.dart:31-45](file://platform/plugins/flashcards/lib/plugin.dart#L31-L45)

**Section sources**
- [platform/plugins/flashcards/lib/plugin.dart:1-45](file://platform/plugins/flashcards/lib/plugin.dart#L1-L45)
- [platform/shell/lib/screens/home_screen.dart:72-111](file://platform/shell/lib/screens/home_screen.dart#L72-L111)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

## Dependency Analysis
- Coupling: Plugins depend only on shared packages (shared_auth, shared_db, shared_ui). They do not import other plugins.
- Cohesion: Each plugin encapsulates its UI and logic behind a single PlatformPlugin implementation.
- External dependencies: Shared services (AuthService, AppDatabase) are initialized by both shell and standalone entry points.
- Circular dependencies: Prevented by design; plugins cannot reference each other directly.

```mermaid
graph LR
Shell["Shell"] --> SharedAuth["shared_auth"]
Shell --> SharedDB["shared_db"]
Shell --> SharedUI["shared_ui"]
EL["EnglishListeningPlugin"] --> SharedUI
ES["SongLearningPlugin"] --> SharedUI
FC["FlashcardsPlugin"] --> SharedUI
EL -.-> SharedDB
ES -.-> SharedDB
FC -.-> SharedDB
```

**Diagram sources**
- [platform/shell/lib/main.dart:5-7](file://platform/shell/lib/main.dart#L5-L7)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)

**Section sources**
- [platform/shell/lib/main.dart:5-7](file://platform/shell/lib/main.dart#L5-L7)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)

## Performance Considerations
- Lazy loading: Plugin pages are built only when navigated to via GoRouter, reducing initial load time.
- Sorting cost: HomeScreen sorts pluginRegistry by sortOrder; keep the registry small and stable.
- Resource initialization: Defer heavy work until needed inside plugin screens/providers to avoid blocking startup.
- Database isolation: Standalone plugins use isolated databases to prevent contention with the shell.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Plugin not visible:
  - Ensure the plugin instance is added to pluginRegistry.
  - Verify routePath does not conflict with existing routes.
- Navigation fails:
  - Confirm plugin.routePath matches the GoRoute path added by the shell.
  - Check that plugin.pageBuilder returns a valid Widget.
- Standalone app crashes:
  - Ensure AuthService.initialize and AppDatabase.initialize are called before runApp.
  - For plugins requiring additional engines (e.g., MediaKit), ensure they are initialized in standalone main().
- State not initialized:
  - If a plugin requires global services, initialize them in initState of the root plugin screen or in a top-level provider.

**Section sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [platform/plugins/english_listening/lib/standalone.dart:9-29](file://platform/plugins/english_listening/lib/standalone.dart#L9-L29)
- [platform/plugins/flashcards/lib/standalone.dart:8-27](file://platform/plugins/flashcards/lib/standalone.dart#L8-L27)
- [platform/plugins/english_songs/lib/standalone.dart:13-65](file://platform/plugins/english_songs/lib/standalone.dart#L13-L65)

## Conclusion
Pixel Listen’s plugin system is intentionally lightweight and declarative. Plugins expose metadata and a page builder; the shell handles registration, routing, and rendering. There are no explicit lifecycle hooks like initialize/start/stop/dispose in the current interface. Lifecycle concerns should be implemented within plugin screens and services, following the initialization patterns shown in standalone entry points. This approach simplifies integration while maintaining clear boundaries between shell and plugins.

[No sources needed since this section summarizes without analyzing specific files]