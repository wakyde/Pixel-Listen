# Theming System

<cite>
**Referenced Files in This Document**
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
10. [Appendices](#appendices)

## Introduction
This document explains the theming system used across the application. It covers the complete color palette, light and dark ColorScheme configurations, convenient theme color accessors, standardized typography, consistent spacing constants, and full Material 3 ThemeData for both modes. It also provides guidance on extending or customizing themes while maintaining visual consistency.

## Project Structure
The theming system is implemented as a single cohesive module within the shared UI package:
- Theme definitions and helpers live in one file to keep colors, typography, spacing, and ThemeData centralized.

```mermaid
graph TB
subgraph "Shared UI"
T["theme.dart"]
end
T --> C1["PlatformColors"]
T --> C2["ThemeColors"]
T --> C3["PlatformTextStyles"]
T --> C4["PlatformSpacing"]
T --> C5["PlatformTheme"]
```

**Diagram sources**
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)
- [theme.dart:54-79](file://platform/shared/shared_ui/lib/theme.dart#L54-L79)
- [theme.dart:81-104](file://platform/shared/shared_ui/lib/theme.dart#L81-L104)
- [theme.dart:106-115](file://platform/shared/shared_ui/lib/theme.dart#L106-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

**Section sources**
- [theme.dart:1-167](file://platform/shared/shared_ui/lib/theme.dart#L1-L167)

## Core Components
- PlatformColors: Defines the complete color palette and two ColorScheme instances (light and dark).
- ThemeColors: Provides convenient access to selected theme colors via BuildContext.
- PlatformTextStyles: Standardizes headline, title, body, and caption text styles.
- PlatformSpacing: Centralized spacing scale for consistent layout.
- PlatformTheme: Supplies complete ThemeData for light and dark modes with Material 3 settings.

**Section sources**
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)
- [theme.dart:54-79](file://platform/shared/shared_ui/lib/theme.dart#L54-L79)
- [theme.dart:81-104](file://platform/shared/shared_ui/lib/theme.dart#L81-L104)
- [theme.dart:106-115](file://platform/shared/shared_ui/lib/theme.dart#L106-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

## Architecture Overview
The theming system follows a layered approach:
- Palette and schemes are defined at the base layer (PlatformColors).
- Convenience accessors wrap the active theme (ThemeColors).
- Typography and spacing provide design tokens (PlatformTextStyles, PlatformSpacing).
- ThemeData composes these tokens into complete themes (PlatformTheme).

```mermaid
classDiagram
class PlatformColors {
+Color primary
+Color secondary
+Color surface
+Color background
+Color error
+Color onPrimary
+Color onSurface
+Color onSurfaceVariant
+Color outline
+Color amber
+Color green
+Color teal
+Color orange
+Color red
+Color purple
+Color lightBlue
+Color cyan
+Color gray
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
+ThemeData light
+ThemeData dark
}
PlatformTheme --> PlatformColors : "uses"
ThemeColors --> PlatformColors : "reads from Theme"
PlatformTheme --> PlatformTextStyles : "composes"
PlatformTheme --> PlatformSpacing : "composes"
```

**Diagram sources**
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)
- [theme.dart:54-79](file://platform/shared/shared_ui/lib/theme.dart#L54-L79)
- [theme.dart:81-104](file://platform/shared/shared_ui/lib/theme.dart#L81-L104)
- [theme.dart:106-115](file://platform/shared/shared_ui/lib/theme.dart#L106-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

## Detailed Component Analysis

### PlatformColors
Purpose:
- Centralizes all color tokens and builds light/dark ColorScheme instances.

Key aspects:
- Primary, secondary, surface, background, and semantic colors (error, on* variants).
- Additional brand/semantic colors (amber, green, teal, orange, red, purple, lightBlue, cyan, gray).
- Light scheme uses bright surfaces and dark on-surface text; dark scheme inverts roles for contrast.
- SurfaceContainerHighest is included to support elevated container backgrounds.

Usage patterns:
- Reference static colors directly when constructing widgets outside of a theme context.
- Use ColorScheme properties when inside a themed widget tree.

Best practices:
- Prefer semantic names (e.g., onSurface) over raw hex values.
- Keep brand-specific colors grouped under descriptive names for clarity.

**Section sources**
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)

### ThemeColors
Purpose:
- Provides a concise, typed accessor to commonly used theme colors through BuildContext.

How it works:
- Reads the current Theme’s ColorScheme and maps relevant fields to a simple object.
- Exposes surface, onSurface, onSurfaceVariant, outline, and background (mapped from surfaceContainerHighest).

Typical usage:
- Obtain ThemeColors.of(context) in build methods to apply colors consistently.

Notes:
- The background token is sourced from surfaceContainerHighest to ensure proper elevation semantics.

**Section sources**
- [theme.dart:54-79](file://platform/shared/shared_ui/lib/theme.dart#L54-L79)

### PlatformTextStyles
Purpose:
- Standardizes typography tokens for headlines, titles, body copy, and captions.

Tokens:
- headline: larger, bold text for prominent headings.
- title: medium-weight text for section titles.
- body: default reading text.
- caption: small supporting text.

Guidelines:
- Apply these styles to Text widgets to maintain consistent hierarchy and readability.
- Override only when necessary to preserve accessibility and rhythm.

**Section sources**
- [theme.dart:81-104](file://platform/shared/shared_ui/lib/theme.dart#L81-L104)

### PlatformSpacing
Purpose:
- Ensures consistent spacing throughout the UI using a predictable scale.

Scale:
- xs, sm, md, lg, xl, xxl.

Guidelines:
- Use these constants for padding, margins, and gaps between components.
- Avoid hard-coded pixel values to maintain visual harmony.

**Section sources**
- [theme.dart:106-115](file://platform/shared/shared_ui/lib/theme.dart#L106-L115)

### PlatformTheme
Purpose:
- Supplies complete ThemeData for light and dark modes, including Material 3 configuration.

Light mode highlights:
- Enables Material 3.
- Uses PlatformColors.lightColorScheme.
- Sets scaffoldBackgroundColor to the platform background token.
- Configures AppBarTheme with centered title, no elevation, and subtle scrolled elevation.
- CardTheme with rounded corners and an outlined border using the outline color.
- NavigationBarTheme with rounded indicator shape and no elevation.

Dark mode highlights:
- Enables Material 3.
- Uses PlatformColors.darkColorScheme.
- Uses a darker scaffold background for improved contrast.
- Mirrors app bar, card, and navigation bar configurations with dark-appropriate colors.

Integration:
- Provide PlatformTheme.light or PlatformTheme.dark to MaterialApp’s theme parameter.

Extensibility:
- Extend by composing new ThemeData around the defaults and overriding specific fields.
- Preserve semantic tokens and spacing to maintain consistency.

**Section sources**
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

## Dependency Analysis
The theming components have clear, unidirectional dependencies:
- PlatformTheme depends on PlatformColors for color tokens and applies them to ThemeData.
- ThemeColors reads from the active Theme (MaterialApp-provided), not directly from PlatformColors.
- PlatformTextStyles and PlatformSpacing are independent tokens consumed by widgets and optionally composed into higher-level themes.

```mermaid
graph LR
PC["PlatformColors"] --> PT["PlatformTheme"]
TH["ThemeColors"] --> |reads| TM["Theme (MaterialApp)"]
TS["PlatformTextStyles"] --> W["Widgets"]
PS["PlatformSpacing"] --> W
PT --> W
```

**Diagram sources**
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)
- [theme.dart:54-79](file://platform/shared/shared_ui/lib/theme.dart#L54-L79)
- [theme.dart:81-104](file://platform/shared/shared_ui/lib/theme.dart#L81-L104)
- [theme.dart:106-115](file://platform/shared/shared_ui/lib/theme.dart#L106-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

**Section sources**
- [theme.dart:3-167](file://platform/shared/shared_ui/lib/theme.dart#L3-L167)

## Performance Considerations
- Static tokens (colors, styles, spacing) are constant and incur no runtime cost.
- ThemeColors.of(context) performs a lightweight lookup from the current Theme; avoid excessive rebuilds by minimizing unnecessary state changes.
- Using Material 3 reduces redundant style calculations and improves rendering performance on supported platforms.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Colors appear incorrect in dark mode:
  - Ensure you are using semantic tokens (e.g., onSurface) rather than fixed colors.
  - Verify that MaterialApp is configured with PlatformTheme.dark and that the device/system brightness matches expectations.
- Low contrast text:
  - Check that onSurface and onPrimary tokens are applied to text over their respective backgrounds.
- Inconsistent spacing:
  - Replace hard-coded spacings with PlatformSpacing constants.
- Typography inconsistencies:
  - Use PlatformTextStyles instead of ad-hoc TextStyle definitions.

**Section sources**
- [theme.dart:3-52](file://platform/shared/shared_ui/lib/theme.dart#L3-L52)
- [theme.dart:81-104](file://platform/shared/shared_ui/lib/theme.dart#L81-L104)
- [theme.dart:106-115](file://platform/shared/shared_ui/lib/theme.dart#L106-L115)
- [theme.dart:117-167](file://platform/shared/shared_ui/lib/theme.dart#L117-L167)

## Conclusion
The theming system centralizes design tokens and provides robust, accessible defaults for both light and dark modes. By using PlatformColors, ThemeColors, PlatformTextStyles, PlatformSpacing, and PlatformTheme, teams can maintain visual consistency, improve accessibility, and simplify customization across the application.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Extending and Customizing Themes
Recommended approach:
- Start from PlatformTheme.light or PlatformTheme.dark.
- Compose a new ThemeData by merging your overrides.
- Preserve semantic tokens and spacing to keep the design language intact.

Example pattern (conceptual):
- Create a custom theme builder that takes the default theme and applies component-specific overrides (e.g., button shapes, icon colors).
- Inject the custom theme into MaterialApp.

[No sources needed since this section provides conceptual guidance]