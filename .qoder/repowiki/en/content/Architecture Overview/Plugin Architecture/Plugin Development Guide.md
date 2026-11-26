# Plugin Development Guide

<cite>
**Referenced Files in This Document**
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [DEVELOPMENT_DOCS.md](file://DEVELOPMENT_DOCS.md)
- [README.md](file://README.md)
- [platform/shared/shared_ui/lib/plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [platform/shell/lib/registry.dart](file://platform/shell/lib/registry.dart)
- [platform/shell/pubspec.yaml](file://platform/shell/pubspec.yaml)
- [platform/plugins/english_listening/lib/plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [platform/plugins/english_listening/lib/standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
- [platform/plugins/english_listening/pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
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
10. [Appendices](#appendices)

## Introduction
This guide explains how to create custom plugins for Pixel Listen. A plugin is a standalone Flutter package that can run inside the shell application or as an independent app. Plugins share authentication, database, UI theme, and responsive layout through shared packages. The shell provides plugin registration, routing, and navigation. You will learn how to set up a plugin project, implement the required interface, organize files, integrate with shared services, handle platform-specific features, test, debug, and optimize performance. Practical examples cover UI-based, service-based, and utility-style plugins.

## Project Structure
Pixel Listen uses a monorepo structure:
- Shell: application container, plugin registry, and navigation
- Plugins: individual feature packages
- Shared: shared_auth, shared_db, shared_ui
- Server: FastAPI backend

```mermaid
graph TB
subgraph "Shell"
S_MAIN["shell/main.dart"]
S_REGISTRY["shell/lib/registry.dart"]
S_PUBSPEC["shell/pubspec.yaml"]
end
subgraph "Plugins"
P_ENGLISH["plugins/english_listening"]
P_FLASHCARDS["plugins/flashcards"]
P_SONGS["plugins/english_songs"]
end
subgraph "Shared"
SH_AUTH["shared/shared_auth"]
SH_DB["shared/shared_db"]
SH_UI["shared/shared_ui"]
end
subgraph "Server"
SERVER["server (FastAPI)"]
end
S_MAIN --> S_REGISTRY
S_REGISTRY --> P_ENGLISH
S_REGISTRY --> P_FLASHCARDS
S_REGISTRY --> P_SONGS
P_ENGLISH --> SH_AUTH
P_ENGLISH --> SH_DB
P_ENGLISH --> SH_UI
P_FLASHCARDS --> SH_AUTH
P_FLASHCARDS --> SH_DB
P_FLASHCARDS --> SH_UI
P_SONGS --> SH_AUTH
P_SONGS --> SH_DB
P_SONGS --> SH_UI
SH_DB --> SERVER
```

**Diagram sources**
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [platform/shell/pubspec.yaml:1-37](file://platform/shell/pubspec.yaml#L1-L37)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/flashcards/lib/plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [README.md:1-81](file://README.md#L1-L81)
- [DEVELOPMENT_DOCS.md:51-143](file://DEVELOPMENT_DOCS.md#L51-L143)

## Core Components
The core plugin contract is defined by the PlatformPlugin interface. Every plugin must implement this interface and provide:
- id: unique snake_case identifier
- name: display name
- description: short description
- icon: Material icon
- routePath: route path starting with "/"
- pageBuilder: returns the main widget
- sortOrder: integer for ordering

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
- [platform/plugins/flashcards/lib/plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [PLATFORM_SHARED_PLUGIN_INTERFACE:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [ENGLISH_LISTENING_PLUGIN:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [FLASHCARDS_PLUGIN:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [SONG_LEARNING_PLUGIN:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

## Architecture Overview
The shell initializes shared services, loads the plugin registry, and navigates to plugin pages. Each plugin implements PlatformPlugin and exposes its main screen via pageBuilder. Plugins use shared_auth for authentication, shared_db for local data and sync, and shared_ui for consistent theming and responsive layouts.

```mermaid
sequenceDiagram
participant User as "User"
participant Shell as "Shell App"
participant Registry as "pluginRegistry"
participant Router as "go_router"
participant Plugin as "PlatformPlugin"
participant Screen as "pageBuilder Widget"
User->>Shell : Launch shell
Shell->>Shell : Initialize shared_auth, shared_db
Shell->>Registry : Read plugin list
Registry-->>Shell : List<PlatformPlugin>
User->>Shell : Tap plugin card
Shell->>Router : Navigate to plugin.routePath
Router->>Plugin : Resolve pageBuilder(context)
Plugin-->>Screen : Return main widget
Screen-->>User : Render plugin UI
```

**Diagram sources**
- [DEVELOPMENT_DOCS.md:360-441](file://DEVELOPMENT_DOCS.md#L360-L441)
- [platform/shell/lib/registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Detailed Component Analysis

### Step-by-Step Plugin Creation
Follow these steps to create a new plugin:

1. Create a new Flutter package under platform/plugins:
   - Run flutter create --template=package my_plugin
   - Place it under platform/plugins/my_plugin

2. Define directory structure:
   - lib/plugin.dart: implement PlatformPlugin
   - lib/standalone.dart: minimal main() for independent runs
   - lib/screens/: UI screens
   - lib/providers/: Riverpod state providers
   - lib/services/: business logic and API calls
   - lib/models/: data models
   - lib/utils/: utilities
   - assets/: plugin assets (images, JSON)
   - pubspec.yaml: dependencies and assets

3. Implement PlatformPlugin:
   - Provide id, name, description, icon, routePath, pageBuilder, sortOrder
   - Ensure id is unique and routePath does not conflict

4. Add independent entry point:
   - Initialize AuthService in mock mode
   - Initialize AppDatabase in isolated mode
   - Wrap MaterialApp with ProviderScope
   - Use PlatformTheme from shared_ui

5. Register the plugin in the shell:
   - Add dependency in shell/pubspec.yaml pointing to your plugin path
   - Import plugin.dart in shell/lib/registry.dart
   - Add your plugin instance to pluginRegistry

6. Verify:
   - Shell home shows your plugin card
   - Clicking navigates to your plugin page
   - Running the plugin independently works

**Section sources**
- [PLUGIN_SPEC.md:40-163](file://PLUGIN_SPEC.md#L40-L163)
- [DEVELOPMENT_DOCS.md:381-391](file://DEVELOPMENT_DOCS.md#L381-L391)

### Naming Conventions and Package Organization
- id: lowercase letters and underscores, length 3–50, unique across plugins
- name: display name, ≤ 20 characters
- description: ≤ 30 characters
- routePath: starts with "/", kebab-case recommended
- sortOrder: 0–999, multiples of 10 are suggested

Organize code by feature:
- screens for UI pages
- providers for Riverpod state
- services for business logic
- models for data structures
- utils for helpers
- assets for static resources

Avoid direct dependencies between plugins. Share data through shared_db tables.

**Section sources**
- [PLUGIN_SPEC.md:166-208](file://PLUGIN_SPEC.md#L166-L208)
- [PLUGIN_SPEC.md:291-310](file://PLUGIN_SPEC.md#L291-L310)

### Implementing Core Plugin Functionality
- Authentication: use shared_auth to get current user and authenticated Dio client
- Database: use shared_db to read/write shared tables; initialize in isolated mode for standalone runs
- UI: use shared_ui for colors, typography, spacing, and ResponsiveLayout
- Routing: expose pageBuilder returning your main screen; ensure routePath is unique

Example patterns:
- UI-based plugin: return a Scaffold with NavigationBar and IndexedStack for multiple tabs
- Service-based plugin: encapsulate API calls and sync logic in services; expose UI via pageBuilder
- Utility plugin: provide helper functions and widgets; still implement PlatformPlugin to be discoverable

**Section sources**
- [PLUGIN_SPEC.md:250-341](file://PLUGIN_SPEC.md#L250-L341)
- [platform/plugins/flashcards/lib/plugin.dart:31-78](file://platform/plugins/flashcards/lib/plugin.dart#L31-L78)

### Integrating With Shared Services
Authentication:
- Initialize AuthService with baseUrl and mockMode for development
- Access currentUserProvider and authenticated Dio client

Database:
- In shell mode, use databaseProvider
- In standalone mode, initialize AppDatabase with DatabaseMode.isolated
- Read/write shared tables via DAOs exposed by shared_db

UI Theme:
- Use PlatformTheme.light/dark
- Use PlatformColors, PlatformTextStyles, PlatformSpacing
- Use ResponsiveLayout for compact/medium/expanded breakpoints

**Section sources**
- [platform/plugins/english_listening/lib/standalone.dart:1-29](file://platform/plugins/english_listening/lib/standalone.dart#L1-L29)
- [platform/plugins/flashcards/lib/standalone.dart:1-27](file://platform/plugins/flashcards/lib/standalone.dart#L1-L27)
- [platform/plugins/english_songs/lib/standalone.dart:1-65](file://platform/plugins/english_songs/lib/standalone.dart#L1-L65)
- [PLUGIN_SPEC.md:311-341](file://PLUGIN_SPEC.md#L311-L341)

### Handling Platform-Specific Features
- Media playback: media_kit initialization in standalone entry points
- Notifications: initialize notification services in plugin startup
- Routing: use go_router for complex navigation within plugin standalone apps

Best practices:
- Keep platform-specific initialization in standalone.dart
- Avoid platform-specific code in shared plugin logic unless necessary
- Test both shell integration and standalone execution

**Section sources**
- [platform/plugins/english_listening/lib/standalone.dart:1-29](file://platform/plugins/english_listening/lib/standalone.dart#L1-L29)
- [platform/plugins/english_songs/lib/standalone.dart:1-65](file://platform/plugins/english_songs/lib/standalone.dart#L1-L65)

### Practical Examples

#### UI-Based Plugin Example
Pattern:
- Implement PlatformPlugin
- Return a StatefulWidget as pageBuilder
- Use NavigationBar and IndexedStack to manage multiple screens
- Initialize any plugin-level services in initState

Reference:
- [FlashcardsPlugin:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)

#### Service-Based Plugin Example
Pattern:
- Encapsulate API calls and data synchronization in services
- Expose UI via pageBuilder
- Use shared_auth and shared_db for authenticated requests and local storage

Reference:
- [EnglishListeningPlugin:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)

#### Utility Plugin Example
Pattern:
- Provide reusable widgets, utilities, and helpers
- Still implement PlatformPlugin to be listed in shell
- Keep minimal UI in pageBuilder if needed

Reference:
- [SongLearningPlugin:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [platform/plugins/flashcards/lib/plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [platform/plugins/english_listening/lib/plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [platform/plugins/english_songs/lib/plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

### Testing Strategies for Plugins
- Unit tests: validate plugin.id uniqueness, routePath format, sorting order
- Widget tests: verify standalone app launches and displays expected text
- Integration tests: verify navigation from shell home to plugin page
- Mock auth and database in standalone tests using mockMode and isolated DB

References:
- [PLUGIN_SPEC.md:420-452](file://PLUGIN_SPEC.md#L420-L452)

**Section sources**
- [PLUGIN_SPEC.md:420-452](file://PLUGIN_SPEC.md#L420-L452)

### Debugging Techniques
- Enable debug banners in plugin standalone apps
- Log initialization steps for AuthService and AppDatabase
- Validate routes and parameters passed to plugin screens
- Use Flutter DevTools to inspect widget trees and provider states

References:
- [platform/plugins/english_songs/lib/standalone.dart:54-65](file://platform/plugins/english_songs/lib/standalone.dart#L54-L65)

**Section sources**
- [platform/plugins/english_songs/lib/standalone.dart:54-65](file://platform/plugins/english_songs/lib/standalone.dart#L54-L65)

### Performance Optimization
- Load heavy assets lazily
- Cache dictionaries and collocations in memory
- Debounce frequent UI updates (e.g., typing input)
- Use efficient subtitle parsing and avoid redundant computations
- Prefer streaming media where possible

References:
- [DEVELOPMENT_DOCS.md:575-639](file://DEVELOPMENT_DOCS.md#L575-L639)

**Section sources**
- [DEVELOPMENT_DOCS.md:575-639](file://DEVELOPMENT_DOCS.md#L575-L639)

### Templates and Boilerplate Code
Use these references as templates:
- Minimal plugin implementation: [PLUGIN_SPEC.md:99-128](file://PLUGIN_SPEC.md#L99-L128)
- Minimal standalone entry point: [PLUGIN_SPEC.md:130-162](file://PLUGIN_SPEC.md#L130-L162)
- Shell registration example: [PLUGIN_SPEC.md:211-240](file://PLUGIN_SPEC.md#L211-L240)

**Section sources**
- [PLUGIN_SPEC.md:99-162](file://PLUGIN_SPEC.md#L99-L162)
- [PLUGIN_SPEC.md:211-240](file://PLUGIN_SPEC.md#L211-L240)

### Migration Guide for Existing Plugins
When updating existing plugins:
- Ensure PlatformPlugin fields follow naming constraints
- Update routePath to avoid conflicts
- Align sortOrder with desired ordering
- If adding new shared tables, register SyncService and update server routers and models accordingly

References:
- [PLUGIN_SPEC.md:345-418](file://PLUGIN_SPEC.md#L345-L418)

**Section sources**
- [PLUGIN_SPEC.md:345-418](file://PLUGIN_SPEC.md#L345-L418)

## Dependency Analysis
The shell depends on all plugins and shared packages. Plugins depend only on shared packages, never on other plugins.

```mermaid
graph LR
SHELL["shell"] --> SH_UI["shared_ui"]
SHELL --> SH_AUTH["shared_auth"]
SHELL --> SH_DB["shared_db"]
SHELL --> ENGLISH["english_listening"]
SHELL --> FLASH["flashcards"]
SHELL --> SONGS["english_songs"]
ENGLISH --> SH_UI
ENGLISH --> SH_AUTH
ENGLISH --> SH_DB
FLASH --> SH_UI
FLASH --> SH_AUTH
FLASH --> SH_DB
SONGS --> SH_UI
SONGS --> SH_AUTH
SONGS --> SH_DB
```

**Diagram sources**
- [platform/shell/pubspec.yaml:1-37](file://platform/shell/pubspec.yaml#L1-L37)
- [platform/plugins/english_listening/pubspec.yaml:1-38](file://platform/plugins/english_listening/pubspec.yaml#L1-L38)

**Section sources**
- [platform/shell/pubspec.yaml:1-37](file://platform/shell/pubspec.yaml#L1-L37)
- [platform/plugins/english_listening/pubspec.yaml:1-38](file://platform/plugins/english_listening/pubspec.yaml#L1-L38)

## Performance Considerations
- Initialization cost: keep standalone main() minimal; defer heavy work until needed
- Memory usage: cache large datasets like vocabulary and collocations once at startup
- Rendering efficiency: avoid rebuilding entire screens on small state changes; use Riverpod providers wisely
- Network calls: batch requests and debounce network retries
- Media handling: use appropriate codecs and stream formats; prefer HTTP Range for large media

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Duplicate plugin ID: lint detects duplicates; rename id to be unique
- Route path conflicts: ensure routePath is unique across plugins
- Missing shared dependencies: add shared_auth, shared_db, shared_ui to plugin pubspec.yaml
- Standalone app crashes: verify AuthService.initialize(mockMode: true) and AppDatabase.initialize(mode: DatabaseMode.isolated)
- Shell cannot find plugin: add path dependency in shell/pubspec.yaml and register in registry.dart
- Data not syncing: register table with SyncService and implement corresponding server endpoints

References:
- [PLUGIN_SPEC.md:479-503](file://PLUGIN_SPEC.md#L479-L503)
- [DEVELOPMENT_DOCS.md:399-408](file://DEVELOPMENT_DOCS.md#L399-L408)

**Section sources**
- [PLUGIN_SPEC.md:479-503](file://PLUGIN_SPEC.md#L479-L503)
- [DEVELOPMENT_DOCS.md:399-408](file://DEVELOPMENT_DOCS.md#L399-L408)

## Conclusion
You now have a complete guide to building, integrating, testing, and optimizing Pixel Listen plugins. Follow the PlatformPlugin interface, organize your code consistently, rely on shared services, and validate both shell integration and standalone operation. Use the provided references as templates and migration guides to maintain compatibility and quality.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Appendix A: Quick Checklist for New Plugins
- Implement PlatformPlugin with valid id, name, description, icon, routePath, pageBuilder, sortOrder
- Provide standalone.dart with mock auth and isolated DB
- Add plugin dependency in shell/pubspec.yaml
- Register plugin in shell/lib/registry.dart
- Test shell navigation and standalone launch
- Ensure no direct plugin-to-plugin dependencies
- Document README and include tests

**Section sources**
- [PLUGIN_SPEC.md:456-476](file://PLUGIN_SPEC.md#L456-L476)