# Anki Export Integration

<cite>
**Referenced Files in This Document**
- [anki_import.py](file://platform/server/routers/anki_import.py)
- [anki_parser.py](file://platform/server/services/anki_parser.py)
- [flashcards.py](file://platform/server/routers/flashcards.py)
- [database.py](file://platform/server/database.py)
- [anki_import_screen.dart](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart)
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
This document explains the Anki integration within Pixel-Listen, focusing on importing existing Anki decks and mapping them into Pixel-Listen’s internal flashcard model. It also clarifies what is currently implemented versus not yet implemented:
- Implemented: Importing Anki .apkg files and CSV/TSV/TXT files; previewing content; basic field mapping; tag handling; import logging.
- Not implemented (in this codebase): Exporting Pixel-Listen flashcards to Anki or syncing with external Anki collections.

The goal is to help users understand how data flows from Anki into Pixel-Listen, how fields are mapped, how media references are handled, and how errors are reported.

## Project Structure
The Anki integration spans server-side FastAPI routers, a parser service, database models, and a Flutter UI for file selection and confirmation.

```mermaid
graph TB
subgraph "Flutter Plugin"
A["AnkiImportScreen<br/>File picker and preview"]
end
subgraph "FastAPI Server"
B["anki_import router<br/>/api/flashcards/import/*"]
C["anki_parser service<br/>parse_apkg, parse_csv_content, map_csv_to_cards"]
D["flashcards router<br/>CRUD and review"]
E["database models<br/>Flashcard, AnkiImportLog"]
end
A --> B
B --> C
B --> E
D --> E
```

**Diagram sources**
- [anki_import_screen.dart:24-83](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L24-L83)
- [anki_import.py:32-72](file://platform/server/routers/anki_import.py#L32-L72)
- [anki_parser.py:8-84](file://platform/server/services/anki_parser.py#L8-L84)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)
- [database.py:62-84](file://platform/server/database.py#L62-L84)
- [database.py:154-166](file://platform/server/database.py#L154-L166)

**Section sources**
- [anki_import.py:1-159](file://platform/server/routers/anki_import.py#L1-L159)
- [anki_parser.py:1-132](file://platform/server/services/anki_parser.py#L1-L132)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [database.py:1-176](file://platform/server/database.py#L1-L176)
- [anki_import_screen.dart:1-428](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L1-L428)

## Core Components
- Anki Import Router: Accepts .apkg uploads, validates size and format, previews deck metadata and sample cards, and records import history.
- Anki Parser Service: Reads .apkg as a zip, inspects collection.anki2 SQLite schema, extracts note previews, detects unsupported versions, and lists media filenames. Also parses CSV/TSV/TXT and maps columns to internal card fields.
- Flashcards Router: Provides CRUD operations and review logic for Pixel-Listen flashcards.
- Database Models: Defines Flashcard and AnkiImportLog schemas used by import and review workflows.
- Flutter Import Screen: Lets users pick .apkg or CSV/TSV/TXT files, show previews, and confirm imports.

Key responsibilities:
- Data validation and error reporting at API boundaries.
- Safe parsing of Anki packages without requiring Anki binaries.
- Mapping Anki fields to Pixel-Listen fields.
- Logging import outcomes for auditability.

**Section sources**
- [anki_import.py:32-72](file://platform/server/routers/anki_import.py#L32-L72)
- [anki_parser.py:8-84](file://platform/server/services/anki_parser.py#L8-L84)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)
- [database.py:62-84](file://platform/server/database.py#L62-L84)
- [database.py:154-166](file://platform/server/database.py#L154-L166)
- [anki_import_screen.dart:24-83](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L24-L83)

## Architecture Overview
The import flow is client-driven: the Flutter app selects a file, sends it to the server, which parses and returns a preview. For CSV, the client builds a list of cards and posts them for import. The server persists cards and logs results.

```mermaid
sequenceDiagram
participant UI as "AnkiImportScreen"
participant API as "anki_import router"
participant Parser as "anki_parser service"
participant DB as "database models"
UI->>API : POST /api/flashcards/import/anki (.apkg)
API->>Parser : parse_apkg(file_bytes)
Parser-->>API : {deck_name, total_cards, preview, media_files, errors}
API-->>UI : AnkiImportPreview
UI->>API : POST /api/flashcards/import/csv ({cards})
API->>DB : Insert Flashcard rows
API->>DB : Insert AnkiImportLog
API-->>UI : ImportResult
```

**Diagram sources**
- [anki_import_screen.dart:53-76](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L53-L76)
- [anki_import.py:32-63](file://platform/server/routers/anki_import.py#L32-L63)
- [anki_parser.py:8-84](file://platform/server/services/anki_parser.py#L8-L84)
- [anki_import.py:75-130](file://platform/server/routers/anki_import.py#L75-L130)
- [database.py:62-84](file://platform/server/database.py#L62-L84)
- [database.py:154-166](file://platform/server/database.py#L154-L166)

## Detailed Component Analysis

### Anki Import Router (/api/flashcards/import)
Responsibilities:
- Validate .apkg extension and size limit (200MB).
- Parse .apkg via the parser service and return a preview.
- Provide a placeholder confirm endpoint for .apkg.
- Accept CSV/TSV/TXT card payloads, map to Flashcard entities, persist, and log results.
- Return import history per user.

Error handling:
- Reject non-.apkg files.
- Enforce maximum file size.
- Surface parser errors (e.g., unsupported Anki version, invalid zip).
- Track per-row exceptions during CSV import and summarize in logs.

Field mapping for CSV import:
- front_text ← column containing “front”, “word”, or “question”.
- back_answer ← column containing “back”, “answer”, or “meaning”.
- tags ← optional column containing “tag”.

Data persistence:
- Flashcard entity fields include front/back text, hints, meanings, original text, media references, cue_id, source_title, tags, and AI flags.
- AnkiImportLog tracks file name, source type, deck name, counts, and errors.

```mermaid
flowchart TD
Start(["POST /csv"]) --> Iterate["Iterate request.cards"]
Iterate --> Validate{"front_text and back_answer present?"}
Validate --> |No| Skip["Skip row"]
Validate --> |Yes| BuildCard["Build Flashcard object"]
BuildCard --> Persist["Add to session"]
Persist --> Next["Next row"]
Skip --> Next
Next --> Done{"All rows processed?"}
Done --> |No| Iterate
Done --> |Yes| Log["Create AnkiImportLog"]
Log --> Commit["Commit transaction"]
Commit --> Return["Return ImportResult"]
```

**Diagram sources**
- [anki_import.py:75-130](file://platform/server/routers/anki_import.py#L75-L130)
- [database.py:62-84](file://platform/server/database.py#L62-L84)
- [database.py:154-166](file://platform/server/database.py#L154-L166)

**Section sources**
- [anki_import.py:32-72](file://platform/server/routers/anki_import.py#L32-L72)
- [anki_import.py:75-130](file://platform/server/routers/anki_import.py#L75-L130)
- [anki_import.py:133-159](file://platform/server/routers/anki_import.py#L133-L159)
- [database.py:62-84](file://platform/server/database.py#L62-L84)
- [database.py:154-166](file://platform/server/database.py#L154-L166)

### Anki Parser Service
Responsibilities:
- parse_apkg:
  - Validates package structure (requires collection.anki2).
  - Lists media files inside the archive.
  - Loads collection.anki2 into an in-memory SQLite connection.
  - Checks for col table to detect supported Anki versions (2.1+).
  - Extracts deck name from col table.
  - Reads notes (id, guid, mid, flds, tags), computes total count, and builds a preview of up to 10 notes.
  - Infers note type (“Basic” vs “Cloze”) based on presence of cloze markers.
  - Returns structured result including errors.
- parse_csv_content:
  - Auto-detects CSV dialect; falls back to tab or comma delimiter.
  - Normalizes keys and trims values.
- map_csv_to_cards:
  - Maps arbitrary CSV columns to internal card fields.
  - Supports Cloze-style placeholders in front text and extracts answers accordingly.

Error handling:
- Invalid zip → error message.
- Unsupported Anki version → explicit error guidance.
- General exceptions → captured and returned in errors list.

```mermaid
flowchart TD
Start(["parse_apkg(file_bytes)"]) --> ZipOpen["Open zip in memory"]
ZipOpen --> CheckCol{"Has 'collection.anki2'?"}
CheckCol --> |No| ErrInvalid["Append error and return"]
CheckCol --> |Yes| ListMedia["List media files"]
ListMedia --> LoadDB["Load collection.anki2 bytes"]
LoadDB --> Connect["Connect to in-memory SQLite"]
Connect --> CheckSchema{"col table exists?"}
CheckSchema --> |No| ErrVersion["Append unsupported version error"]
CheckSchema --> |Yes| ReadDeck["Read deck name from col"]
ReadDeck --> ReadNotes["Read notes (limit 200)"]
ReadNotes --> Preview["Build preview (limit 10)"]
Preview --> Close["Close DB and return result"]
```

**Diagram sources**
- [anki_parser.py:8-84](file://platform/server/services/anki_parser.py#L8-L84)

**Section sources**
- [anki_parser.py:8-84](file://platform/server/services/anki_parser.py#L8-L84)
- [anki_parser.py:87-104](file://platform/server/services/anki_parser.py#L87-L104)
- [anki_parser.py:107-132](file://platform/server/services/anki_parser.py#L107-L132)

### Flutter Import Screen
Responsibilities:
- Allow users to select .apkg or CSV/TSV/TXT files.
- Send .apkg to server and display preview (deck name, total cards, sample cards, media file list).
- For CSV, parse headers locally, build a preview, and allow confirmation.
- On success, show imported count and exit.

Client-side CSV mapping:
- Heuristically matches headers to front/back/tags columns using substring matching.
- Builds a JSON payload conforming to the server’s expected shape.

```mermaid
sequenceDiagram
participant User as "User"
participant UI as "AnkiImportScreen"
participant API as "anki_import router"
User->>UI : Pick .apkg or CSV
UI->>API : POST /api/flashcards/import/anki or /csv
API-->>UI : Preview or ImportResult
UI-->>User : Show preview/success/error
```

**Diagram sources**
- [anki_import_screen.dart:24-83](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L24-L83)
- [anki_import_screen.dart:85-153](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L85-L153)
- [anki_import_screen.dart:175-209](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L175-L209)
- [anki_import_screen.dart:211-237](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L211-L237)

**Section sources**
- [anki_import_screen.dart:24-83](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L24-L83)
- [anki_import_screen.dart:85-153](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L85-L153)
- [anki_import_screen.dart:175-209](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L175-L209)
- [anki_import_screen.dart:211-237](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L211-L237)

### Data Model Relationships
Pixel-Listen stores flashcards and import logs with well-defined schemas.

```mermaid
classDiagram
class Flashcard {
+string id
+string user_id
+text front_text
+text front_hint
+text back_answer
+text back_meaning
+text back_original
+text media_file_path
+string media_file_id
+float media_time
+string cue_id
+text source_title
+text tags
+int review_count
+datetime next_review_at
+float ease_factor
+float interval
+bool ai_generated
+datetime created_at
+datetime updated_at
}
class AnkiImportLog {
+string id
+string user_id
+string file_name
+string source_type
+string deck_name
+int total_cards
+int imported_count
+int skipped_count
+text errors
+datetime imported_at
}
```

**Diagram sources**
- [database.py:62-84](file://platform/server/database.py#L62-L84)
- [database.py:154-166](file://platform/server/database.py#L154-L166)

**Section sources**
- [database.py:62-84](file://platform/server/database.py#L62-L84)
- [database.py:154-166](file://platform/server/database.py#L154-L166)

## Dependency Analysis
High-level dependencies among components:

```mermaid
graph LR
UI["anki_import_screen.dart"] --> R1["routers/anki_import.py"]
R1 --> S1["services/anki_parser.py"]
R1 --> M1["database.py (Flashcard, AnkiImportLog)"]
R2["routers/flashcards.py"] --> M1
```

- The Flutter screen depends on the import router endpoints.
- The import router depends on the parser service and database models.
- The flashcards router shares the same database models but is independent of the import flow.

Potential coupling points:
- Field names and structures between client and server must remain consistent for CSV import.
- Parser output shape must match the router’s expectations for preview responses.

**Diagram sources**
- [anki_import_screen.dart:53-76](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L53-L76)
- [anki_import.py:1-159](file://platform/server/routers/anki_import.py#L1-L159)
- [anki_parser.py:1-132](file://platform/server/services/anki_parser.py#L1-L132)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [database.py:1-176](file://platform/server/database.py#L1-L176)

**Section sources**
- [anki_import.py:1-159](file://platform/server/routers/anki_import.py#L1-L159)
- [anki_parser.py:1-132](file://platform/server/services/anki_parser.py#L1-L132)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [database.py:1-176](file://platform/server/database.py#L1-L176)
- [anki_import_screen.dart:1-428](file://platform/plugins/flashcards/lib/screens/anki_import_screen.dart#L1-L428)

## Performance Considerations
- File size limit: The server enforces a 200MB cap for .apkg uploads to prevent resource exhaustion.
- In-memory parsing: The parser loads the entire .apkg into memory and opens an in-memory SQLite database for quick inspection.
- Preview limits: Only a subset of notes is read for preview to reduce overhead.
- Batch insert: CSV import iterates over rows and adds them to the session; consider batching commits for very large imports.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Invalid .apkg file:
  - Cause: Missing collection.anki2 or corrupted zip.
  - Action: Re-export from Anki 2.1+ and ensure the file is not truncated.
- Unsupported Anki version:
  - Cause: Older Anki export format lacking required tables.
  - Action: Update Anki and re-export the deck.
- Large files:
  - Cause: Exceeds 200MB limit.
  - Action: Split decks or remove unnecessary media before exporting.
- CSV parsing failures:
  - Cause: Unexpected delimiters or missing required columns.
  - Action: Ensure headers contain recognizable front/back columns; use commas or tabs consistently.
- Partial imports:
  - Cause: Rows with missing front_text or back_answer are skipped.
  - Action: Clean the dataset and retry; check import history for error summaries.

Where these checks occur:
- .apkg validation and size enforcement.
- Parser error aggregation for invalid zip and unsupported versions.
- CSV row validation and exception capture.
- Import history retrieval for auditing.

**Section sources**
- [anki_import.py:32-63](file://platform/server/routers/anki_import.py#L32-L63)
- [anki_parser.py:17-84](file://platform/server/services/anki_parser.py#L17-L84)
- [anki_import.py:75-130](file://platform/server/routers/anki_import.py#L75-L130)
- [anki_import.py:133-159](file://platform/server/routers/anki_import.py#L133-L159)

## Conclusion
Pixel-Listen currently supports importing Anki decks (.apkg) and CSV/TSV/TXT files into its internal flashcard system. The implementation includes robust validation, preview generation, field mapping, and import logging. There is no export or two-way sync with external Anki collections in this codebase. To extend functionality, you can add:
- An export endpoint that serializes Pixel-Listen flashcards into Anki-compatible formats.
- Media handling to attach referenced media files when exporting.
- Conflict resolution strategies for syncing with existing Anki collections.
- Enhanced field mapping configuration for advanced use cases.

[No sources needed since this section summarizes without analyzing specific files]