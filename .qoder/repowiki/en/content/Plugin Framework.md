# Plugin Framework

<cite>
**Referenced Files in This Document**
- [PLUGIN_SPEC.md](file://PLUGIN_SPEC.md)
- [plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [registry.dart](file://platform/shell/lib/registry.dart)
- [app.dart](file://platform/shell/lib/app.dart)
- [english_listening_plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [flashcards_plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [english_songs_plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
- [english_listening_standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
- [flashcards_standalone.dart](file://platform/plugins/flashcards/lib/standalone.dart)
- [english_songs_standalone.dart](file://platform/plugins/english_songs/lib/standalone.dart)
</cite>

## Table of Contents
1. Introduction
2. Project Structure
3. Core Components
4. Architecture Overview
5. Detailed Component Analysis
6. Dependency Analysis
7. Performance Considerations
8. Troubleshooting Guide
9. Conclusion

## Introduction
This document explains Pixel Listen’s plugin architecture and how plugins integrate with the shell application. It covers the base plugin interface, lifecycle and registration, dependency injection patterns, shared data access, communication and event handling strategies, discovery and dynamic loading, best practices for building custom plugins, and reference implementations from English Listening, Flashcards, and English Songs.

## Project Structure
Pixel Listen uses a modular Flutter package layout:
- Shared UI defines the base plugin contract that all plugins implement.
- Shell registers available plugins and dynamically routes to them.
- Each plugin is an independent Flutter package with its own entry point for standalone execution and a minimal plugin descriptor.

```mermaid
graph TB
subgraph "Shared"
SPI["PlatformPlugin Interface<br/>shared_ui/plugin.dart"]
end
subgraph "Shell"
REG["Plugin Registry<br/>shell/lib/registry.dart"]
APP["Shell App Router<br/>shell/lib/app.dart"]
end
subgraph "Plugins"
EL["English Listening<br/>plugins/english_listening/lib/plugin.dart"]
FC["Flashcards<br/>plugins/flashcards/lib/plugin.dart"]
ES["English Songs<br/>plugins/english_songs/lib/plugin.dart"]
end
SPI --> EL
SPI --> FC
SPI --> ES
REG --> EL
REG --> FC
REG --> ES
APP --> REG
```

**Diagram sources**
- [plugin.dart:3-17](file://platform/shared/shared_ui/lib/plugin.dart#L3-L17)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [english_listening_plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [flashcards_plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [english_songs_plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

**Section sources**
- [PLUGIN_SPEC.md:10-36](file://PLUGIN_SPEC.md#L10-L36)
- [PLUGIN_SPEC.md:40-64](file://PLUGIN_SPEC.md#L40-L64)

## Core Components
- PlatformPlugin: The abstract contract every plugin must implement (id, name, description, icon, routePath, pageBuilder, sortOrder).
- Plugin Registry: A centralized list of registered plugins consumed by the shell.
- Shell Router: Dynamically creates routes for each plugin using the registry.
- Standalone Entrypoints: Allow each plugin to run as a standalone app with isolated database and mock auth.

Key responsibilities:
- Contract definition: shared_ui/plugin.dart
- Registration: shell/lib/registry.dart
- Dynamic routing: shell/lib/app.dart
- Implementations: english_listening, flashcards, english_songs
- Standalone bootstrap: each plugin’s lib/standalone.dart

**Section sources**
- [plugin.dart:3-17](file://platform/shared/shared_ui/lib/plugin.dart#L3-L17)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [app.dart:20-108](file://platform/shell/lib/app.dart#L20-L108)
- [english_listening_standalone.dart:8-24](file://platform/plugins/english_listening/lib/standalone.dart#L8-L24)
- [flashcards_standalone.dart:8-24](file://platform/plugins/flashcards/lib/standalone.dart#L8-L24)
- [english_songs_standalone.dart:13-62](file://platform/plugins/english_songs/lib/standalone.dart#L13-L62)

## Architecture Overview
The shell discovers plugins at runtime via the registry and maps each plugin’s routePath to a GoRoute that renders the plugin’s pageBuilder. Plugins share infrastructure through shared packages (auth, db, ui) but do not depend on each other directly.

```mermaid
sequenceDiagram
participant User as "User"
participant Shell as "Shell App"
participant Router as "GoRouter"
participant Reg as "Plugin Registry"
participant P as "Plugin Instance"
User->>Shell : Open app
Shell->>Reg : Read pluginRegistry
Reg-->>Shell : List of PlatformPlugin
Shell->>Router : Build routes from registry
User->>Router : Navigate to /english-listening
Router->>P : Invoke pageBuilder(context)
P-->>Router : Return Widget
Router-->>User : Render plugin screen
```

**Diagram sources**
- [registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

## Detailed Component Analysis

### Base Plugin Interface and Lifecycle
- Interface: PlatformPlugin defines required metadata and a page builder.
- Lifecycle:
  - Initialization: No explicit lifecycle methods; plugins initialize services within their pages or providers.
  - Rendering: Shell calls pageBuilder when navigating to the plugin’s routePath.
  - Termination: Standard Flutter widget disposal applies.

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
- [plugin.dart:3-17](file://platform/shared/shared_ui/lib/plugin.dart#L3-L17)
- [english_listening_plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [flashcards_plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [english_songs_plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

**Section sources**
- [plugin.dart:3-17](file://platform/shared/shared_ui/lib/plugin.dart#L3-L17)

### Plugin Registration Mechanism
- Centralized registry holds instances of all plugins.
- Shell imports plugin descriptors and adds them to the registry list.
- Adding a new plugin requires:
  - Declaring the plugin package dependency in the shell.
  - Importing the plugin descriptor.
  - Instantiating it in the registry list.

```mermaid
flowchart TD
Start(["Add plugin package to shell"]) --> Import["Import plugin descriptor"]
Import --> Register["Instantiate and add to pluginRegistry"]
Register --> Rebuild["Rebuild shell app"]
Rebuild --> Verify["Verify card appears and navigates"]
```

**Diagram sources**
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

**Section sources**
- [PLUGIN_SPEC.md:211-240](file://PLUGIN_SPEC.md#L211-L240)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

### Dependency Injection Patterns
- Riverpod ProviderScope wraps the app in both shell and standalone modes.
- Shared Auth and DB are initialized before running the app.
- Plugins consume shared services via Riverpod providers (e.g., current user, database instance).

```mermaid
graph LR
PS["ProviderScope"] --> SA["AuthService.initialize(mockMode)"]
PS --> AD["AppDatabase.initialize(isolated)"]
PS --> UI["PlatformTheme / shared_ui"]
```

**Diagram sources**
- [english_listening_standalone.dart:8-24](file://platform/plugins/english_listening/lib/standalone.dart#L8-L24)
- [flashcards_standalone.dart:8-24](file://platform/plugins/flashcards/lib/standalone.dart#L8-L24)
- [english_songs_standalone.dart:13-62](file://platform/plugins/english_songs/lib/standalone.dart#L13-L62)

**Section sources**
- [PLUGIN_SPEC.md:250-299](file://PLUGIN_SPEC.md#L250-L299)

### Interface Contracts for Plugins
- Required fields and constraints:
  - id: snake_case, unique across plugins.
  - name: display title.
  - description: short summary.
  - icon: Material or custom IconData.
  - routePath: starts with “/”, must be unique.
  - pageBuilder: returns the main screen widget; context may be null in standalone mode.
  - sortOrder: numeric ordering hint.

Best practices:
- Keep id stable and globally unique.
- Use kebab-case for routePath.
- Provide meaningful names and descriptions.

**Section sources**
- [PLUGIN_SPEC.md:166-208](file://PLUGIN_SPEC.md#L166-L208)

### Plugin Communication, Events, and State Sharing
- Direct plugin-to-plugin dependencies are disallowed.
- Data sharing occurs via shared_db tables defined in the shared package.
- For cross-plugin state, read/write shared tables through DAOs provided by shared_db.
- For events, prefer observable state via Riverpod providers backed by shared_db.

Guidelines:
- Define shared entities in shared_db.
- Expose DAOs for reading/writing shared tables.
- Avoid importing other plugins’ packages.

**Section sources**
- [PLUGIN_SPEC.md:29-36](file://PLUGIN_SPEC.md#L29-L36)
- [PLUGIN_SPEC.md:269-299](file://PLUGIN_SPEC.md#L269-L299)

### Plugin Discovery and Dynamic Loading
- Discovery: Shell reads pluginRegistry at startup.
- Dynamic loading: Shell iterates over the registry and registers a GoRoute per plugin using routePath and pageBuilder.
- No filesystem scanning is used; registration is code-based.

```mermaid
sequenceDiagram
participant Shell as "Shell App"
participant Reg as "pluginRegistry"
participant GR as "GoRouter"
Shell->>Reg : Access list
loop For each plugin
Shell->>GR : Add route(plugin.routePath, builder : plugin.pageBuilder)
end
```

**Diagram sources**
- [registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

**Section sources**
- [app.dart:100-106](file://platform/shell/lib/app.dart#L100-L106)

### Reference Implementations

#### English Listening
- Implements PlatformPlugin with id, name, description, icon, routePath, pageBuilder, sortOrder.
- Standalone entry initializes auth and DB in isolated mode and runs a player screen.

```mermaid
classDiagram
class EnglishListeningPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
```

**Diagram sources**
- [english_listening_plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)

**Section sources**
- [english_listening_plugin.dart:5-26](file://platform/plugins/english_listening/lib/plugin.dart#L5-L26)
- [english_listening_standalone.dart:8-24](file://platform/plugins/english_listening/lib/standalone.dart#L8-L24)

#### Flashcards
- Implements PlatformPlugin and provides a home screen with multiple tabs (review, list, stats).
- Standalone entry initializes auth and DB in isolated mode and runs review screen.

```mermaid
classDiagram
class FlashcardsPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
```

**Diagram sources**
- [flashcards_plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)

**Section sources**
- [flashcards_plugin.dart:8-78](file://platform/plugins/flashcards/lib/plugin.dart#L8-L78)
- [flashcards_standalone.dart:8-24](file://platform/plugins/flashcards/lib/standalone.dart#L8-L24)

#### English Songs
- Implements PlatformPlugin with song learning features.
- Standalone entry initializes auth, DB, and songs database, then sets up internal routes for import and player screens.

```mermaid
classDiagram
class SongLearningPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
```

**Diagram sources**
- [english_songs_plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)

**Section sources**
- [english_songs_plugin.dart:5-26](file://platform/plugins/english_songs/lib/plugin.dart#L5-L26)
- [english_songs_standalone.dart:13-62](file://platform/plugins/english_songs/lib/standalone.dart#L13-L62)

## Dependency Analysis
- Plugins depend on shared packages (shared_auth, shared_db, shared_ui), not on each other.
- Shell depends on plugin packages to register them.
- No circular dependencies between plugins.

```mermaid
graph TB
SHARED["shared_auth / shared_db / shared_ui"]
SHELL["Shell App"]
EL["English Listening"]
FC["Flashcards"]
ES["English Songs"]
SHARED --> EL
SHARED --> FC
SHARED --> ES
SHELL --> EL
SHELL --> FC
SHELL --> ES
```

**Diagram sources**
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [PLUGIN_SPEC.md:17-28](file://PLUGIN_SPEC.md#L17-L28)

**Section sources**
- [PLUGIN_SPEC.md:17-28](file://PLUGIN_SPEC.md#L17-L28)
- [PLUGIN_SPEC.md:298-299](file://PLUGIN_SPEC.md#L298-L299)

## Performance Considerations
- Prefer lazy initialization of heavy services inside providers or screens rather than global startup.
- Use shared_db DAOs efficiently; batch writes where possible.
- Avoid unnecessary rebuilds by scoping Riverpod consumers and using selectors.
- Keep plugin pageBuilder lightweight; defer expensive work until needed.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Duplicate plugin id or routePath:
  - Ensure id uniqueness and routePath uniqueness across plugins.
- Plugin not appearing in shell:
  - Confirm the plugin package is added to shell dependencies and instantiated in pluginRegistry.
- Standalone app fails to launch:
  - Verify AuthService and AppDatabase initialization in standalone.dart.
- Cross-plugin data not visible:
  - Ensure you are reading/writing shared tables via shared_db DAOs, not importing another plugin’s package.

**Section sources**
- [PLUGIN_SPEC.md:479-503](file://PLUGIN_SPEC.md#L479-L503)
- [registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)
- [english_listening_standalone.dart:8-24](file://platform/plugins/english_listening/lib/standalone.dart#L8-L24)
- [flashcards_standalone.dart:8-24](file://platform/plugins/flashcards/lib/standalone.dart#L8-L24)
- [english_songs_standalone.dart:13-62](file://platform/plugins/english_songs/lib/standalone.dart#L13-L62)

## Conclusion
Pixel Listen’s plugin framework centers on a simple PlatformPlugin contract, a central registry, and dynamic routing in the shell. Plugins remain decoupled by design, sharing data exclusively through shared_db and consuming shared infrastructure via shared packages. Following the naming, structure, and testing guidelines ensures smooth integration and maintainability.

[No sources needed since this section summarizes without analyzing specific files]