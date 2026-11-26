# Card Management Interface

<cite>
**Referenced Files in This Document**
- [plugin.dart](file://platform/plugins/flashcards/lib/plugin.dart)
- [review_screen.dart](file://platform/plugins/flashcards/lib/screens/review_screen.dart)
- [flashcard_list_screen.dart](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart)
- [stats_screen.dart](file://platform/plugins/flashcards/lib/screens/stats_screen.dart)
- [anki_import_screen.dart](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart)
- [flashcard_service.dart](file://platform/plugins/flashcards/lib/services/flashcard_service.dart)
- [flashcards_api_service.dart](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart)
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
This document explains the flashcard management user interface components, focusing on:
- Card creation workflow (text input, audio attachment, categorization)
- Card editing interface (rich text support, media embedding, metadata management)
- Card browsing and filtering (search by tags, sorting, category organization)
- Card deletion and bulk operations
- Responsive design patterns across screen sizes and platforms
- Customizing card appearance, themes, and layout configurations
- Accessibility features and keyboard navigation support

The implementation is a Flutter plugin with screens for review, list management, statistics, and import flows, backed by local database services and optional server synchronization.

## Project Structure
The flashcards plugin exposes a home screen that hosts three tabs: Review, Manage, and Stats. The Manage tab provides list browsing, filtering, editing, deletion, and import capabilities.

```mermaid
graph TB
Home["FlashcardsHomeScreen<br/>Tab host"] --> Review["ReviewScreen<br/>SRS review flow"]
Home --> List["FlashcardListScreen<br/>Browse/Edit/Delete/Import"]
Home --> Stats["StatsScreen<br/>Statistics & insights"]
List --> Import["AnkiImportScreen<br/>Import .apkg / CSV"]
Review --> Service["FlashcardService<br/>Local DB + SRS"]
List --> Service
Service --> API["FlashcardsApiService<br/>Server sync"]
```

**Diagram sources**
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [plugin.dart:31-78](file://platform/plugins/flashcards/lib/plugin.dart#L31-L78)
- [review_screen.dart:21-502](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L21-L502)
- [flashcard_list_screen.dart:10-593](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L10-L593)
- [stats_screen.dart:92-317](file://platform/plugins/flashcards/lib/screens/stats_screen.dart#L92-L317)
- [anki_import_screen.dart:10-428](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L10-L428)
- [flashcard_service.dart:8-202](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L202)
- [flashcards_api_service.dart:3-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L3-L112)

**Section sources**
- [plugin.dart:8-78](file://platform/plugins/flashcards/lib/plugin.dart#L8-L78)

## Core Components
- FlashcardsPlugin and FlashcardsHomeScreen: Entry point and tabbed shell hosting Review, Manage, and Stats.
- ReviewScreen: SRS-driven review flow with flip-to-reveal, rating buttons, progress indicator, and persistence via SM2 algorithm.
- FlashcardListScreen: Browse cards, filter by tags, sort by created time/next review/source, view details, edit fields, delete, and import from Anki or favorites.
- StatsScreen: Aggregates total cards, due count, today reviews, streak, hardest cards, and last 7 days bar chart.
- AnkiImportScreen: File picker for .apkg and CSV, preview mapping, and confirmation to import.
- FlashcardService: Local data access, create/update/delete, SRS record, and optional server sync.
- FlashcardsApiService: HTTP client wrappers for server endpoints.

Key responsibilities:
- UI orchestration and state presentation
- Data fetching and display
- User actions mapped to service calls
- Error handling and user feedback

**Section sources**
- [plugin.dart:8-78](file://platform/plugins/flashcards/lib/plugin.dart#L8-L78)
- [review_screen.dart:21-502](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L21-L502)
- [flashcard_list_screen.dart:10-593](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L10-L593)
- [stats_screen.dart:92-317](file://platform/plugins/flashcards/lib/screens/stats_screen.dart#L92-L317)
- [anki_import_screen.dart:10-428](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L10-L428)
- [flashcard_service.dart:8-202](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L202)
- [flashcards_api_service.dart:3-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L3-L112)

## Architecture Overview
The UI layer composes screens that read data from Riverpod providers and interact with FlashcardService. Optional server sync is handled through FlashcardsApiService when authenticated.

```mermaid
sequenceDiagram
participant User as "User"
participant UI as "ReviewScreen"
participant Provider as "dueCardsProvider"
participant Service as "FlashcardService"
participant DB as "Local Database"
participant API as "FlashcardsApiService"
User->>UI : Open Review
UI->>Provider : Watch due cards
Provider->>DB : Query due cards
DB-->>Provider : Due cards list
Provider-->>UI : Cards stream
User->>UI : Tap card to flip
UI->>UI : Toggle front/back
User->>UI : Rate card (e.g., Good)
UI->>Service : Record review + update SRS
Service->>DB : Insert review + update card
Service->>API : Async record review (optional)
UI->>UI : Advance to next card
```

**Diagram sources**
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)
- [flashcard_service.dart:158-185](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L158-L185)
- [flashcards_api_service.dart:90-102](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L90-L102)

## Detailed Component Analysis

### Card Creation Workflow
Capabilities:
- Text input for front and back content
- Optional hint, meaning, original text
- Audio attachment via media file path and timestamp
- Categorization via tags and source title
- AI-generated flag for auto-created cards

Implementation highlights:
- FlashcardService.createCard accepts all fields and persists locally; if logged in, it also posts to the server asynchronously.
- From Favorites generation builds cloze-style fronts using context and target word.

```mermaid
flowchart TD
Start(["Create Card"]) --> InputText["Input front/back text<br/>Optional: hint, meaning, original"]
InputText --> MediaAttach{"Attach audio?"}
MediaAttach --> |Yes| SetMedia["Set mediaFilePath/mediaTime/cueId"]
MediaAttach --> |No| SkipMedia["Skip media"]
SetMedia --> Categorize["Set tags and sourceTitle"]
SkipMedia --> Categorize
Categorize --> Persist["Persist locally via FlashcardService"]
Persist --> SyncCheck{"User logged in?"}
SyncCheck --> |Yes| ServerPost["Async POST to server"]
SyncCheck --> |No| Done["Done"]
ServerPost --> Done
```

**Diagram sources**
- [flashcard_service.dart:86-156](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L86-L156)
- [flashcard_list_screen.dart:492-558](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L492-L558)

**Section sources**
- [flashcard_service.dart:86-156](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L86-L156)
- [flashcard_list_screen.dart:492-558](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L492-L558)

### Card Editing Interface
Features:
- Edit dialog with fields for front text, answer, meaning, hint, and original text
- Validation and trimming before save
- Update operation updates only provided fields and timestamps
- Detail modal shows parsed examples and metadata

Notes on rich text and media:
- Rich text editing is not implemented; inputs are plain text fields.
- Media embedding is supported at the data model level (mediaFilePath, mediaTime, cueId), but the current edit dialog does not expose media controls.

```mermaid
classDiagram
class FlashcardListScreen {
+_showEditDialog(card)
+_updateCard(id, fields)
+_showCardDetail(card)
}
class FlashcardService {
+createCard(...)
+deleteCard(id)
}
class FlashcardData {
+id
+frontText
+backAnswer
+frontHint
+backMeaning
+backOriginal
+mediaFilePath
+mediaTime
+cueId
+sourceTitle
+tags
}
FlashcardListScreen --> FlashcardService : "updates/deletes"
FlashcardListScreen --> FlashcardData : "displays/edits"
```

**Diagram sources**
- [flashcard_list_screen.dart:305-405](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L305-L405)
- [flashcard_service.dart:86-156](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L86-L156)
- [flashcard_service.dart:204-267](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L204-L267)

**Section sources**
- [flashcard_list_screen.dart:224-405](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L224-L405)

### Card Browsing and Filtering
Capabilities:
- Sort by created_at, next_review, or source
- Filter by tags substring
- Empty state guidance
- Tag chips and review info per card

Search functionality:
- Tag-based filtering via TextField; no full-text search across fields is implemented.

Category organization:
- Tags stored as string; displayed as chip.
- Source title shown in detail and used for sorting.

```mermaid
flowchart TD
A["Open FlashcardListScreen"] --> B["Load cards via provider"]
B --> C{"Sort selected?"}
C --> |created_at| D["Sort by createdAt desc"]
C --> |next_review| E["Sort by nextReviewAt asc"]
C --> |source| F["Sort by sourceTitle"]
D --> G["Apply tag filter"]
E --> G
F --> G
G --> H["Render ListView with tiles"]
```

**Diagram sources**
- [flashcard_list_screen.dart:17-67](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L17-L67)
- [flashcard_list_screen.dart:69-108](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L69-L108)
- [flashcard_list_screen.dart:576-593](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L576-L593)

**Section sources**
- [flashcard_list_screen.dart:17-108](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L17-L108)
- [flashcard_list_screen.dart:576-593](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L576-L593)

### Card Deletion and Bulk Operations
Deletion:
- Per-card delete with confirmation dialog
- Deletes card and associated reviews locally; optionally deletes on server if logged in

Bulk operations:
- Generate cards from favorites in batch
- Import from Anki or CSV in batch

```mermaid
sequenceDiagram
participant User as "User"
participant List as "FlashcardListScreen"
participant DB as "Local Database"
participant API as "FlashcardsApiService"
User->>List : Tap delete icon
List->>List : Show confirmation dialog
alt Confirmed
List->>DB : Delete card + reviews
List->>API : Async delete (if logged in)
List->>List : Invalidate list provider
else Cancelled
List->>List : Do nothing
end
```

**Diagram sources**
- [flashcard_list_screen.dart:201-222](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L201-L222)
- [flashcard_service.dart:187-196](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L187-L196)
- [flashcards_api_service.dart:104-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L104-L112)

**Section sources**
- [flashcard_list_screen.dart:201-222](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L201-L222)
- [flashcard_list_screen.dart:492-558](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L492-L558)
- [flashcard_service.dart:187-196](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L187-L196)

### Import Flow (Anki and CSV)
- Anki import: pick .apkg, send to backend, show preview, confirm import
- CSV import: pick file, parse headers and rows, map to front/back/tags, confirm import

```mermaid
sequenceDiagram
participant User as "User"
participant Import as "AnkiImportScreen"
participant Backend as "Server Import API"
User->>Import : Pick .apkg or CSV
Import->>Backend : Upload file / parse preview
Backend-->>Import : Preview data
Import->>User : Show preview and counts
User->>Import : Confirm import
Import->>Backend : Submit cards
Backend-->>Import : Success response
Import->>User : Show imported count
```

**Diagram sources**
- [anki_import_screen.dart:24-83](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L24-L83)
- [anki_import_screen.dart:85-153](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L85-L153)
- [anki_import_screen.dart:175-209](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L175-L209)

**Section sources**
- [anki_import_screen.dart:24-209](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L24-L209)

### Review Screen and SRS Integration
- Displays due cards ordered by next review time
- Flip animation between front and back
- Rating buttons compute new interval/ease via SM2
- Persists review and updates card scheduling
- Schedules daily review notifications

```mermaid
flowchart TD
Load["Load due cards"] --> Show["Show card front"]
Show --> Flip{"Tap to flip?"}
Flip --> |Yes| Back["Show back with answer/examples"]
Flip --> |No| Wait["Wait for action"]
Back --> Rate["Select rating"]
Rate --> Compute["Compute SM2 result"]
Compute --> Save["Save review + update card"]
Save --> Next["Advance to next card"]
```

**Diagram sources**
- [review_screen.dart:12-19](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L12-L19)
- [review_screen.dart:198-336](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L198-L336)
- [review_screen.dart:448-496](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L448-L496)

**Section sources**
- [review_screen.dart:21-502](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L21-L502)

### Statistics Screen
- Shows overview cards: total, due, today reviews, streak
- Bar chart for last 7 days
- Hardest cards sorted by ease factor

**Section sources**
- [stats_screen.dart:6-47](file://platform/plugins/flashcards/lib/screens/stats_screen.dart#L6-L47)
- [stats_screen.dart:92-317](file://platform/plugins/flashcards/lib/screens/stats_screen.dart#L92-L317)

## Dependency Analysis
High-level dependencies among components:

```mermaid
graph LR
Plugin["plugin.dart"] --> Review["review_screen.dart"]
Plugin --> List["flashcard_list_screen.dart"]
Plugin --> Stats["stats_screen.dart"]
List --> Import["anki_import_screen.dart"]
Review --> Service["flashcard_service.dart"]
List --> Service
Service --> API["flashcards_api_service.dart"]
```

**Diagram sources**
- [plugin.dart:8-29](file://platform/plugins/flashcards/lib/plugin.dart#L8-L29)
- [review_screen.dart:21-502](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L21-L502)
- [flashcard_list_screen.dart:10-593](file://platform/plugins/flashcards/lib/screens/flashcard_list_screen.dart#L10-L593)
- [stats_screen.dart:92-317](file://platform/plugins/flashcards/lib/screens/stats_screen.dart#L92-L317)
- [anki_import_screen.dart:10-428](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L10-L428)
- [flashcard_service.dart:8-202](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L202)
- [flashcards_api_service.dart:3-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L3-L112)

**Section sources**
- [plugin.dart:8-78](file://platform/plugins/flashcards/lib/plugin.dart#L8-L78)
- [flashcard_service.dart:8-202](file://platform/plugins/flashcards/lib/services/flashcard_service.dart#L8-L202)
- [flashcards_api_service.dart:3-112](file://platform/plugins/flashcards/lib/services/flashcards_api_service.dart#L3-L112)

## Performance Considerations
- Use Riverpod providers to avoid unnecessary rebuilds and to cache async data.
- Keep list rendering efficient by limiting visible items and avoiding heavy computations in item builders.
- For large imports, consider batching server requests and showing progress indicators.
- Avoid synchronous file reads on main thread; use async APIs where available.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- No due cards: Refresh the due cards provider or navigate to Manage to add/import cards.
- Import failures: Check network connectivity and backend availability; verify file format (.apkg or CSV).
- Update/save errors: Ensure required fields are non-empty; check error messages in snackbars.
- Streak calculation: Requires at least one review today; otherwise streak resets to zero.

**Section sources**
- [review_screen.dart:61-85](file://platform/plugins/flashcards/lib/screens/review_screen.dart#L61-L85)
- [anki_import_screen.dart:70-83](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L70-L83)
- [anki_import_screen.dart:197-209](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L197-L209)
- [stats_screen.dart:49-72](file://platform/plugins/flashcards/lib/screens/stats_screen.dart#L49-L72)

## Conclusion
The flashcard management interface provides a complete set of tools for creating, organizing, reviewing, and importing flashcards. It integrates an SRS review flow, robust list management with filtering and sorting, and statistics for tracking progress. While rich text editing is not yet exposed in the UI, the data model supports media attachments and categorization. The architecture cleanly separates UI, service, and API layers, enabling future enhancements such as advanced search, richer editors, and more sophisticated bulk operations.

[No sources needed since this section summarizes without analyzing specific files]