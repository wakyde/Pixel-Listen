# Testing Strategy

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [DEVELOPMENT_DOCS.md](file://DEVELOPMENT_DOCS.md)
- [main.py](file://platform/server/main.py)
- [config.py](file://platform/server/config.py)
- [async_guard_test.dart](file://platform/plugins/english_listening/test/async_guard_test.dart)
- [scoring_test.dart](file://platform/plugins/english_listening/test/scoring_test.dart)
- [subtitle_parser_test.dart](file://platform/plugins/english_listening/test/subtitle_parser_test.dart)
- [memorization_scorer_test.dart](file://platform/plugins/english_listening/test/memorization_scorer_test.dart)
- [sm2_test.dart](file://platform/plugins/flashcards/test/sm2_test.dart)
- [shared_auth_test.dart](file://platform/shared/shared_auth/test/shared_auth_test.dart)
- [shared_db_test.dart](file://platform/shared/shared_db/test/shared_db_test.dart)
- [shared_ui_test.dart](file://platform/shared/shared_ui/test/shared_ui_test.dart)
- [widget_test.dart](file://platform/shell/test/widget_test.dart)
- [api_config.dart](file://platform/shared/shared_auth/lib/api_config.dart)
- [database.dart](file://platform/shared/shared_db/lib/database.dart)
- [theme.dart](file://platform/shared/shared_ui/lib/theme.dart)
- [registry.dart](file://platform/shell/lib/registry.dart)
- [app.dart](file://platform/shell/lib/app.dart)
- [home_screen.dart](file://platform/shell/lib/screens/home_screen.dart)
</cite>

## Update Summary
**Changes Made**
- Updated shared package testing section to reflect compatibility updates for shared_auth, shared_db, and shared_ui packages
- Enhanced widget testing section with three-plugin homepage functionality validation
- Added new shared_ui package testing coverage
- Updated dependency analysis to include shared_ui package
- Enhanced troubleshooting guide with new shared package testing patterns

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
This document describes Pixel Listen's multi-layered testing strategy across Dart/Flutter plugins, Python backend services, and shared libraries. It covers unit testing patterns, integration testing for APIs and data layers, UI testing with Flutter's framework, mocking strategies for external dependencies, test data management, environment setup, coverage expectations, CI practices, and debugging techniques for failing tests. The goal is to make the testing approach accessible to both new contributors and experienced engineers while ensuring reliability across media import, subtitle parsing, scoring algorithms, flashcard scheduling, authentication, database operations, and shared UI components.

## Project Structure
Pixel Listen follows a monorepo structure:
- platform/shell: Flutter shell app that hosts plugins and shares infrastructure
- platform/plugins: Feature packages (e.g., english_listening, flashcards, english_songs)
- platform/shared: Shared Dart packages (auth, db, ui)
- platform/server: Python FastAPI backend with routers, middleware, and configuration

```mermaid
graph TB
subgraph "Shell"
S["shell/app.dart"]
W["shell/test/widget_test.dart"]
end
subgraph "Plugins"
EL["english_listening"]
FC["flashcards"]
ES["english_songs"]
end
subgraph "Shared"
SA["shared_auth"]
SD["shared_db"]
SU["shared_ui"]
end
subgraph "Server"
M["server/main.py"]
C["server/config.py"]
end
W --> S
S --> EL
S --> FC
S --> ES
EL --> SA
EL --> SD
EL --> SU
FC --> SA
FC --> SD
FC --> SU
ES --> SA
ES --> SD
ES --> SU
S --> M
```

**Diagram sources**
- [widget_test.dart:1-21](file://platform/shell/test/widget_test.dart#L1-L21)
- [main.py:1-42](file://platform/server/main.py#L1-L42)
- [config.py:1-23](file://platform/server/config.py#L1-L23)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)
- [DEVELOPMENT_DOCS.md:51-113](file://DEVELOPMENT_DOCS.md#L51-L113)

## Core Components
This section summarizes the primary components under test and their responsibilities:
- Subtitle parsing: robust handling of SRT/VTT/ASS formats, bilingual detection, entity decoding, malformed input resilience
- Scoring utilities: normalization, accuracy calculation, character-level diffing for typing mode
- Memorization scoring: heuristic scoring based on CEFR tokens, collocations, and phrasal verbs
- Flashcard scheduling: SM-2 algorithm correctness across rating transitions
- Authentication and DB shared libraries: minimal unit tests validating core behavior
- Shared UI theme and color system: brand color consistency validation
- Shell widget rendering: basic widget tree validation with three-plugin homepage functionality

Key test files:
- [subtitle_parser_test.dart](file://platform/plugins/english_listening/test/subtitle_parser_test.dart)
- [scoring_test.dart](file://platform/plugins/english_listening/test/scoring_test.dart)
- [memorization_scorer_test.dart](file://platform/plugins/english_listening/test/memorization_scorer_test.dart)
- [sm2_test.dart](file://platform/plugins/flashcards/test/sm2_test.dart)
- [async_guard_test.dart](file://platform/plugins/english_listening/test/async_guard_test.dart)
- [shared_auth_test.dart](file://platform/shared/shared_auth/test/shared_auth_test.dart)
- [shared_db_test.dart](file://platform/shared/shared_db/test/shared_db_test.dart)
- [shared_ui_test.dart](file://platform/shared/shared_ui/test/shared_ui_test.dart)
- [widget_test.dart](file://platform/shell/test/widget_test.dart)

**Section sources**
- [subtitle_parser_test.dart:1-242](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L1-L242)
- [scoring_test.dart:1-101](file://platform/plugins/english_listening/test/scoring_test.dart#L1-L101)
- [memorization_scorer_test.dart:1-226](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L1-L226)
- [sm2_test.dart:1-191](file://platform/plugins/flashcards/test/sm2_test.dart#L1-L191)
- [async_guard_test.dart:1-60](file://platform/plugins/english_listening/test/async_guard_test.dart#L1-L60)
- [shared_auth_test.dart:1-10](file://platform/shared/shared_auth/test/shared_auth_test.dart#L1-L10)
- [shared_db_test.dart:1-18](file://platform/shared/shared_db/test/shared_db_test.dart#L1-L18)
- [shared_ui_test.dart:1-11](file://platform/shared/shared_ui/test/shared_ui_test.dart#L1-L11)
- [widget_test.dart:1-21](file://platform/shell/test/widget_test.dart#L1-L21)

## Architecture Overview
The system integrates Flutter plugins with a Python backend. Tests span multiple layers:
- Unit tests validate pure logic (parsing, scoring, scheduling)
- Widget tests ensure shell renders correctly with all three plugins
- Integration tests should cover API endpoints, database operations, and external service integrations (AI transcription, translation)

```mermaid
sequenceDiagram
participant Client as "Flutter Plugin"
participant Server as "FastAPI Server"
participant DB as "SQLite Database"
participant AI as "External AI Service"
Client->>Server : "POST /api/auth/login"
Server->>DB : "Validate credentials"
DB-->>Server : "User record"
Server-->>Client : "JWT tokens"
Client->>Server : "POST /api/video/download"
Server->>AI : "Whisper transcription"
AI-->>Server : "SRT content"
Server->>DB : "Persist media metadata"
Server-->>Client : "fileId + metadata"
```

**Diagram sources**
- [main.py:16-37](file://platform/server/main.py#L16-L37)
- [config.py:6-20](file://platform/server/config.py#L6-L20)

## Detailed Component Analysis

### Subtitle Parsing Tests
SubtitleParser tests verify:
- Standard SRT parsing with correct cue IDs, durations, and text
- Multi-line text merging and HTML tag stripping
- Malformed time entries are skipped gracefully
- Empty content returns empty lists
- HTML entities conversion
- VTT parsing including header skipping and cue settings removal
- Routing by file extension (.srt vs .vtt) with fallback
- ASS bilingual parsing separating English and native translations

```mermaid
flowchart TD
Start(["Parse Input"]) --> DetectFormat{"Extension?"}
DetectFormat --> |.srt| ParseSRT["parseSrt()"]
DetectFormat --> |.vtt| ParseVTT["parseVTT()"]
DetectFormat --> |other| Fallback["Default to SRT"]
ParseSRT --> ValidateCues["Validate cues<br/>Strip HTML<br/>Decode entities"]
ParseVTT --> ValidateCues
Fallback --> ValidateCues
ValidateCues --> Output["List<Cue>"]
```

**Diagram sources**
- [subtitle_parser_test.dart:6-91](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L6-L91)
- [subtitle_parser_test.dart:93-158](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L93-L158)
- [subtitle_parser_test.dart:160-195](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L160-L195)
- [subtitle_parser_test.dart:197-240](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L197-L240)

**Section sources**
- [subtitle_parser_test.dart:1-242](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L1-L242)

### Scoring Utilities Tests
ScoringUtils tests validate:
- Normalization rules: lowercase, punctuation handling, space collapsing, trimming
- Accuracy calculation: perfect match, partial match, case insensitivity, punctuation ignored, empty inputs
- Character-level diffing: correct, incorrect, missing, extra statuses

```mermaid
flowchart TD
A["Input expected, typed"] --> B["normalizeForCompare()"]
B --> C["calcAccuracy()"]
C --> D{"Perfect match?"}
D --> |Yes| E["Return 100%"]
D --> |No| F["buildCharDiff()"]
F --> G["Render diffs<br/>correct/incorrect/missing/extra"]
```

**Diagram sources**
- [scoring_test.dart:5-34](file://platform/plugins/english_listening/test/scoring_test.dart#L5-L34)
- [scoring_test.dart:36-71](file://platform/plugins/english_listening/test/scoring_test.dart#L36-L71)
- [scoring_test.dart:73-100](file://platform/plugins/english_listening/test/scoring_test.dart#L73-L100)

**Section sources**
- [scoring_test.dart:1-101](file://platform/plugins/english_listening/test/scoring_test.dart#L1-L101)

### Memorization Scorer Tests
MemorizationScorer tests confirm:
- Simple lines score low; complex lines with CEFR tokens score higher
- Collocation presence increases scores
- Scores remain within 1–10 range
- evaluateAll processes all cues and returns metadata
- extractHighlights identifies CEFR words, collocations, and phrasal verbs
- Large dataset processing without errors

```mermaid
flowchart TD
Start(["SubtitleCue"]) --> ComputeScore["calculateScore()"]
ComputeScore --> CheckTokens{"CEFR/Collocation tokens?"}
CheckTokens --> |Yes| Boost["Increase score"]
CheckTokens --> |No| Base["Base score"]
Boost --> Clamp["Clamp to 1-10"]
Base --> Clamp
Clamp --> Result["Score"]
```

**Diagram sources**
- [memorization_scorer_test.dart:12-107](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L12-L107)
- [memorization_scorer_test.dart:109-137](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L109-L137)
- [memorization_scorer_test.dart:139-208](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L139-L208)
- [memorization_scorer_test.dart:210-226](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L210-L226)

**Section sources**
- [memorization_scorer_test.dart:1-226](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L1-L226)

### SM-2 Algorithm Tests
Sm2Algorithm tests validate:
- Rating 0 resets interval and adjusts ease factor
- Rating 1 halves interval
- Rating 2 advances intervals correctly, including edge cases at interval=0 or interval=3
- Rating 3 boosts interval significantly
- Ease factor lower bound enforcement
- Review count increments
- Full progression matches specification

```mermaid
stateDiagram-v2
[*] --> Initial
Initial --> IntervalReset : "rating=0"
Initial --> HalfInterval : "rating=1"
Initial --> AdvanceInterval : "rating=2"
Initial --> BoostInterval : "rating=3"
IntervalReset --> NextReview
HalfInterval --> NextReview
AdvanceInterval --> NextReview
BoostInterval --> NextReview
NextReview --> [*]
```

**Diagram sources**
- [sm2_test.dart:7-103](file://platform/plugins/flashcards/test/sm2_test.dart#L7-L103)
- [sm2_test.dart:105-137](file://platform/plugins/flashcards/test/sm2_test.dart#L105-L137)
- [sm2_test.dart:139-190](file://platform/plugins/flashcards/test/sm2_test.dart#L139-L190)

**Section sources**
- [sm2_test.dart:1-191](file://platform/plugins/flashcards/test/sm2_test.dart#L1-L191)

### Async Guard Tests
AsyncGuard tests ensure:
- Success path returns result
- Exception path returns null and invokes onError callback
- Custom error messages can be provided

```mermaid
flowchart TD
Start(["asyncGuard(action)"]) --> TryAction["Execute action"]
TryAction --> Success{"Success?"}
Success --> |Yes| ReturnResult["Return result"]
Success --> |No| HandleError["Invoke onError<br/>Return null"]
```

**Diagram sources**
- [async_guard_test.dart:5-38](file://platform/plugins/english_listening/test/async_guard_test.dart#L5-L38)
- [async_guard_test.dart:40-59](file://platform/plugins/english_listening/test/async_guard_test.dart#L40-L59)

**Section sources**
- [async_guard_test.dart:1-60](file://platform/plugins/english_listening/test/async_guard_test.dart#L1-L60)

### Shared Libraries Tests
Updated to reflect compatibility updates across shared packages:

#### Shared Auth Tests
- Validates ApiConfig defaults to local backend server
- Confirms defaultBaseUrl and currentBaseUrl properties work correctly
- Ensures authentication configuration is properly initialized

#### Shared Database Tests  
- Verifies AppDatabase schema version is at v4
- Validates core table registration including favorites, flashcards, and sync_status tables
- Uses LazyDatabase pattern for pure in-memory schema validation without IO dependencies

#### Shared UI Tests
- Confirms PlatformColors maintains brand color consistency
- Validates primary and error color definitions
- Ensures theme system provides consistent visual design across the application

```mermaid
flowchart TD
SA["shared_auth tests"] --> AC["ApiConfig validation"]
SD["shared_db tests"] --> SC["Schema version check"]
SU["shared_ui tests"] --> PC["PlatformColors validation"]
AC --> AB["Backend URL config"]
SC --> ST["Table registration"]
PC --> TC["Theme consistency"]
```

**Diagram sources**
- [shared_auth_test.dart:5-10](file://platform/shared/shared_auth/test/shared_auth_test.dart#L5-L10)
- [shared_db_test.dart:6-18](file://platform/shared/shared_db/test/shared_db_test.dart#L6-L18)
- [shared_ui_test.dart:6-11](file://platform/shared/shared_ui/test/shared_ui_test.dart#L6-L11)

**Section sources**
- [shared_auth_test.dart:1-10](file://platform/shared/shared_auth/test/shared_auth_test.dart#L1-L10)
- [shared_db_test.dart:1-18](file://platform/shared/shared_db/test/shared_db_test.dart#L1-L18)
- [shared_ui_test.dart:1-11](file://platform/shared/shared_ui/test/shared_ui_test.dart#L1-L11)

### Enhanced Widget Tests
Updated to reflect enhanced widget testing with three-plugin homepage functionality validation:

The widget test now validates comprehensive homepage functionality:
- Initializes AuthService in mock mode for testing
- Renders ShellApp with ProviderScope for state management
- Asserts ShellApp widget renders correctly
- **Enhanced**: Validates that exactly three plugin cards are displayed (English Listening, Flashcards, Song Learning)
- Uses `find.byType(Card)` with `pluginRegistry.length` assertion to ensure dynamic card count matches registered plugins

```mermaid
flowchart TD
Start(["Widget Test"]) --> Init["Initialize AuthService<br/>SharedPreferences mock"]
Init --> Render["Render ShellApp with ProviderScope"]
Render --> Settle["pumpAndSettle()"]
Settle --> Assert1["Assert ShellApp exists"]
Assert1 --> Assert2["Assert Card count = pluginRegistry.length"]
Assert2 --> ThreePlugins["Three Plugin Cards:<br/>English Listening<br/>Flashcards<br/>Song Learning"]
```

**Diagram sources**
- [widget_test.dart:9-21](file://platform/shell/test/widget_test.dart#L9-L21)
- [registry.dart:6-10](file://platform/shell/lib/registry.dart#L6-L10)

**Section sources**
- [widget_test.dart:1-21](file://platform/shell/test/widget_test.dart#L1-L21)

## Dependency Analysis
Testing dependencies and relationships:
- Flutter plugin tests depend on flutter_test and package-specific modules
- Backend tests (not present yet) would depend on pytest, httpx, and test databases
- Shared library tests are isolated and minimal
- Widget tests depend on shared packages and plugin registry

```mermaid
graph LR
ELT["english_listening tests"] --> ELU["english_listening utils/services"]
FCT["flashcards tests"] --> FCU["flashcards utils"]
SAT["shared_auth tests"] --> SA["shared_auth"]
SBT["shared_db tests"] --> SD["shared_db"]
SUT["shared_ui tests"] --> SU["shared_ui"]
WT["shell widget tests"] --> SH["shell app"]
SH --> SVR["server main.py"]
SH --> REG["plugin registry"]
REG --> PLUGINS["Three Plugins"]
```

**Diagram sources**
- [async_guard_test.dart:1-60](file://platform/plugins/english_listening/test/async_guard_test.dart#L1-L60)
- [scoring_test.dart:1-101](file://platform/plugins/english_listening/test/scoring_test.dart#L1-L101)
- [subtitle_parser_test.dart:1-242](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L1-L242)
- [memorization_scorer_test.dart:1-226](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L1-L226)
- [sm2_test.dart:1-191](file://platform/plugins/flashcards/test/sm2_test.dart#L1-L191)
- [shared_auth_test.dart:1-10](file://platform/shared/shared_auth/test/shared_auth_test.dart#L1-L10)
- [shared_db_test.dart:1-18](file://platform/shared/shared_db/test/shared_db_test.dart#L1-L18)
- [shared_ui_test.dart:1-11](file://platform/shared/shared_ui/test/shared_ui_test.dart#L1-L11)
- [widget_test.dart:1-21](file://platform/shell/test/widget_test.dart#L1-L21)
- [registry.dart:1-10](file://platform/shell/lib/registry.dart#L1-L10)
- [main.py:16-37](file://platform/server/main.py#L16-L37)

**Section sources**
- [main.py:1-42](file://platform/server/main.py#L1-L42)

## Performance Considerations
- Subtitle parsing must handle malformed inputs efficiently; tests assert graceful skipping and empty results
- Memorization scorer includes large dataset tests to ensure no errors when evaluating many cues
- Scoring normalization and accuracy calculations are deterministic and fast; tests cover edge cases like empty strings and punctuation-only inputs
- SM-2 algorithm tests include full progression scenarios to validate correctness over multiple iterations
- Shared package tests use lazy initialization patterns to avoid unnecessary IO operations during testing
- Widget tests use efficient assertions that scale with plugin count rather than hard-coded values

## Troubleshooting Guide
Common issues and debugging techniques:
- Subtitle parsing failures:
  - Verify format routing (.srt/.vtt) and fallback behavior
  - Inspect HTML entity decoding and tag stripping
  - Confirm malformed time entries are skipped without breaking the pipeline
- Scoring discrepancies:
  - Normalize inputs consistently; check punctuation and spacing rules
  - Validate character diff statuses for accurate visual feedback
- Memorization scoring anomalies:
  - Ensure CEFR tokens and collocations are attached before scoring
  - Confirm score clamping to 1–10 range
- SM-2 scheduling errors:
  - Check rating transitions and ease factor bounds
  - Validate next review date calculations
- Async guard exceptions:
  - Ensure onError callbacks capture meaningful error messages
  - Confirm null returns on failure paths
- Shared package compatibility issues:
  - Verify ApiConfig initialization and backend URL configuration
  - Check database schema version compatibility and table registration
  - Validate theme color constants and platform color consistency
- Widget rendering issues:
  - Use tester.pumpWidget and find.byType to assert presence
  - Isolate widget initialization dependencies
  - **Enhanced**: Verify plugin registry length matches expected card count
  - Ensure AuthService initialization completes before widget rendering

**Section sources**
- [subtitle_parser_test.dart:57-77](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L57-L77)
- [scoring_test.dart:31-34](file://platform/plugins/english_listening/test/scoring_test.dart#L31-L34)
- [memorization_scorer_test.dart:86-106](file://platform/plugins/english_listening/test/memorization_scorer_test.dart#L86-L106)
- [sm2_test.dart:105-125](file://platform/plugins/flashcards/test/sm2_test.dart#L105-L125)
- [async_guard_test.dart:13-37](file://platform/plugins/english_listening/test/async_guard_test.dart#L13-L37)
- [shared_auth_test.dart:5-10](file://platform/shared/shared_auth/test/shared_auth_test.dart#L5-L10)
- [shared_db_test.dart:6-18](file://platform/shared/shared_db/test/shared_db_test.dart#L6-L18)
- [shared_ui_test.dart:6-11](file://platform/shared/shared_ui/test/shared_ui_test.dart#L6-L11)
- [widget_test.dart:9-21](file://platform/shell/test/widget_test.dart#L9-L21)

## Conclusion
Pixel Listen's testing strategy combines comprehensive unit tests for parsing, scoring, and scheduling logic with enhanced widget tests for UI rendering and shared package validation. The updated test suite now includes compatibility checks for shared packages (shared_auth, shared_db, shared_ui) and validates three-plugin homepage functionality. While backend integration tests are not yet present, the existing tests establish strong foundations for reliability and correctness. Future work should add integration tests for API endpoints, database operations, and external AI services, along with coverage reporting and CI automation to maintain quality as the system evolves.

## Appendices

### Integration Testing Patterns
Recommended patterns for future implementation:
- API endpoints:
  - Use FastAPI TestClient to send requests and assert responses
  - Validate auth flows, token refresh, and error codes
- Database operations:
  - Use in-memory SQLite or temporary WAL files per test
  - Seed fixtures and assert CRUD outcomes
- External service integrations:
  - Mock AI transcription and translation services via HTTP mocks or dependency injection
  - Assert retries, timeouts, and error propagation

### Mocking Strategies
- External AI services:
  - Replace HTTP clients with test doubles returning controlled payloads
  - Simulate rate limits and network failures
- File system operations:
  - Use in-memory filesystem or stubbed providers for media imports
- Authentication:
  - Inject mock JWT validators and user stores
- Shared package mocking:
  - Mock SharedPreferences for backend URL configuration
  - Use LazyDatabase pattern for schema validation without IO
  - Provide mock theme configurations for UI testing

### Test Data Management
- Fixture creation:
  - Define reusable SRT/VTT/ASS samples for parsing tests
  - Generate synthetic cues with CEFR tokens and collocations for scoring tests
  - Create mock plugin registries for widget testing
- Environment setup:
  - Configure test-specific settings (e.g., secret keys, database URLs)
  - Ensure assets like vocabulary JSON are available for CEFR detection
  - Initialize shared package configurations for compatibility testing

### Code Coverage Requirements
- Target high coverage for critical logic:
  - Subtitle parsing: >90%
  - Scoring utilities: >95%
  - Memorization scoring: >90%
  - SM-2 algorithm: >95%
  - Shared packages: >85%
  - Widget tests: >80%
- Track coverage in CI and enforce thresholds

### Continuous Integration Testing
- Run Flutter tests across platforms (web, desktop)
- Execute Python backend tests with pytest
- Aggregate coverage reports and fail builds below thresholds
- Cache dependencies to speed up runs
- Validate shared package compatibility across all test suites
- Ensure widget tests pass with all registered plugins