# Plugin Architecture

<cite>
**Referenced Files in This Document**
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [README.md](file://README.md)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/shared/shared_ui/lib/plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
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
This document explains Pixel Listen’s modular plugin architecture. It covers the base plugin interface, how plugins extend the shell application while remaining isolated, registration and discovery mechanisms, lifecycle and initialization order, communication patterns with shared services, dependency injection strategies, resource management, error handling considerations, and guidelines for building custom plugins. Concrete examples are drawn from the English Listening, Flashcards, and English Songs plugins.

## Project Structure
Pixel Listen is organized into:
- Shell: the Flutter app that bootstraps services, registers plugins, and hosts navigation.
- Plugins: independent Flutter packages implementing a common plugin interface.
- Shared packages: authentication, database, and UI theme components used by both shell and plugins.
- Server: FastAPI backend providing APIs and data synchronization.

```mermaid
graph TB
subgraph "Shell"
SMain["shell/lib/main.dart"]
SApp["shell/lib/app.dart"]
SReg["shell/lib/registry.dart"]
end
subgraph "Plugins"
PListening["plugins/english_listening/lib/plugin.dart"]
PFlashcards["plugins/flashcards/lib/plugin.dart"]
PSongs["plugins/english_songs/lib/plugin.dart"]
end
subgraph "Shared"
IPlugin["shared/shared_ui/lib/plugin.dart"]
Auth["shared_auth"]
DB["shared_db"]
UI["shared_ui"]
end
subgraph "Server"
API["FastAPI Backend"]
end
SMain --> SApp
SApp --> SReg
SReg --> PListening
SReg --> PFlashcards
SReg --> PSongs
PListening --> IPlugin
PFlashcards --> IPlugin
PSongs --> IPlugin
PListening --> Auth
PFlashcards --> Auth
PSongs --> Auth
PListening --> DB
PFlashcards --> DB
PSongs --> DB
PListening --> UI
PFlashcards --> UI
PSongs --> UI
PListening --> API
PFlashcards --> API
PSongs --> API
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [README.md:5-18](file://README.md#L5-L18)

## Core Components
- PlatformPlugin interface: defines the contract every plugin must implement (id, name, description, icon, routePath, pageBuilder, sortOrder).
- Plugin registry: a list of PlatformPlugin instances consumed by the shell to build routes dynamically.
- Shell bootstrap: initializes shared services (authentication, database), then runs the shell app which hosts plugin pages via GoRouter.
- Example plugins: English Listening, Flashcards, and English Songs each implement PlatformPlugin and provide their main screen widget.

Key responsibilities:
- Interface contract ensures uniform metadata and routing behavior across all plugins.
- Registry centralizes plugin discovery within the shell.
- Shell manages lifecycle of shared services and delegates UI rendering to plugins through pageBuilder.

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:3-16](file://platform/shared/shared_ui/lib/plugin.dart#L3-L16)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

## Architecture Overview
The shell initializes shared infrastructure, then constructs a GoRouter configuration that includes routes for built-in screens and dynamic routes for each registered plugin. Each plugin supplies its own pageBuilder, which the shell invokes when navigating to the plugin’s routePath.

```mermaid
sequenceDiagram
participant App as "ShellApp"
participant Router as "GoRouter"
participant Reg as "pluginRegistry"
participant PL as "EnglishListeningPlugin"
participant PF as "FlashcardsPlugin"
participant PS as "SongLearningPlugin"
App->>Router : Build routes
Router->>Reg : Iterate plugins
Reg-->>Router : [PL, PF, PS]
Router->>PL : Read id/name/routePath/pageBuilder
Router->>PF : Read id/name/routePath/pageBuilder
Router->>PS : Read id/name/routePath/pageBuilder
Note over Router : Register dynamic routes for each plugin
```

**Diagram sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

## Detailed Component Analysis

### Base Plugin Interface: PlatformPlugin
PlatformPlugin defines the minimal contract for plugins:
- Metadata fields: id, name, description, icon, routePath, sortOrder.
- UI entry point: pageBuilder returns the plugin’s root Widget.

Design implications:
- Uniform metadata enables consistent display on the shell home screen.
- Route-based isolation: each plugin owns its route path and UI tree.
- Sorting allows predictable ordering in the shell UI.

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
- [platform/shared/shared_ui/lib/plugin.dart:3-16](file://platform/shared/shared_ui/lib/plugin.dart#L3-L16)
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:3-16](file://platform/shared/shared_ui/lib/plugin.dart#L3-L16)

### Plugin Registration and Discovery
- The shell maintains a static list of PlatformPlugin implementations in registry.dart.
- During router construction, the shell iterates over this list and registers a GoRoute for each plugin using plugin.routePath and plugin.pageBuilder.

Behavioral notes:
- Adding a new plugin requires two steps: add package dependency in shell pubspec.yaml and register an instance in registry.dart.
- No runtime discovery; registration is compile-time and explicit.

```mermaid
flowchart TD
Start(["Shell startup"]) --> LoadRegistry["Load pluginRegistry"]
LoadRegistry --> ForEach["For each plugin in registry"]
ForEach --> AddRoute["Register GoRoute(routePath -> pageBuilder)"]
AddRoute --> Next{"More plugins?"}
Next --> |Yes| ForEach
Next --> |No| Ready(["Routes ready"])
```

**Diagram sources**
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

**Section sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

### Lifecycle Management and Initialization Order
Initialization sequence:
1. WidgetsFlutterBinding.ensureInitialized().
2. MediaKit.ensureInitialized() for media playback.
3. AuthService.initialize() with base URL and mock mode.
4. AppDatabase.initialize() and setAppDatabase(db) to make DB available.
5. runApp(ProviderScope(child: ShellApp())).

Lifecycle characteristics:
- Shared services are initialized once at app start.
- Plugins do not perform global initialization here; they initialize state within their own widgets or providers.
- The shell does not call any plugin-specific init methods; plugins are passive until navigated to.

```mermaid
sequenceDiagram
participant Main as "main()"
participant Auth as "AuthService"
participant DB as "AppDatabase"
participant App as "ShellApp"
Main->>Main : ensureInitialized()
Main->>Auth : initialize(baseUrl, mockMode)
Main->>DB : initialize()
Main->>Main : setAppDatabase(db)
Main->>App : runApp(ProviderScope(ShellApp))
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)

### Communication Patterns Between Plugins and Shell
- Routing: Shell uses GoRouter to navigate to plugin pages based on plugin.routePath.
- Data access: Plugins use shared packages (shared_auth, shared_db, shared_ui) rather than direct shell dependencies.
- State management: Plugins typically use Riverpod providers within their own scope; shell provides ProviderScope globally.

Constraints:
- Plugins must not depend on other plugins’ packages.
- Cross-plugin data sharing occurs via shared tables defined in shared_db.

**Section sources**
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [PLUGIN_SPEC.md:29-37](file://PLUGIN_SPEC.md#L29-L37)

### Dependency Injection Strategies
- Global DI: ProviderScope wraps ShellApp, making Riverpod providers accessible throughout the app.
- Service availability: AuthService and AppDatabase are initialized before runApp, enabling providers to consume them.
- Plugin isolation: Each plugin can define its own providers and state without leaking into the shell.

Best practices:
- Keep plugin-scoped state local to the plugin.
- Use shared providers only for cross-cutting concerns (auth, db, theme).

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:111-128](file://platform/shell/lib/app.dart#L111-L128)

### Resource Management
- Media resources: MediaKit is initialized early to support audio/video playback across plugins.
- Database resources: AppDatabase is initialized once and made available to all plugins via shared_db.
- Theme resources: Shell applies PlatformTheme.light/dark consistently across plugin UIs.

Considerations:
- Plugins should avoid heavy synchronous work in initState; defer to async providers or background tasks.
- Release resources (e.g., media players) in dispose or when leaving plugin screens.

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:119-126](file://platform/shell/lib/app.dart#L119-L126)

### Error Handling
- Authentication errors: Handled by AuthService; plugins should check login state and redirect to login if needed.
- Database errors: Plugins should handle failures when reading/writing shared tables and surface user-friendly messages.
- Navigation safety: Ensure routePath uniqueness to avoid conflicts; validate parameters passed via GoRouter extra.

Guidelines:
- Wrap critical operations in try/catch and present actionable feedback.
- Avoid crashing the shell; isolate plugin errors within plugin boundaries.

**Section sources**
- [platform/shell/lib/app.dart:32-99](file://platform/shell/lib/app.dart#L32-L99)
- [PLUGIN_SPEC.md:479-503](file://PLUGIN_SPEC.md#L479-L503)

### Examples: Existing Plugins

#### English Listening Plugin
- Implements PlatformPlugin with id english_listening, route /english-listening, and returns ImportScreen as the main page.
- Uses shared UI theme and icons.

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
```

**Diagram sources**
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)

**Section sources**
- [platform/plugins/english_listening/lib/plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)

#### Flashcards Plugin
- Implements PlatformPlugin with id flashcards, route /flashcards, and returns FlashcardsHomeScreen.
- Initializes notification service in the home screen’s initState.

```mermaid
classDiagram
class FlashcardsPlugin {
+String id
+String name
+String description
+IconData icon
+String routePath
+WidgetBuilder pageBuilder
+int sortOrder
}
class FlashcardsHomeScreen {
+initState()
+build(context)
}
FlashcardsPlugin --> FlashcardsHomeScreen : "pageBuilder"
```

**Diagram sources**
- [platform/plugins/flashcards/lib/plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [platform/plugins/flashcards/lib/plugin.dart:31-78](file://platform/plugins/flashcards/lib/plugin.dart#L31-L78)

**Section sources**
- [platform/plugins/flashcards/lib/plugin.dart:8-78](file://platform/plugins/flashcards/lib/plugin.dart#L8-L78)

#### English Songs Plugin
- Implements PlatformPlugin with id english_songs, route /english-songs, and returns SongListScreen.

```mermaid
classDiagram
class SongLearningPlugin {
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
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

**Section sources**
- [platform/plugins/english_songs/lib/plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

## Dependency Analysis
- Shell depends on shared packages and plugin packages only through registry.
- Plugins depend on shared packages but not on each other.
- All plugins share the same PlatformPlugin interface from shared_ui.

```mermaid
graph LR
Shell["shell"] --> SharedUI["shared_ui"]
Shell --> SharedAuth["shared_auth"]
Shell --> SharedDB["shared_db"]
Shell --> Plugins["plugins/*"]
Plugins --> SharedUI
Plugins --> SharedAuth
Plugins --> SharedDB
```

**Diagram sources**
- [platform/shell/lib/app.dart:1-18](file://platform/shell/lib/app.dart#L1-L18)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

**Section sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

## Performance Considerations
- Defer heavy initialization to lazy providers or on-demand actions.
- Avoid blocking the UI thread during plugin startup; use async patterns.
- Reuse shared services (AuthService, AppDatabase) instead of recreating them per plugin.
- Minimize widget rebuilds by scoping state updates to relevant providers.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Duplicate route paths: Ensure each plugin’s routePath is unique to prevent GoRouter conflicts.
- Missing plugin registration: If a plugin does not appear in the shell, verify it is added to pluginRegistry.
- Authentication failures: Confirm AuthService is initialized and token handling is correct.
- Database schema mismatches: Follow schema compatibility rules in shared_db; migrations required for breaking changes.
- Independent run vs shell run: In standalone mode, initialize AuthService and AppDatabase appropriately; in shell mode, rely on shell-provided services.

**Section sources**
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [PLUGIN_SPEC.md:479-503](file://PLUGIN_SPEC.md#L479-L503)

## Conclusion
Pixel Listen’s plugin system centers on a simple, strict interface (PlatformPlugin) and an explicit registry pattern. The shell bootstraps shared services and dynamically registers plugin routes, ensuring isolation and independence while enabling shared data and UI consistency. Following the established patterns—implementing PlatformPlugin, registering in registry.dart, and using shared packages—ensures robust, maintainable plugins that integrate seamlessly with the shell.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Guidelines for Creating Custom Plugins
- Implement PlatformPlugin with unique id, descriptive name, concise description, appropriate icon, routePath, pageBuilder, and sortOrder.
- Add your plugin package as a dependency in shell/pubspec.yaml.
- Register an instance of your plugin in shell/lib/registry.dart.
- Use shared_auth, shared_db, and shared_ui for authentication, data, and UI consistency.
- Keep plugin logic isolated; avoid depending on other plugins’ packages.
- Provide a standalone.dart entry point for independent testing and execution.
- Test both shell integration and standalone operation.

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:3-16](file://platform/shared/shared_ui/lib/plugin.dart#L3-L16)
- [platform/shell/lib/registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [PLUGIN_SPEC.md:42-64](file://PLUGIN_SPEC.md#L42-L64)
- [PLUGIN_SPEC.md:99-162](file://PLUGIN_SPEC.md#L99-L162)
- [PLUGIN_SPEC.md:211-247](file://PLUGIN_SPEC.md#L211-L247)