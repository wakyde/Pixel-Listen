# Media Import System

<cite>
**Referenced Files in This Document**
- [import_screen.dart](file://platform/plugins/english_listening/lib/screens/import_screen.dart)
- [video_import_service.dart](file://platform/plugins/english_listening/lib/services/video_import_service.dart)
- [media_scanner.dart](file://platform/plugins/english_listening/lib/services/media_scanner.dart)
- [file_picker_service_web.dart](file://platform/plugins/english_listening/lib/services/file_picker_service_web.dart)
- [file_picker_service.dart](file://platform/plugins/english_listening/lib/services/file_picker_service.dart)
- [video.py](file://platform/server/routers/video.py)
- [songs.py](file://platform/server/routers/songs.py)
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
This document explains the media import system that enables users to import local and online video/audio content, with support for MP4, MKV, and MP3 formats. It covers:
- Drag-and-drop and file picker integration (including Flutter web file input)
- Automatic format detection and validation
- Metadata extraction via server-side tools
- Server-side processing pipeline for downloading, transcoding, and subtitle handling
- Progress tracking during download and conversion
- Programmatic import examples and error handling
- Performance considerations for large files and memory management

## Project Structure
The media import system spans a Flutter plugin UI layer and a Python FastAPI backend:
- Flutter side:
  - Import screen orchestrates picking, scanning, and playback navigation
  - File picker service abstracts platform-specific file selection
  - Media scanner detects episodes and subtitles within folders
  - Video import service communicates with the backend API
- Backend side:
  - Video router handles URL parsing, downloading, progress streaming, and media streaming
  - Songs router provides audio search/streaming and caching utilities

```mermaid
graph TB
subgraph "Flutter Plugin"
A["ImportScreen<br/>UI orchestration"]
B["FilePickerService<br/>(web impl)"]
C["MediaScanner<br/>folder scan & subtitle matching"]
D["VideoImportService<br/>HTTP client"]
end
subgraph "Backend (FastAPI)"
E["/api/video/parse<br/>metadata extraction"]
F["/api/video/download<br/>async task"]
G["/api/video/progress/{id}/stream<br/>SSE progress"]
H["/api/video/files/{id}/stream<br/>video stream"]
I["/api/video/files/{id}/subtitle/{index}<br/>subtitle content"]
end
A --> B
A --> C
A --> D
D --> E
D --> F
D --> G
D --> H
D --> I
```

**Diagram sources**
- [import_screen.dart:31-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L31-L98)
- [file_picker_service_web.dart:12-57](file://platform/plugins/english_listening/lib/services/file_picker_service_web.dart#L12-L57)
- [media_scanner.dart:38-114](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L38-L114)
- [video_import_service.dart:18-105](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L18-L105)
- [video.py:104-213](file://platform/server/routers/video.py#L104-L213)

**Section sources**
- [import_screen.dart:1-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L1-L98)
- [video_import_service.dart:1-120](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L1-L120)
- [media_scanner.dart:1-185](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L1-L185)
- [file_picker_service_web.dart:1-105](file://platform/plugins/english_listening/lib/services/file_picker_service_web.dart#L1-L105)
- [video.py:1-260](file://platform/server/routers/video.py#L1-L260)

## Core Components
- ImportScreen: Entry point for user interactions; coordinates file picking, folder scanning, saving records, and navigating to the player. Also manages online URL parsing and downloads with progress updates.
- FilePickerService (web): Provides drag-and-drop or click-to-select behavior on web, reading files into memory and storing blobs for later playback.
- MediaScanner: Scans directories for supported media and subtitle files, matches subtitles to episodes, and sorts episodes naturally.
- VideoImportService: HTTP client wrapper for backend endpoints: parse, download, progress stream, subtitle retrieval, and media streaming.
- Backend video router: Validates URLs, extracts metadata using yt-dlp, starts background downloads, streams progress via SSE, and serves downloaded media/subtitles.

Key responsibilities:
- Format detection and validation: Supported extensions are enforced at both UI and server layers.
- Metadata extraction: Title, duration, platform, and subtitle availability are extracted server-side.
- Processing pipeline: Asynchronous download/transcode tasks with progress tracking and result storage.
- Subtitle handling: Downloaded subtitles are fetched and parsed; bilingual cues can be merged.

**Section sources**
- [import_screen.dart:31-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L31-L98)
- [file_picker_service_web.dart:12-57](file://platform/plugins/english_listening/lib/services/file_picker_service_web.dart#L12-L57)
- [media_scanner.dart:38-114](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L38-L114)
- [video_import_service.dart:18-105](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L18-L105)
- [video.py:68-133](file://platform/server/routers/video.py#L68-L133)

## Architecture Overview
End-to-end flow from user action to playable media:

```mermaid
sequenceDiagram
participant User as "User"
participant UI as "ImportScreen"
participant Picker as "FilePickerService (web)"
participant Scanner as "MediaScanner"
participant Client as "VideoImportService"
participant API as "FastAPI /api/video/*"
participant FS as "Server Filesystem"
User->>UI : Pick local file or paste URL
UI->>Picker : pickMedia()
Picker-->>UI : FilePickResult {path, name, bytes}
UI->>Scanner : scanFolder(path)
Scanner-->>UI : MediaFolder {episodes, subtitles}
UI->>Client : parseUrl(url) (optional)
Client->>API : POST /api/video/parse
API-->>Client : {platform, title, duration, has_subtitles}
UI->>Client : download(url)
Client->>API : POST /api/video/download
API-->>Client : {task_id}
Client->>API : GET /api/video/progress/{task_id}/stream
API-->>Client : SSE events {status, progress}
Client-->>UI : Stream updates -> UI shows progress
API->>FS : Write video + subtitles
UI->>Client : getSubtitleContent(file_id, index)
Client->>API : GET /api/video/files/{file_id}/subtitle/{index}
API-->>Client : {content, extension}
UI->>API : GET /api/video/files/{file_id}/stream
API-->>UI : Video stream
UI->>Player : Navigate with mediaPath + subtitles
```

**Diagram sources**
- [import_screen.dart:169-340](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L169-L340)
- [video_import_service.dart:18-119](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L18-L119)
- [video.py:104-260](file://platform/server/routers/video.py#L104-L260)

## Detailed Component Analysis

### ImportScreen (UI Orchestration)
Responsibilities:
- Trigger file picking and folder scanning
- Save local media records to the database
- Parse and download online videos, track progress, merge subtitles, and navigate to the player

Key behaviors:
- Local import: picks media, scans folder, saves record, navigates to player
- Online import: parses URL, starts download, subscribes to progress stream, merges bilingual subtitles when available, saves record, navigates to player

```mermaid
flowchart TD
Start(["Start"]) --> Pick["Pick media or paste URL"]
Pick --> |Local| Scan["Scan folder for episodes & subtitles"]
Pick --> |Online| Parse["Parse URL metadata"]
Parse --> Download["Start download task"]
Download --> Progress["Stream progress events"]
Progress --> Done{"Status done?"}
Done --> |Yes| Subs["Fetch subtitles & parse"]
Done --> |No| Progress
Subs --> Save["Save record to DB"]
Scan --> Save
Save --> Player["Navigate to player with mediaPath + subtitles"]
Player --> End(["End"])
```

**Diagram sources**
- [import_screen.dart:49-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L49-L98)
- [import_screen.dart:169-340](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L169-L340)

**Section sources**
- [import_screen.dart:31-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L31-L98)
- [import_screen.dart:169-340](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L169-L340)

### FilePickerService (Web Implementation)
Responsibilities:
- Provide drag-and-drop or click-to-select for media files
- Read file bytes and store blob URLs for playback
- Support subtitle file selection and parsing

Supported formats:
- Video/Audio: .mp4, .mkv, .webm, .mov, .avi, .mp3, .m4a, .wav, .ogg, .flac, .aac

Behavior:
- On change, reads file into memory, stores blob in cache, returns path and optional bytes
- For subtitles, reads text content and returns it for parsing

**Section sources**
- [file_picker_service_web.dart:12-57](file://platform/plugins/english_listening/lib/services/file_picker_service_web.dart#L12-L57)
- [file_picker_service_web.dart:60-105](file://platform/plugins/english_listening/lib/services/file_picker_service_web.dart#L60-L105)
- [file_picker_service.dart:5-23](file://platform/plugins/english_listening/lib/services/file_picker_service.dart#L5-L23)

### MediaScanner (Folder Scan & Subtitle Matching)
Responsibilities:
- Detect media files by extension
- Match subtitles to episodes by base name or fuzzy rules
- Sort episodes naturally (episode numbers)

Supported media extensions:
- Video: .mp4, .mkv, .webm, .mov, .avi
- Audio: .mp3, .m4a, .wav, .ogg, .flac, .aac

Subtitle extensions:
- .srt, .vtt, .ass, .ssa

Matching logic:
- Exact base name match first
- Fuzzy match if base names partially overlap
- Episode number extraction for numeric ordering

**Section sources**
- [media_scanner.dart:38-114](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L38-L114)
- [media_scanner.dart:116-185](file://platform/plugins/english_listening/lib/services/media_scanner.dart#L116-L185)

### VideoImportService (HTTP Client)
Responsibilities:
- Call backend endpoints for parsing, downloading, progress streaming, and subtitle retrieval
- Handle errors and map status codes to user-friendly messages

Endpoints used:
- POST /api/video/parse
- POST /api/video/download
- GET /api/video/progress/{taskId}/stream
- GET /api/video/files/{fileId}/subtitle/{index}

Error handling:
- Parses JSON error bodies
- Maps server errors (500/503) to localized messages
- Throws exceptions with details for UI to display

**Section sources**
- [video_import_service.dart:18-105](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L18-L105)
- [video_import_service.dart:107-119](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L107-L119)

### Backend Video Router (FastAPI)
Responsibilities:
- Validate URLs and detect platforms
- Extract metadata via yt-dlp
- Start asynchronous download tasks
- Stream progress via Server-Sent Events (SSE)
- Serve downloaded media and subtitles

Key endpoints:
- POST /api/video/parse: Returns platform, title, thumbnail, duration, has_subtitles
- POST /api/video/download: Starts async task, returns task_id
- GET /api/video/progress/{task_id}/stream: SSE stream with status and progress
- GET /api/video/files/{file_id}/subtitle/{index}: Returns subtitle content and extension
- GET /api/video/files/{file_id}/stream: Serves the first found video file

Processing details:
- Uses yt-dlp to download best quality video+audio up to 720p, write subtitles, convert to srt
- Stores results under media/<file_id> directory
- Supports mp4, mkv, webm video containers and srt, vtt, ass subtitles

**Section sources**
- [video.py:68-133](file://platform/server/routers/video.py#L68-L133)
- [video.py:136-213](file://platform/server/routers/video.py#L136-L213)
- [video.py:216-260](file://platform/server/routers/video.py#L216-L260)

## Dependency Analysis
Component relationships:
- ImportScreen depends on FilePickerService, MediaScanner, and VideoImportService
- VideoImportService depends on backend endpoints defined in video.py
- MediaScanner depends on SubtitleParser for parsing subtitle content
- Backend uses yt-dlp subprocesses for metadata and downloads

```mermaid
graph LR
ImportScreen["ImportScreen"] --> FilePicker["FilePickerService (web)"]
ImportScreen --> Scanner["MediaScanner"]
ImportScreen --> Client["VideoImportService"]
Client --> API["FastAPI /api/video/*"]
API --> YtDlp["yt-dlp subprocess"]
Scanner --> Parser["SubtitleParser"]
```

**Diagram sources**
- [import_screen.dart:31-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L31-L98)
- [video_import_service.dart:18-105](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L18-L105)
- [video.py:79-102](file://platform/server/routers/video.py#L79-L102)

**Section sources**
- [import_screen.dart:31-98](file://platform/plugins/english_listening/lib/screens/import_screen.dart#L31-L98)
- [video_import_service.dart:18-105](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L18-L105)
- [video.py:79-102](file://platform/server/routers/video.py#L79-L102)

## Performance Considerations
- Large media files:
  - Prefer streaming playback over loading entire files into memory
  - Use blob URLs and IndexedDB-backed caches on web to avoid repeated loads
  - Limit download quality (e.g., max 720p) to reduce bandwidth and storage
- Memory management:
  - Avoid holding large byte arrays in Flutter state; rely on cached blob URLs
  - Close HTTP clients and stream subscriptions promptly
  - Clean up temporary files after transcoding (server-side)
- Concurrency:
  - Run long-running tasks asynchronously on the server
  - Use SSE for efficient progress updates without polling overhead
- Caching:
  - Cache song audio and previews server-side to reduce repeated network calls
  - Reuse parsed metadata where possible

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Unsupported URL format:
  - Ensure the URL matches supported platforms (Bilibili, YouTube, Douyin, TikTok, Xiaohongshu)
  - Check regex patterns and update if necessary
- Server errors (500/503):
  - Verify backend is running and dependencies (yt-dlp, ffmpeg) are installed
  - Inspect logs for process startup failures
- Download failures:
  - Check stderr output from yt-dlp for platform-specific restrictions
  - Validate network connectivity and rate limits
- Subtitle not found:
  - Confirm subtitle files exist and indices are valid
  - Ensure correct extension mapping (.srt, .vtt, .ass)
- Playback issues:
  - Ensure media stream endpoint returns correct MIME type
  - Verify Accept-Ranges headers for seeking support

**Section sources**
- [video.py:104-133](file://platform/server/routers/video.py#L104-L133)
- [video.py:136-213](file://platform/server/routers/video.py#L136-L213)
- [video_import_service.dart:29-42](file://platform/plugins/english_listening/lib/services/video_import_service.dart#L29-L42)

## Conclusion
The media import system integrates Flutter’s file picker with a robust backend pipeline to handle local and online media imports. It supports MP4, MKV, and MP3 formats, performs automatic format detection, validates inputs, extracts metadata, and streams progress during downloads. The design emphasizes performance through streaming, caching, and asynchronous processing, while providing clear error handling and a straightforward UI workflow.

[No sources needed since this section summarizes without analyzing specific files]