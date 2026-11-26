# Responsive Layouts

<cite>
**Referenced Files in This Document**
- [responsive.dart](file://platform/shared/shared_ui/lib/responsive.dart)
- [shared_ui.dart](file://platform/shared/shared_ui/lib/shared_ui.dart)
- [home_screen.dart](file://platform/shell/lib/screens/home_screen.dart)
- [control_bar.dart](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart)
- [theme.dart](file://platform/shared/shared_ui/lib/theme.dart)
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
This document explains the responsive layout utilities that enable adaptive user interfaces across different screen sizes and device orientations. It covers breakpoint definitions, media query helpers, layout strategies for mobile/tablet/desktop, widget composition patterns, practical examples, best practices for cross-platform UI (Android, iOS, Web, Desktop), performance considerations, and testing guidelines.

## Project Structure
The responsive system is implemented as a small, focused utility within the shared UI package and consumed by shell screens and plugin widgets.

```mermaid
graph TB
subgraph "Shared UI"
R["responsive.dart"]
T["theme.dart"]
S["shared_ui.dart"]
end
subgraph "Shell App"
H["home_screen.dart"]
end
subgraph "Plugin: English Listening"
C["control_bar.dart"]
end
S --> R
S --> T
H --> R
C --> T
```

**Diagram sources**
- [responsive.dart:1-40](file://platform/shared/shared_ui/lib/responsive.dart#L1-L40)
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)
- [home_screen.dart:1-111](file://platform/shell/lib/screens/home_screen.dart#L1-L111)
- [control_bar.dart:40-239](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L40-L239)
- [theme.dart:1-167](file://platform/shared/shared_ui/lib/theme.dart#L1-L167)

**Section sources**
- [responsive.dart:1-40](file://platform/shared/shared_ui/lib/responsive.dart#L1-L40)
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)

## Core Components
- ResponsiveLayout: A stateless widget that selects between compact, medium, and expanded layouts based on available width.
- Breakpoint helpers: Static methods to determine current breakpoint from BuildContext.
- Theme constants: Shared colors, spacing, and text styles used consistently across responsive components.

Key responsibilities:
- Provide a single entry point for responsive composition via builder callbacks.
- Expose simple boolean helpers for conditional logic inside widgets.
- Maintain consistent design tokens through theme utilities.

**Section sources**
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)
- [theme.dart:3-115](file://platform/shared/shared_ui/lib/theme.dart#L3-L115)

## Architecture Overview
Responsive behavior is driven by LayoutBuilder constraints and MediaQuery size checks. The system defines three breakpoints and provides both a composite widget and static helpers for flexible usage.

```mermaid
flowchart TD
Start(["Build ResponsiveLayout"]) --> Measure["Measure maxWidth via LayoutBuilder"]
Measure --> CheckExpanded{"maxWidth >= 840<br/>and expanded != null?"}
CheckExpanded --> |Yes| UseExpanded["Render expanded(builder)"]
CheckExpanded --> |No| CheckMedium{"maxWidth >= 600<br/>and medium != null?"}
CheckMedium --> |Yes| UseMedium["Render medium(builder)"]
CheckMedium --> |No| UseCompact["Render compact(builder)"]
UseExpanded --> End(["Done"])
UseMedium --> End
UseCompact --> End
```

**Diagram sources**
- [responsive.dart:26-39](file://platform/shared/shared_ui/lib/responsive.dart#L26-L39)

## Detailed Component Analysis

### ResponsiveLayout and Breakpoints
- Breakpoints:
  - Compact: width < 600
  - Medium: 600 ≤ width < 840
  - Expanded: width ≥ 840
- Selection strategy:
  - Uses LayoutBuilder to read constraints.maxWidth.
  - Prioritizes expanded, then medium, then falls back to compact.
  - Builder callbacks are optional except compact; if a larger breakpoint builder is not provided, it falls back to smaller ones.

Usage patterns:
- Composition with builders: pass compact/medium/expanded builders to render different layouts per breakpoint.
- Conditional logic: use isCompact/isMedium/isExpanded helpers to toggle features or adjust density.

```mermaid
classDiagram
class ResponsiveLayout {
+Widget build(context)
+static bool isCompact(context)
+static bool isMedium(context)
+static bool isExpanded(context)
}
```

**Diagram sources**
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)

**Section sources**
- [responsive.dart:3-39](file://platform/shared/shared_ui/lib/responsive.dart#L3-L39)

### Practical Example: Grid Layout Across Breakpoints
The shell’s home screen demonstrates responsive composition by changing the grid column count based on breakpoint:
- Compact: 2 columns
- Medium: 3 columns
- Expanded: 4 columns

```mermaid
sequenceDiagram
participant App as "HomeScreen"
participant RL as "ResponsiveLayout"
participant LB as "LayoutBuilder"
participant Grid as "GridView.builder"
App->>RL : Render with compact/medium/expanded builders
RL->>LB : Read constraints.maxWidth
LB-->>RL : maxWidth
alt maxWidth >= 840
RL-->>App : expanded builder -> Grid(crossAxisCount=4)
else maxWidth >= 600
RL-->>App : medium builder -> Grid(crossAxisCount=3)
else
RL-->>App : compact builder -> Grid(crossAxisCount=2)
end
```

**Diagram sources**
- [home_screen.dart:41-45](file://platform/shell/lib/screens/home_screen.dart#L41-L45)
- [responsive.dart:26-39](file://platform/shared/shared_ui/lib/responsive.dart#L26-L39)

**Section sources**
- [home_screen.dart:41-69](file://platform/shell/lib/screens/home_screen.dart#L41-L69)

### Practical Example: Adaptive Control Bar
A player control bar adapts its controls based on width:
- Compact: stacked rows with minimal controls
- Expanded: horizontal row with more controls visible

It uses a direct MediaQuery width check to choose between two control layouts.

```mermaid
flowchart TD
Enter(["ControlBar.build"]) --> GetWidth["Read MediaQuery.size.width"]
GetWidth --> IsCompact{"width < 600?"}
IsCompact --> |Yes| BuildCompact["Build compact controls"]
IsCompact --> |No| BuildExpanded["Build expanded controls"]
BuildCompact --> Done(["Done"])
BuildExpanded --> Done
```

**Diagram sources**
- [control_bar.dart:47-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L47-L74)
- [control_bar.dart:120-219](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L120-L219)

**Section sources**
- [control_bar.dart:47-74](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L47-L74)
- [control_bar.dart:120-219](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L120-L219)

### Theme and Design Tokens
Consistent visual design across responsive layouts relies on shared tokens:
- Colors: primary, surface, background, outline, semantic colors
- Spacing: xs/sm/md/lg/xl/xxl
- Text styles: headline/title/body/caption
- Theme data: light/dark Material themes

These tokens ensure responsive components remain visually cohesive on all platforms.

**Section sources**
- [theme.dart:3-115](file://platform/shared/shared_ui/lib/theme.dart#L3-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

## Dependency Analysis
- shared_ui exports responsive utilities and theme.
- Shell screens import shared_ui to use ResponsiveLayout.
- Plugin widgets may rely on theme tokens for consistent styling.

```mermaid
graph LR
SU["shared_ui.dart"] --> R["responsive.dart"]
SU --> TH["theme.dart"]
HS["home_screen.dart"] --> SU
CB["control_bar.dart"] --> TH
```

**Diagram sources**
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)
- [home_screen.dart:1-111](file://platform/shell/lib/screens/home_screen.dart#L1-L111)
- [control_bar.dart:40-239](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L40-L239)

**Section sources**
- [shared_ui.dart:1-3](file://platform/shared/shared_ui/lib/shared_ui.dart#L1-L3)
- [home_screen.dart:1-111](file://platform/shell/lib/screens/home_screen.dart#L1-L111)
- [control_bar.dart:40-239](file://platform/plugins/english_listening/lib/widgets/player/control_bar.dart#L40-L239)

## Performance Considerations
- Prefer LayoutBuilder-based selection over frequent rebuilds:
  - ResponsiveLayout computes once per constraint change and returns the appropriate builder result.
- Avoid heavy computations inside builder callbacks:
  - Precompute lists or derived data outside the builder when possible.
- Minimize nested rebuilds:
  - Keep responsive branches lightweight; move expensive logic into providers or memoized values.
- Use const constructors where feasible:
  - Reduces unnecessary rebuilds in responsive trees.
- Be mindful of MediaQuery reads:
  - Reading size frequently can trigger rebuilds; prefer passing computed values down or using LayoutBuilder constraints.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Unexpected fallback to compact layout:
  - Ensure expanded/medium builders are provided when targeting those breakpoints.
  - Verify container constraints allow sufficient width (e.g., avoid constrained parents like SizedBox with fixed small widths).
- Orientation changes not reflected:
  - Confirm the widget tree is rebuilt on orientation change; LayoutBuilder responds to constraint updates.
- Inconsistent spacing or sizing:
  - Use PlatformSpacing and PlatformTextStyles for consistent measurements across breakpoints.
- Conflicts between direct MediaQuery checks and ResponsiveLayout:
  - Prefer ResponsiveLayout for top-level layout decisions; use MediaQuery only for fine-grained adjustments within a specific branch.

**Section sources**
- [responsive.dart:26-39](file://platform/shared/shared_ui/lib/responsive.dart#L26-L39)
- [theme.dart:106-115](file://platform/shared/shared_ui/lib/theme.dart#L106-L115)

## Conclusion
The responsive layout utilities provide a clear, composable approach to adapting UI across screen sizes. By defining explicit breakpoints, offering builder-based composition, and exposing simple helpers, the system enables consistent, performant, and maintainable responsive designs across Android, iOS, Web, and Desktop. Using shared theme tokens ensures visual consistency, while following the outlined best practices helps deliver smooth experiences at scale.

[No sources needed since this section summarizes without analyzing specific files]