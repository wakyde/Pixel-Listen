# Plugin Interface

<cite>
**Referenced Files in This Document**
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [platform/shared/shared_ui/lib/plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/shell/lib/app.dart](file://platform/shell/lib/app.dart)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_songs/lib/plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [platform/plugins/flashcards/lib/plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [platform/plugins/english_listening/lib/standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
- [platform/plugins/english_songs/lib/standalone.dart](file://platform/plugins/english_songs/lib/standalone.dart)
- [platform/plugins/flashcards/lib/standalone.dart](file://platform/plugins/flashcards/lib/standalone.dart)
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
This document explains the plugin interface system that enables consistent integration across all feature plugins in the application. It covers:
- The standardized plugin contract (PlatformPlugin)
- Plugin lifecycle and startup order
- Registration, discovery, and loading by the shell application
- Configuration options and how plugins expose UI pages
- Communication protocols between plugins and the host
- Dependency management and version compatibility
- Guidelines for building maintainable and extensible plugins

The goal is to help both new and experienced developers create plugins that integrate seamlessly with shared authentication, database, UI theme, and routing infrastructure.

## Project Structure
At a high level, the project consists of:
- Shared packages under platform/shared:
  - shared_ui: defines PlatformPlugin and shared UI primitives
  - shared_db: shared data layer and sync service
  - shared_auth: authentication and API client
- Shell app under platform/shell: hosts plugins, configures routes, and initializes shared services
- Feature plugins under platform/plugins: each implements PlatformPlugin and provides its own screens, models, providers, services, and optional standalone entrypoints

```mermaid
graph TB
subgraph "Shell App"
ShellMain["main.dart"]
ShellApp["app.dart"]
Registry["registry.dart"]
end
subgraph "Shared Packages"
SharedUI["shared_ui/plugin.dart<br/>Defines PlatformPlugin"]
SharedDB["shared_db"]
SharedAuth["shared_auth"]
end
subgraph "Plugins"
EL["english_listening/plugin.dart"]
ES["english_songs/plugin.dart"]
FC["flashcards/plugin.dart"]
end
ShellMain --> ShellApp
ShellApp --> Registry
Registry --> EL
Registry --> ES
Registry --> FC
EL --> SharedUI
ES --> SharedUI
FC --> SharedUI
EL --> SharedDB
ES --> SharedDB
FC --> SharedDB
EL --> SharedAuth
ES --> SharedAuth
FC --> SharedAuth
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

## Core Components
- PlatformPlugin: the standardized contract every plugin must implement. It exposes metadata (id, name, description, icon), route path, page builder, and sort order.
- Shell registry: a list of PlatformPlugin instances that the shell uses to register routes dynamically.
- Shell app: initializes shared services (authentication, database), then builds GoRouter with static routes plus dynamic plugin routes.
- Plugin implementations: concrete classes implementing PlatformPlugin and providing their main screen via pageBuilder.

Key responsibilities:
- PlatformPlugin: define identity, display info, and render the plugin’s primary UI.
- Shell registry: centralize plugin registration for discoverability.
- Shell app: compose routes from registry and render plugin pages.

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)

## Architecture Overview
The plugin architecture follows a simple contract-driven model:
- Plugins implement PlatformPlugin and are registered in the shell’s registry.
- On startup, the shell initializes shared services and constructs a router.
- The router includes both static routes and dynamic routes derived from the registry.
- When navigating to a plugin’s routePath, the shell invokes the plugin’s pageBuilder to render the UI.

```mermaid
sequenceDiagram
participant User as "User"
participant ShellMain as "Shell main.dart"
participant ShellApp as "Shell app.dart"
participant Router as "GoRouter"
participant Registry as "registry.dart"
participant Plugin as "PlatformPlugin"
User->>ShellMain : Launch app
ShellMain->>ShellMain : Initialize AuthService and AppDatabase
ShellMain->>ShellApp : Run ShellApp
ShellApp->>Router : Build routes (static + dynamic)
Router->>Registry : Read pluginRegistry
Registry-->>Router : List<PlatformPlugin>
Router->>Router : Register routes for plugin.routePath
User->>Router : Navigate to plugin.routePath
Router->>Plugin : Call pageBuilder(context)
Plugin-->>User : Render plugin UI
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Detailed Component Analysis

### PlatformPlugin Contract
PlatformPlugin defines the minimal surface area required for a plugin to integrate with the shell:
- id: unique identifier for the plugin
- name: display name
- description: short description
- icon: Material icon or custom IconData
- routePath: URL path used by the shell to navigate to the plugin
- pageBuilder: returns the plugin’s main UI widget; context may be null in standalone mode
- sortOrder: numeric weight controlling listing order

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
class SongLearningPlugin
class FlashcardsPlugin
PlatformPlugin <|.. EnglishListeningPlugin
PlatformPlugin <|.. SongLearningPlugin
PlatformPlugin <|.. FlashcardsPlugin
```

**Diagram sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)

### Plugin Lifecycle and Startup Order
Startup sequence:
1. Shell main initializes Flutter binding and media engine.
2. Shell main initializes AuthService and AppDatabase.
3. Shell runs ShellApp, which builds GoRouter.
4. GoRouter registers static routes and iterates over pluginRegistry to register dynamic routes using each plugin’s routePath and pageBuilder.
5. When a user navigates to a plugin route, the shell calls pageBuilder to render the plugin UI.

```mermaid
flowchart TD
Start(["App start"]) --> InitServices["Initialize AuthService and AppDatabase"]
InitServices --> BuildApp["Run ShellApp"]
BuildApp --> BuildRouter["Build GoRouter"]
BuildRouter --> RegisterStatic["Register static routes"]
BuildRouter --> RegisterDynamic["Iterate pluginRegistry and register plugin routes"]
RegisterStatic --> Ready(["App ready"])
RegisterDynamic --> Ready
Ready --> Navigate["User navigates to plugin.routePath"]
Navigate --> InvokeBuilder["Call plugin.pageBuilder(context)"]
InvokeBuilder --> Render["Render plugin UI"]
```

**Diagram sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

**Section sources**
- [platform/shell/lib/main.dart:9-24](file://platform/shell/lib/main.dart#L9-L24)
- [platform/shell/lib/app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)

### Plugin Registration Mechanism
Registration is centralized in the shell’s registry file:
- Each plugin package exports a class implementing PlatformPlugin.
- The shell imports these classes and adds them to pluginRegistry.
- The shell’s router reads pluginRegistry to generate routes at runtime.

```mermaid
flowchart TD
Dev["Developer implements PlatformPlugin"] --> Export["Export plugin class"]
Export --> AddDep["Add plugin dependency to shell pubspec.yaml"]
AddDep --> ImportReg["Import plugin in registry.dart"]
ImportReg --> AddToList["Add instance to pluginRegistry"]
AddToList --> Rebuild["Rebuild shell app"]
Rebuild --> Runtime["Shell reads pluginRegistry and registers routes"]
```

**Diagram sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

**Section sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

### Plugin Configuration Options
Configuration is primarily driven by the PlatformPlugin fields:
- id: unique plugin identifier
- name: display name
- description: short description
- icon: visual representation
- routePath: navigation path
- sortOrder: ordering weight

Additional configuration guidance:
- Use semantic versioning for plugins (MAJOR.MINOR.PATCH).
- Keep routePath unique and follow kebab-case conventions.
- Keep sortOrder within a reasonable range and use multiples of 10 for easy reordering.

For detailed constraints and examples, see the plugin spec.

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [PLUGIN_SPEC.md:166-197](file://PLUGIN_SPEC.md#L166-L197)
- [PLUGIN_SPEC.md:199-208](file://PLUGIN_SPEC.md#L199-L208)
- [PLUGIN_SPEC.md:456-476](file://PLUGIN_SPEC.md#L456-L476)

### Exposing Services and UI Components
- UI components: plugins should use shared_ui theme and responsive utilities to ensure consistent appearance and layout across devices.
- Services: plugins can provide Riverpod providers and services internally. They should not depend on other plugins’ packages; instead, they should share data through shared_db tables.

Guidelines:
- Use PlatformTheme and PlatformTextStyles from shared_ui for colors, typography, and spacing.
- Implement responsive layouts using ResponsiveLayout from shared_ui.
- Avoid direct cross-plugin dependencies; communicate via shared_db DAOs.

**Section sources**
- [PLUGIN_SPEC.md:311-341](file://PLUGIN_SPEC.md#L311-L341)
- [platform/plugins/flashcards/lib/plugin.dart:31-78](file://platform/plugins/flashcards/lib/plugin.dart#L31-L78)

### Communication Protocols Between Plugins and Host
- Routing: the shell registers routes based on plugin.routePath and renders plugin UI via pageBuilder.
- Data sharing: plugins read/write shared tables defined in shared_db. Cross-plugin communication happens through these shared tables rather than direct package references.
- Authentication and API: plugins use shared_auth to access authenticated API endpoints.

```mermaid
sequenceDiagram
participant Plugin as "Plugin UI"
participant SharedDB as "shared_db"
participant Backend as "Backend API"
Plugin->>SharedDB : Read/write shared tables
SharedDB-->>Plugin : Data results
Plugin->>Backend : Authenticated requests via shared_auth
Backend-->>Plugin : Responses
```

**Diagram sources**
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [PLUGIN_SPEC.md:29-37](file://PLUGIN_SPEC.md#L29-L37)
- [PLUGIN_SPEC.md:250-298](file://PLUGIN_SPEC.md#L250-L298)

**Section sources**
- [platform/shell/lib/app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)
- [PLUGIN_SPEC.md:29-37](file://PLUGIN_SPEC.md#L29-L37)
- [PLUGIN_SPEC.md:250-298](file://PLUGIN_SPEC.md#L250-L298)

### Plugin Dependency Management and Version Compatibility
- Direct plugin-to-plugin dependencies are not allowed.
- Use shared_db for data sharing across plugins.
- Schema changes in shared_db follow compatibility rules:
  - Adding tables or fields with defaults is backward compatible.
  - Removing tables/fields or adding NOT NULL fields without defaults requires migrations and advance notice.
- Semantic versioning applies to plugins: MAJOR for breaking changes, MINOR for features, PATCH for fixes.

```mermaid
flowchart TD
Change["Schema change in shared_db"] --> Type{"Change type?"}
Type --> |Add table| Compatible["Backward compatible"]
Type --> |Add field with default| Compatible
Type --> |Add NOT NULL field| Migration["Requires migration script"]
Type --> |Remove table| Breaking["Breaking change"]
Type --> |Remove field| Breaking
Type --> |Rename field| Migration
Compatible --> Publish["Publish with minor/patch version"]
Migration --> Plan["Plan migration and notify users"]
Breaking --> Deprecate["Deprecation period and major version bump"]
```

**Diagram sources**
- [PLUGIN_SPEC.md:291-310](file://PLUGIN_SPEC.md#L291-L310)
- [PLUGIN_SPEC.md:456-476](file://PLUGIN_SPEC.md#L456-L476)

**Section sources**
- [PLUGIN_SPEC.md:29-37](file://PLUGIN_SPEC.md#L29-L37)
- [PLUGIN_SPEC.md:291-310](file://PLUGIN_SPEC.md#L291-L310)
- [PLUGIN_SPEC.md:456-476](file://PLUGIN_SPEC.md#L456-L476)

### Examples of Implementing Custom Plugins
To implement a custom plugin:
- Create a Flutter package under platform/plugins.
- Implement PlatformPlugin with id, name, description, icon, routePath, pageBuilder, and sortOrder.
- Provide a standalone.dart entrypoint for independent testing and running.
- Register the plugin in the shell’s registry.dart and add the dependency in shell pubspec.yaml.

Reference implementation patterns:
- english_listening/plugin.dart
- english_songs/plugin.dart
- flashcards/plugin.dart

Standalone entrypoints demonstrate initialization of shared services and database modes:
- english_listening/standalone.dart
- english_songs/standalone.dart
- flashcards/standalone.dart

**Section sources**
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-29](file://platform/plugins/flashcards/lib/plugin.dart#L1-L29)
- [platform/plugins/english_listening/lib/standalone.dart:1-29](file://platform/plugins/english_listening/lib/standalone.dart#L1-L29)
- [platform/plugins/english_songs/lib/standalone.dart:1-65](file://platform/plugins/english_songs/lib/standalone.dart#L1-L65)
- [platform/plugins/flashcards/lib/standalone.dart:1-27](file://platform/plugins/flashcards/lib/standalone.dart#L1-L27)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Dependency Analysis
The shell depends on shared packages and plugin packages:
- shared_ui: defines PlatformPlugin and UI primitives
- shared_db: shared data layer and sync service
- shared_auth: authentication and API client
- plugin packages: english_listening, english_songs, flashcards

```mermaid
graph LR
Shell["Shell App"] --> SharedUI["shared_ui"]
Shell --> SharedDB["shared_db"]
Shell --> SharedAuth["shared_auth"]
Shell --> EL["english_listening"]
Shell --> ES["english_songs"]
Shell --> FC["flashcards"]
EL --> SharedUI
ES --> SharedUI
FC --> SharedUI
EL --> SharedDB
ES --> SharedDB
FC --> SharedDB
EL --> SharedAuth
ES --> SharedAuth
FC --> SharedAuth
```

**Diagram sources**
- [platform/shell/lib/main.dart:1-7](file://platform/shell/lib/main.dart#L1-L7)
- [platform/shell/lib/app.dart:1-17](file://platform/shell/lib/app.dart#L1-L17)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

**Section sources**
- [platform/shell/lib/main.dart:1-7](file://platform/shell/lib/main.dart#L1-L7)
- [platform/shell/lib/app.dart:1-17](file://platform/shell/lib/app.dart#L1-L17)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Performance Considerations
- Minimize heavy work during pageBuilder; defer expensive operations until after the first frame.
- Use shared_db efficiently: batch writes and avoid unnecessary reads.
- Leverage Riverpod providers to manage state and reduce rebuilds.
- Ensure plugin routes are lightweight; offload complex logic to services/providers.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Plugin does not appear in the shell:
  - Verify the plugin is added to pluginRegistry in registry.dart.
  - Confirm the plugin dependency is declared in shell pubspec.yaml.
- Route conflicts:
  - Ensure routePath values are unique across plugins.
- Standalone mode fails to launch:
  - Check that standalone.dart initializes AuthService and AppDatabase correctly.
- Theme inconsistencies:
  - Use PlatformTheme and PlatformTextStyles from shared_ui.
- Data not syncing:
  - Confirm SyncService registration for tables if backend sync is required.

**Section sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/plugins/english_listening/lib/standalone.dart:1-29](file://platform/plugins/english_listening/lib/standalone.dart#L1-L29)
- [platform/plugins/english_songs/lib/standalone.dart:1-65](file://platform/plugins/english_songs/lib/standalone.dart#L1-L65)
- [platform/plugins/flashcards/lib/standalone.dart:1-27](file://platform/plugins/flashcards/lib/standalone.dart#L1-L27)
- [PLUGIN_SPEC.md:345-364](file://PLUGIN_SPEC.md#L345-L364)

## Conclusion
The plugin interface system provides a clear, contract-based approach to extending the application. By implementing PlatformPlugin and registering in the shell’s registry, plugins gain seamless integration with shared authentication, database, and UI themes. Following the guidelines for dependency management, schema compatibility, and UI consistency ensures robust, maintainable, and extensible plugins.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Appendix A: Minimal Plugin Implementation Checklist
- Implement PlatformPlugin with all required fields.
- Provide a standalone.dart entrypoint for independent testing.
- Register the plugin in shell registry.dart and add dependency in shell pubspec.yaml.
- Use shared_ui for consistent theming and responsive layouts.
- Share data via shared_db tables; avoid direct plugin-to-plugin dependencies.
- Follow semantic versioning and schema compatibility rules.

**Section sources**
- [platform/shared/shared_ui/lib/plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [PLUGIN_SPEC.md:42-64](file://PLUGIN_SPEC.md#L42-L64)
- [PLUGIN_SPEC.md:99-162](file://PLUGIN_SPEC.md#L99-L162)
- [PLUGIN_SPEC.md:291-310](file://PLUGIN_SPEC.md#L291-L310)
- [PLUGIN_SPEC.md:456-476](file://PLUGIN_SPEC.md#L456-L476)