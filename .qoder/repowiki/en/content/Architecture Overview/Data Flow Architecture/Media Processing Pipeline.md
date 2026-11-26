# Media Processing Pipeline

<cite>
**Referenced Files in This Document**
- [main.py](file://platform/server/main.py)
- [config.py](file://platform/server/config.py)
- [database.py](file://platform/server/database.py)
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
This document explains the media processing pipeline in Pixel Listen, focusing on how raw media files are imported, validated, stored, and transformed into structured learning content with synchronized subtitles. It covers:
- Multi-format support for video/audio files via yt-dlp and ffmpeg
- Metadata extraction and thumbnail discovery
- Subtitle extraction and format handling (SRT, VTT, ASS)
- Server-side endpoints for parsing, downloading, streaming, and progress tracking
- Background job handling using asynchronous tasks
- Data transformation from raw media to synchronized learning assets

## Project Structure
The server is a FastAPI application that registers routers for different features. The media processing pipeline primarily lives under the video router and leverages external tools (yt-dlp, ffmpeg) for acquisition and conversion. Configuration and database models provide runtime settings and persistence structures.

```mermaid
graph TB
Client["Client App"] --> API["FastAPI App<br/>main.py"]
API --> RouterVideo["/api/video<br/>routers/video.py"]
API --> RouterSongs["/api/songs<br/>routers/songs.py"]
RouterVideo --> Tools["External Tools<br/>yt-dlp / ffmpeg"]
RouterSongs --> Tools
RouterVideo --> FS["Filesystem<br/>media/<file_id>/..."]
RouterSongs --> Cache["Cache<br/>media/songs_cache/"]
API --> DB["Database Models<br/>database.py"]
API --> CFG["Settings<br/>config.py"]
```

**Diagram sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [video.py:18-23](file://platform/server/routers/video.py#L18-L23)
- [songs.py:14-17](file://platform/server/routers/songs.py#L14-L17)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)

**Section sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [video.py:18-23](file://platform/server/routers/video.py#L18-L23)
- [songs.py:14-17](file://platform/server/routers/songs.py#L14-L17)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)

## Core Components
- FastAPI Application Lifecycle: Initializes database and mounts routers.
- Video Router: Parses platform URLs, downloads media/subtitles, streams content, and exposes progress endpoints.
- Songs Router: Searches music metadata, retrieves lyrics, streams audio, and caches results.
- Database Models: Defines persistent entities including video sources and task tracking.
- Settings: Centralized configuration loaded from environment variables.

Key responsibilities:
- URL detection and validation
- External tool orchestration (yt-dlp, ffmpeg)
- File I/O and directory management
- Streaming responses for media and subtitles
- Progress tracking via in-memory task registry

**Section sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [video.py:18-260](file://platform/server/routers/video.py#L18-L260)
- [songs.py:14-498](file://platform/server/routers/songs.py#L14-L498)
- [database.py:138-152](file://platform/server/database.py#L138-L152)
- [config.py:6-20](file://platform/server/config.py#L6-L20)

## Architecture Overview
The pipeline integrates client requests with server-side processing and external tools to produce downloadable/streamable media and subtitle assets.

```mermaid
sequenceDiagram
participant C as "Client"
participant F as "FastAPI"
participant V as "Video Router"
participant T as "yt-dlp / ffmpeg"
participant FS as "Filesystem"
C->>F : POST /api/video/parse
F->>V : parse_video(url)
V->>T : --dump-json url
T-->>V : metadata JSON
V-->>C : {platform,title,thumbnail,duration,has_subtitles}
C->>F : POST /api/video/download
F->>V : download_video(url)
V->>FS : mkdir media/<file_id>
V->>T : -f bestvideo+bestaudio ... --write-subs
T-->>FS : *.mp4/*.mkv/*.webm + *.srt/*.vtt/*.ass
V-->>C : {task_id,status="downloading"}
C->>F : GET /api/video/progress/{task_id}
F->>V : get_progress(task_id)
V-->>C : {status,progress,file_id,...}
C->>F : GET /api/video/files/{file_id}/stream
F->>V : stream_media(file_id)
V->>FS : read first video file
V-->>C : FileResponse(video)
C->>F : GET /api/video/files/{file_id}/subtitle/{index}
F->>V : get_subtitle(file_id,index)
V->>FS : read subtitle file by index
V-->>C : {name,content,extension}
```

**Diagram sources**
- [video.py:104-133](file://platform/server/routers/video.py#L104-L133)
- [video.py:136-194](file://platform/server/routers/video.py#L136-L194)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)
- [video.py:216-260](file://platform/server/routers/video.py#L216-L260)

## Detailed Component Analysis

### Video Import and Processing Pipeline
This component handles multi-platform URL detection, metadata parsing, media and subtitle acquisition, storage, and streaming.

- Platform Detection: Regex-based matching for supported platforms.
- Metadata Parsing: Uses yt-dlp dump-json to extract title, duration, thumbnail, and subtitle availability.
- Download Orchestration: Spawns an async background task to run yt-dlp with specific flags for quality, subtitle languages, and conversion to SRT.
- Storage Layout: Each download creates a directory under media/<file_id> containing video and subtitle files.
- Streaming: Serves the first available video file and any indexed subtitle file.

```mermaid
flowchart TD
Start(["Request Received"]) --> Detect["Detect Platform from URL"]
Detect --> Valid{"Supported URL?"}
Valid --> |No| ErrURL["Return 400 Unsupported URL"]
Valid --> |Yes| ParseMeta["Run yt-dlp --dump-json"]
ParseMeta --> MetaOK{"Metadata Parsed?"}
MetaOK --> |No| ErrMeta["Return 400 Parse Error"]
MetaOK --> |Yes| RespMeta["Return parsed metadata"]
RespMeta --> End(["Done"])
```

**Diagram sources**
- [video.py:68-77](file://platform/server/routers/video.py#L68-L77)
- [video.py:104-133](file://platform/server/routers/video.py#L104-L133)

**Section sources**
- [video.py:68-77](file://platform/server/routers/video.py#L68-L77)
- [video.py:104-133](file://platform/server/routers/video.py#L104-L133)

### Background Job Handling and Progress Tracking
Long-running operations (downloads) are executed asynchronously. Progress is tracked in an in-memory dictionary and exposed via polling or streaming endpoints.

- Task Registry: In-memory dict mapping task_id to status, progress, and output paths.
- Async Execution: asyncio.create_task launches _do_download without blocking the request.
- Progress Polling: GET /api/video/progress/{task_id} returns current state.
- Event Stream: GET /api/video/progress/{task_id}/stream provides SSE updates until completion/failure.

```mermaid
sequenceDiagram
participant C as "Client"
participant R as "Router"
participant Q as "Task Queue (in-memory)"
participant W as "Worker (_do_download)"
C->>R : POST /api/video/download
R->>Q : Register task_id -> {status : "downloading", progress : 0}
R->>W : Start background task
R-->>C : {task_id, status : "downloading"}
loop every second
C->>R : GET /api/video/progress/{task_id}
R->>Q : Read task state
Q-->>R : {status, progress, ...}
R-->>C : Current state
end
W-->>Q : Update status to "done"/"failed"
```

**Diagram sources**
- [video.py:136-194](file://platform/server/routers/video.py#L136-L194)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)

**Section sources**
- [video.py:136-194](file://platform/server/routers/video.py#L136-L194)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)

### Subtitle Extraction and Format Handling
Subtitles are extracted during download and normalized to SRT when possible. Clients can retrieve them by index.

- Supported Formats: SRT, VTT, ASS.
- Conversion: yt-dlp converts to SRT; other formats may be preserved depending on source.
- Retrieval: Endpoint lists all subtitle files and serves the requested index.

```mermaid
flowchart TD
A["Download Complete"] --> ListFiles["List *.srt, *.vtt, *.ass"]
ListFiles --> Index{"Index Valid?"}
Index --> |No| ErrIdx["Return 404 Not Found"]
Index --> |Yes| Read["Read subtitle file content"]
Read --> Return["Return {name, content, extension}"]
```

**Diagram sources**
- [video.py:176-191](file://platform/server/routers/video.py#L176-L191)
- [video.py:216-237](file://platform/server/routers/video.py#L216-L237)

**Section sources**
- [video.py:176-191](file://platform/server/routers/video.py#L176-L191)
- [video.py:216-237](file://platform/server/routers/video.py#L216-L237)

### Audio Search, Lyrics, and Streaming
The songs router aggregates search results from multiple providers, fetches lyrics, and streams audio with caching.

- Search: Combines iTunes and QQ Music results with deduplication.
- Lyrics: Tries lyrics.ovh then NetEase; returns plain text or LRC.
- Audio: Attempts QQ Music direct link, then YouTube via yt-dlp, then iTunes preview streaming.
- Caching: Downloads and converts to MP3, storing in media/songs_cache for reuse.

```mermaid
flowchart TD
S["GET /api/songs/search?q=..."] --> ITunes["_search_itunes()"]
S --> QQ["_search_qqmusic()"]
ITunes --> Merge["Merge & Deduplicate"]
QQ --> Merge
Merge --> RespSearch["Return SearchResponse"]
L["GET /api/songs/lyrics?artist&title"] --> OVH["_fetch_lyrics_ovh()"]
OVH --> FoundOVH{"Lyrics found?"}
FoundOVH --> |Yes| ReturnOVH["Return lyrics.txt"]
FoundOVH --> |No| NE["_fetch_lyrics_netease()"]
NE --> ReturnNE["Return lyrics.lrc"]
A["GET /api/songs/stream?artist&title"] --> CacheCheck{"Cached MP3 exists?"}
CacheCheck --> |Yes| ServeCache["Serve cached MP3"]
CacheCheck --> |No| TryQQ["_get_qqmusic_audio()"]
TryQQ --> QQFound{"Audio URL found?"}
QQFound --> |Yes| DLConvert["Download + ffmpeg -> MP3 cache"]
DLConvert --> ServeCache
QQFound --> |No| TryYT["_get_youtube_audio()"]
TryYT --> YTFound{"Audio URL found?"}
YTFound --> |Yes| DLConvert
YTFound --> |No| Preview["Stream iTunes preview"]
```

**Diagram sources**
- [songs.py:54-66](file://platform/server/routers/songs.py#L54-L66)
- [songs.py:69-79](file://platform/server/routers/songs.py#L69-L79)
- [songs.py:95-141](file://platform/server/routers/songs.py#L95-L141)
- [songs.py:144-181](file://platform/server/routers/songs.py#L144-L181)
- [songs.py:184-210](file://platform/server/routers/songs.py#L184-L210)
- [songs.py:213-277](file://platform/server/routers/songs.py#L213-L277)
- [songs.py:305-321](file://platform/server/routers/songs.py#L305-L321)
- [songs.py:324-387](file://platform/server/routers/songs.py#L324-L387)
- [songs.py:419-476](file://platform/server/routers/songs.py#L419-L476)

**Section sources**
- [songs.py:54-66](file://platform/server/routers/songs.py#L54-L66)
- [songs.py:69-79](file://platform/server/routers/songs.py#L69-L79)
- [songs.py:95-141](file://platform/server/routers/songs.py#L95-L141)
- [songs.py:144-181](file://platform/server/routers/songs.py#L144-L181)
- [songs.py:184-210](file://platform/server/routers/songs.py#L184-L210)
- [songs.py:213-277](file://platform/server/routers/songs.py#L213-L277)
- [songs.py:305-321](file://platform/server/routers/songs.py#L305-L321)
- [songs.py:324-387](file://platform/server/routers/songs.py#L324-L387)
- [songs.py:419-476](file://platform/server/routers/songs.py#L419-L476)

### Data Transformation: Raw Media to Structured Learning Content
Raw media files are converted into structured assets suitable for learning workflows:
- Video files are stored per file_id with associated subtitles.
- Metadata (title, duration, thumbnail) is extracted and made available to clients.
- Subtitles are normalized to SRT where possible and served by index.
- Audio tracks are cached as MP3 for efficient playback.

```mermaid
erDiagram
VIDEO_SOURCE {
string id PK
string user_id
string platform
string url
string title
string thumbnail_url
string file_id
string local_video_path
string local_subtitle_path
datetime downloaded_at
}
NOTE {
string id PK
string user_id
string type
string text
string context
string cefr_level
float media_time
string cue_id
datetime created_at
datetime updated_at
}
FLASHCARD {
string id PK
string user_id
string front_text
string back_answer
string media_file_path
string media_file_id
float media_time
string cue_id
string source_title
string tags
int review_count
datetime next_review_at
float ease_factor
float interval
boolean ai_generated
datetime created_at
datetime updated_at
}
VIDEO_SOURCE ||--o{ NOTE : "references via cue_id/media_time"
VIDEO_SOURCE ||--o{ FLASHCARD : "references via media_file_id/media_time"
```

**Diagram sources**
- [database.py:138-152](file://platform/server/database.py#L138-L152)
- [database.py:33-45](file://platform/server/database.py#L33-L45)
- [database.py:62-84](file://platform/server/database.py#L62-L84)

**Section sources**
- [database.py:138-152](file://platform/server/database.py#L138-L152)
- [database.py:33-45](file://platform/server/database.py#L33-L45)
- [database.py:62-84](file://platform/server/database.py#L62-L84)

## Dependency Analysis
- FastAPI app wires routers and CORS middleware.
- Video router depends on:
  - External processes: yt-dlp (via subprocess), optional ffmpeg for audio conversion in songs router.
  - Filesystem: media/<file_id> directories for outputs.
  - In-memory task registry for progress.
- Songs router depends on:
  - HTTP clients: httpx for remote APIs (iTunes, QQ Music, lyrics services).
  - External processes: yt-dlp and ffmpeg for audio acquisition/conversion.
  - Filesystem: media/songs_cache for MP3 caching.
- Shared dependencies:
  - Database models for persistence.
  - Settings for runtime configuration.

```mermaid
graph LR
Main["main.py"] --> V["routers/video.py"]
Main --> S["routers/songs.py"]
V --> YDLP["yt-dlp"]
V --> FS["media/<file_id>"]
S --> HTTPX["httpx"]
S --> YDLP
S --> FF["ffmpeg"]
S --> CACHE["media/songs_cache"]
Main --> DB["database.py"]
Main --> CFG["config.py"]
```

**Diagram sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [video.py:79-101](file://platform/server/routers/video.py#L79-L101)
- [video.py:159-194](file://platform/server/routers/video.py#L159-L194)
- [songs.py:449-476](file://platform/server/routers/songs.py#L449-L476)
- [songs.py:482-498](file://platform/server/routers/songs.py#L482-L498)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)

**Section sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [video.py:79-101](file://platform/server/routers/video.py#L79-L101)
- [video.py:159-194](file://platform/server/routers/video.py#L159-L194)
- [songs.py:449-476](file://platform/server/routers/songs.py#L449-L476)
- [songs.py:482-498](file://platform/server/routers/songs.py#L482-L498)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)

## Performance Considerations
- Asynchronous Tasks: Long-running downloads use asyncio to avoid blocking request handlers.
- Streaming Responses: Media and audio are streamed to reduce memory usage and improve latency.
- Caching: MP3 files are cached locally to avoid repeated downloads and conversions.
- Tool Timeouts: Subprocess calls enforce timeouts to prevent hanging operations.
- Directory Organization: Per-file_id directories simplify cleanup and retrieval.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- yt-dlp not installed: Ensure yt-dlp is available in the configured Python environment.
- Network timeouts: Increase timeout values or check network connectivity to external services.
- Missing subtitles: Some platforms may not provide subtitles; verify has_subtitles flag before download.
- No video file found: Confirm successful download and check directory contents.
- Subtitle index out of range: Validate index against available subtitle files.
- Audio not found: Fallback chain includes QQ Music, YouTube, and iTunes preview; ensure at least one provider is reachable.

**Section sources**
- [video.py:79-101](file://platform/server/routers/video.py#L79-L101)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)
- [video.py:216-260](file://platform/server/routers/video.py#L216-L260)
- [songs.py:95-141](file://platform/server/routers/songs.py#L95-L141)
- [songs.py:419-476](file://platform/server/routers/songs.py#L419-L476)

## Conclusion
Pixel Listen’s media processing pipeline integrates FastAPI with external tools to deliver a robust workflow for importing, validating, storing, and serving multimedia content. It supports multiple platforms and formats, extracts and normalizes subtitles, and provides reliable streaming and progress tracking. The design emphasizes asynchronous processing, caching, and clear separation of concerns across routers and shared infrastructure.

[No sources needed since this section summarizes without analyzing specific files]