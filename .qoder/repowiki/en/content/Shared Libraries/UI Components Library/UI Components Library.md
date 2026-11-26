# UI Components Library

<cite>
**Referenced Files in This Document**
- [theme.dart](file://platform/shared/shared_ui/lib/theme.dart)
- [responsive.dart](file://platform/shared/shared_ui/lib/responsive.dart)
- [plugin.dart](file://platform/shared/shared_ui/lib/plugin.dart)
- [shared_ui.dart](file://platform/shared/shared_ui/lib/shared_ui.dart)
- [app.dart](file://platform/shell/lib/app.dart)
- [registry.dart](file://platform/shell/lib/registry.dart)
- [english_listening_plugin.dart](file://platform/plugins/english_listening/lib/plugin.dart)
- [flashcards_plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [english_songs_plugin.dart](file://platform/plugins/english_songs/lib/plugin.dart)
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
This document describes the shared UI components library that powers theming, responsive layouts, and plugin integration across the application. It explains how to create custom themes, implement responsive layouts, and integrate new plugins using a standardized interface. The goal is to maintain visual consistency, improve accessibility, and provide reusable patterns for building screens and widgets.

## Project Structure
The shared UI library is organized into focused modules:
- Theming: color schemes, typography, spacing, and Material theme configuration
- Responsive utilities: layout breakpoints and adaptive builders
- Plugin interface: contract for registering feature modules with the shell

```mermaid
graph TB
subgraph "Shared UI"
T["theme.dart"]
R["responsive.dart"]
P["plugin.dart"]
E["shared_ui.dart"]
end
subgraph "Shell App"
A["app.dart"]
RG["registry.dart"]
end
subgraph "Plugins"
EL["english_listening_plugin.dart"]
FC["flashcards_plugin.dart"]
ES["english_songs_plugin.dart"]
end
E --> T
E --> R
E --> P
A --> E
RG --> P
RG --> EL
RG --> FC
RG --> ES
```

**Diagram sources**
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)
- [app.dart:1-128](file://platform/shell/lib/app.dart#L1-L128)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [english_listening_plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [flashcards_plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [english_songs_plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)
- [app.dart:1-128](file://platform/shell/lib/app.dart#L1-L128)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Core Components
- Theme system: centralized colors, text styles, spacing, and Material theme definitions for light and dark modes
- Responsive layout: breakpoint-based widget selection and helper methods for screen size checks
- Plugin interface: abstract contract defining metadata, routing, and page builder for each feature module

Key responsibilities:
- Provide consistent visual tokens (colors, typography, spacing)
- Offer responsive composition helpers
- Standardize plugin registration and navigation

**Section sources**
- [theme.dart:1-167](file://platform/shared/shared_ui/lib/theme.dart#L1-L167)
- [responsive.dart:1-40](file://platform/shared/shared_ui/lib/responsive.dart#L1-L40)
- [plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

## Architecture Overview
The shell app consumes the shared UI library to configure global theming and route plugin pages. Plugins implement the platform plugin interface and are registered centrally. At runtime, the shell builds routes from the registry and renders plugin-provided pages.

```mermaid
sequenceDiagram
participant Shell as "ShellApp"
participant Router as "GoRouter"
participant Registry as "pluginRegistry"
participant Plugin as "PlatformPlugin"
participant Page as "pageBuilder(context)"
Shell->>Router : Initialize routes
Router->>Registry : Read registered plugins
loop For each plugin
Router->>Plugin : Access routePath and pageBuilder
Router->>Page : Invoke pageBuilder(context)
Page-->>Router : Return Widget
end
Router-->>Shell : Render active route
```

**Diagram sources**
- [app.dart:20-109](file://platform/shell/lib/app.dart#L20-L109)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)

## Detailed Component Analysis

### Theming System
The theming system defines:
- Color palette and color schemes for light and dark modes
- Typography tokens for headlines, titles, body, and captions
- Spacing scale for consistent padding and margins
- Material theme configurations for app-wide styling

Design principles:
- Use semantic color roles (primary, secondary, surface, error)
- Maintain contrast ratios for readability
- Keep elevation and border radius consistent across cards and navigation elements

Custom theme creation steps:
- Define your own color scheme or extend existing tokens
- Provide light and dark ThemeData instances
- Apply the theme at the app root via MaterialApp

Accessibility considerations:
- Ensure sufficient contrast between onSurface and background
- Prefer semantic colors for feedback states (success, warning, error)
- Avoid relying solely on color to convey meaning; pair with icons or labels

```mermaid
classDiagram
class PlatformColors {
+Color primary
+Color secondary
+Color surface
+Color background
+ColorScheme lightColorScheme
+ColorScheme darkColorScheme
}
class ThemeColors {
+Color surface
+Color onSurface
+Color onSurfaceVariant
+Color outline
+Color background
+of(context) ThemeColors
}
class PlatformTextStyles {
+TextStyle headline
+TextStyle title
+TextStyle body
+TextStyle caption
}
class PlatformSpacing {
+double xs
+double sm
+double md
+double lg
+double xl
+double xxl
}
class PlatformTheme {
+light ThemeData
+dark ThemeData
}
PlatformTheme --> PlatformColors : "uses"
ThemeColors --> PlatformColors : "reads from Theme"
```

**Diagram sources**
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)
- [theme.dart:54-79](file://platform/shared/shared_ui/lib/theme.dart#L54-L79)
- [theme.dart:81-115](file://platform/shared/shared_ui/lib/theme.dart#L81-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

**Section sources**
- [theme.dart:1-167](file://platform/shared/shared_ui/lib/theme.dart#L1-L167)

### Responsive Layout Utilities
ResponsiveLayout provides:
- Breakpoint-based rendering for compact, medium, and expanded sizes
- Static helpers to query current breakpoint
- LayoutBuilder-driven adaptation based on constraints

Breakpoints:
- Compact: width < 600
- Medium: 600 ≤ width < 840
- Expanded: width ≥ 840

Usage pattern:
- Provide compact builder always
- Optionally provide medium and expanded builders
- Let the component choose the appropriate layout

```mermaid
flowchart TD
Start(["Build ResponsiveLayout"]) --> Measure["Measure constraints.maxWidth"]
Measure --> CheckExpanded{"≥ 840 and expanded provided?"}
CheckExpanded --> |Yes| RenderExpanded["Render expanded(context)"]
CheckExpanded --> |No| CheckMedium{"≥ 600 and medium provided?"}
CheckMedium --> |Yes| RenderMedium["Render medium(context)"]
CheckMedium --> |No| RenderCompact["Render compact(context)"]
RenderExpanded --> End(["Done"])
RenderMedium --> End
RenderCompact --> End
```

**Diagram sources**
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)

**Section sources**
- [responsive.dart:1-40](file://platform/shared/shared_ui/lib/responsive.dart#L1-L40)

### Plugin Interface and Integration
The plugin interface standardizes how features register themselves with the shell:
- Metadata: id, name, description, icon
- Routing: routePath
- Rendering: pageBuilder returns a Widget
- Ordering: sortOrder controls listing order

Shell integration:
- The shell reads the plugin registry and creates GoRoute entries dynamically
- Each plugin’s pageBuilder is invoked when its route is navigated to

```mermaid
classDiagram
class PlatformPlugin {
<<abstract>>
+String id
+String name
+String description
+IconData icon
+String routePath
+WidgetBuilder pageBuilder
+int sortOrder
}
class EnglishListeningPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
class FlashcardsPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
class SongLearningPlugin {
+id
+name
+description
+icon
+routePath
+pageBuilder
+sortOrder
}
PlatformPlugin <|-- EnglishListeningPlugin
PlatformPlugin <|-- FlashcardsPlugin
PlatformPlugin <|-- SongLearningPlugin
```

**Diagram sources**
- [plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [english_listening_plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [flashcards_plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [english_songs_plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [plugin.dart:1-17](file://platform/shared/shared_ui/lib/plugin.dart#L1-L17)
- [english_listening_plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [flashcards_plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [english_songs_plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

### Styling Conventions and Accessibility
Styling conventions:
- Use semantic tokens from PlatformTextStyles and PlatformSpacing
- Apply consistent card shapes and borders via PlatformTheme
- Prefer Material 3 defaults for elevation and shape

Accessibility guidelines:
- Ensure text meets contrast requirements against background
- Use accessible labels for icons and buttons
- Support dynamic text scaling by avoiding fixed font sizes where possible

[No sources needed since this section provides general guidance]

### Examples and Patterns

#### Custom Theme Creation
Steps:
- Create a new ThemeData instance using PlatformTheme.light or PlatformTheme.dark as a base
- Override colorScheme values to match brand colors
- Update scaffoldBackgroundColor and component themes as needed
- Configure MaterialApp with the new theme

Reference:
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

#### Responsive Layout Implementation
Pattern:
- Wrap content with ResponsiveLayout
- Provide compact builder for small screens
- Add medium and expanded builders for larger screens

Reference:
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)

#### Component Composition Patterns
Patterns:
- Compose complex screens using ResponsiveLayout for structure
- Use ThemeColors.of(context) to access semantic colors
- Build reusable widgets that consume PlatformTextStyles and PlatformSpacing

Reference:
- [theme.dart:54-79](file://platform/shared/shared_ui/lib/theme.dart#L54-L79)
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)

## Dependency Analysis
The shell depends on the shared UI library for theming and routing. Plugins depend on the shared UI library for the plugin interface and can optionally use theming and responsive utilities.

```mermaid
graph LR
SharedUI["shared_ui.dart"] --> Theme["theme.dart"]
SharedUI --> Responsive["responsive.dart"]
SharedUI --> PluginIF["plugin.dart"]
ShellApp["shell/app.dart"] --> SharedUI
Registry["shell/registry.dart"] --> PluginIF
EL["plugins/english_listening/plugin.dart"] --> PluginIF
FC["plugins/flashcards/plugin.dart"] --> PluginIF
ES["plugins/english_songs/plugin.dart"] --> PluginIF
```

**Diagram sources**
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)
- [app.dart:1-128](file://platform/shell/lib/app.dart#L1-L128)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [english_listening_plugin.dart:1-26](file://platform/plugins/english_listening/lib/plugin.dart#L1-L26)
- [flashcards_plugin.dart:1-78](file://platform/plugins/flashcards/lib/plugin.dart#L1-L78)
- [english_songs_plugin.dart:1-26](file://platform/plugins/english_songs/lib/plugin.dart#L1-L26)

**Section sources**
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)
- [app.dart:1-128](file://platform/shell/lib/app.dart#L1-L128)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

## Performance Considerations
- Prefer const constructors for static tokens and widgets to reduce rebuilds
- Use LayoutBuilder sparingly; cache expensive computations outside build
- Avoid heavy work inside pageBuilder; delegate to providers or services
- Keep theme objects immutable and reuse them across the app

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Theme not applied: Ensure MaterialApp uses PlatformTheme.light and PlatformTheme.dark
- Routes missing: Verify plugins are added to the registry and implement all required fields
- Responsive layout not adapting: Confirm breakpoints and builders are provided correctly
- Contrast/accessibility warnings: Adjust colors to meet contrast ratios and add labels

References:
- [app.dart:111-128](file://platform/shell/lib/app.dart#L111-L128)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [responsive.dart:15-24](file://platform/shared/shared_ui/lib/responsive.dart#L15-L24)

**Section sources**
- [app.dart:111-128](file://platform/shell/lib/app.dart#L111-L128)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [responsive.dart:15-24](file://platform/shared/shared_ui/lib/responsive.dart#L15-L24)

## Conclusion
The shared UI library provides a cohesive foundation for theming, responsive design, and plugin-based architecture. By following the defined interfaces and conventions, teams can maintain visual consistency, improve accessibility, and scale the application with new features seamlessly.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Design System Principles and Guidelines
- Consistency: Use shared tokens for colors, typography, and spacing
- Clarity: Favor semantic names and clear visual hierarchy
- Accessibility: Ensure contrast, scalable text, and meaningful labels
- Extensibility: Encapsulate changes within theme and plugin boundaries

[No sources needed since this section provides general guidance]