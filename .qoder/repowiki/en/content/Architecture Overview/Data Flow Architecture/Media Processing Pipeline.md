# Media Processing Pipeline

<cite>
**Referenced Files in This Document**
- [main.py](file://platform/server/main.py)
- [config.py](file://platform/server/config.py)
- [database.py](file://platform/server/database.py)
- [video.py](file://platform/server/routers/video.py)
- [songs.py](file://platform/server/routers/songs.py)
- [media_player_adapter.dart](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart)
- [video_area.dart](file://platform/plugins/english_listening/lib/widgets/player/video_area.dart)
- [player_initializer.dart](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart)
- [pubspec.yaml](file://platform/plugins/english_listening/pubspec.yaml)
- [standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
</cite>

## Update Summary
**Changes Made**
- Updated media player infrastructure to use MediaKit instead of video_player for cross-platform compatibility
- Added new MediaController adapter layer that abstracts media_kit functionality
- Updated video rendering components to use media_kit_video
- Enhanced Windows platform support with proper MediaKit initialization
- **Updated**: Configured MPV logging level from none to error for improved debugging capabilities while maintaining performance
- Maintained backward compatibility through adapter pattern design

## Table of Contents
1. [Introduction](#introduction)
2. [Project Structure](#project-structure)
3. [Core Components](#core-components)
4. [Architecture Overview](#architecture-overview)
5. [Detailed Component Analysis](#detailed-component-analysis)
6. [Media Player Adapter System](#media-player-adapter-system)
7. [Dependency Analysis](#dependency-analysis)
8. [Performance Considerations](#performance-considerations)
9. [Troubleshooting Guide](#troubleshooting-guide)
10. [Conclusion](#conclusion)

## Introduction
This document explains the media processing pipeline in Pixel Listen, focusing on how raw media files are imported, validated, stored, and transformed into structured learning content with synchronized subtitles. The system now features an enhanced media player adapter system using MediaKit for cross-platform compatibility, replacing the previous video_player dependency for better Windows support. It covers:
- Multi-format support for video/audio files via yt-dlp and ffmpeg
- Enhanced media player abstraction with MediaKit integration
- Optimized MPV logging configuration for improved debugging capabilities
- Metadata extraction and thumbnail discovery
- Subtitle extraction and format handling (SRT, VTT, ASS)
- Server-side endpoints for parsing, downloading, streaming, and progress tracking
- Background job handling using asynchronous tasks
- Data transformation from raw media to synchronized learning assets

## Project Structure
The server is a FastAPI application that registers routers for different features. The media processing pipeline primarily lives under the video router and leverages external tools (yt-dlp, ffmpeg) for acquisition and conversion. Configuration and database models provide runtime settings and persistence structures. The Flutter client now uses MediaKit for cross-platform media playback with optimized logging configuration.

```mermaid
graph TB
Client["Client App<br/>MediaKit-based"] --> API["FastAPI App<br/>main.py"]
API --> RouterVideo["/api/video<br/>routers/video.py"]
API --> RouterSongs["/api/songs<br/>routers/songs.py"]
RouterVideo --> Tools["External Tools<br/>yt-dlp / ffmpeg"]
RouterSongs --> Tools
RouterVideo --> FS["Filesystem<br/>media/<file_id>/..."]
RouterSongs --> Cache["Cache<br/>media/songs_cache/"]
API --> DB["Database Models<br/>database.py"]
API --> CFG["Settings<br/>config.py"]
Client --> MediaAdapter["Media Controller<br/>media_player_adapter.dart"]
MediaAdapter --> MediaKit["MediaKit Engine"]
MediaKit --> MPV["MPV Backend<br/>Error Logging Level"]
```

**Diagram sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [video.py:18-23](file://platform/server/routers/video.py#L18-L23)
- [songs.py:14-17](file://platform/server/routers/songs.py#L14-L17)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [media_player_adapter.dart:25-27](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L25-L27)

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
- **Updated**: Media Controller Adapter: Cross-platform media playback abstraction using MediaKit with optimized MPV logging configuration.

Key responsibilities:
- URL detection and validation
- External tool orchestration (yt-dlp, ffmpeg)
- File I/O and directory management
- Streaming responses for media and subtitles
- Progress tracking via in-memory task registry
- **Updated**: Cross-platform media playback with MediaKit engine and optimized MPV logging

**Section sources**
- [main.py:10-37](file://platform/server/main.py#L10-L37)
- [video.py:18-260](file://platform/server/routers/video.py#L18-L260)
- [songs.py:14-498](file://platform/server/routers/songs.py#L14-L498)
- [database.py:138-152](file://platform/server/database.py#L138-L152)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [media_player_adapter.dart:25-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L25-L138)

## Architecture Overview
The pipeline integrates client requests with server-side processing and external tools to produce downloadable/streamable media and subtitle assets. The client side now uses MediaKit for robust cross-platform media playback with optimized logging configuration.

```mermaid
sequenceDiagram
participant C as "Client App"
participant F as "FastAPI"
participant V as "Video Router"
participant M as "Media Controller"
participant T as "yt-dlp / ffmpeg"
participant FS as "Filesystem"
C->>F : POST /api/video/parse
F->>V : parse_video(url)
V->>T : --dump-json url
T-->>V : metadata JSON
V-->>C : {platform,title,thumbnail,duration,has_subtitles}
C->>M : Initialize MediaController
M->>M : MediaKit.ensureInitialized()
M->>M : open(Media) + subscribe streams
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
- [standalone.dart:9-11](file://platform/plugins/english_listening/lib/standalone.dart#L9-L11)
- [media_player_adapter.dart:58-104](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L58-L104)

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

## Media Player Adapter System

**Updated** The media player system has been completely redesigned to use MediaKit instead of video_player, providing cross-platform compatibility and improved Windows support. The MPV backend logging level has been configured to 'error' for optimal debugging capabilities while maintaining performance.

### MediaController Adapter Layer
The new MediaController class provides a unified interface that abstracts the underlying MediaKit implementation while maintaining compatibility with existing code patterns. The PlayerConfiguration now includes optimized MPV logging settings.

```mermaid
classDiagram
class MediaController {
+String _source
+Player? _player
+VideoController? _videoController
+bool _isInitialized
+bool _isPlaying
+Duration _position
+Duration _duration
+initialize() Future~void~
+play() Future~void~
+pause() Future~void~
+seekTo(Duration) Future~void~
+setPlaybackSpeed(double) Future~void~
+dispose() void
+value MediaControllerValue
+videoController VideoController?
}
class MediaControllerValue {
+bool isInitialized
+bool isPlaying
+Duration position
+Duration duration
+double aspectRatio
}
class PlayerConfiguration {
+MPVLogLevel logLevel
}
MediaController --> MediaControllerValue : produces
MediaController --> Player : wraps
MediaController --> VideoController : manages
Player --> PlayerConfiguration : uses
```

**Diagram sources**
- [media_player_adapter.dart:8-23](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L8-L23)
- [media_player_adapter.dart:28-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L28-L138)

### Key Features of MediaKit Integration

#### Cross-Platform Support
- **Windows**: Full support through media_kit_libs_windows_video
- **macOS/Linux**: Native libmpv backend support
- **Android/iOS**: Mobile platform compatibility
- **Web**: Graceful fallback behavior

#### Enhanced Initialization Process
The MediaController handles complex initialization sequences including:
- MediaKit engine initialization with optimized MPV logging
- Player and VideoController setup
- Stream subscription management
- Error handling and resource cleanup

#### Optimized MPV Logging Configuration
The MPV backend logging level has been configured to 'error' to balance debugging capabilities with performance:
- Reduces excessive debug output that impacts performance
- Maintains essential error information for troubleshooting
- Improves overall playback efficiency
- Provides targeted debugging information when needed

#### Backward Compatibility
The adapter maintains the same API surface as the previous video_player implementation:
- `initialize()` method for setup
- `play()` and `pause()` controls
- `seekTo()` for time navigation
- `setPlaybackSpeed()` for variable speed
- `value` property for state access
- `addListener()` for change notifications

### Video Rendering Integration
The video rendering system now uses media_kit_video's Video widget with the MediaController's VideoController.

```mermaid
flowchart TD
App["Application"] --> PlayerInitializer["PlayerInitializer"]
PlayerInitializer --> MediaController["MediaController"]
MediaController --> VideoArea["VideoArea Widget"]
VideoArea --> VideoWidget["media_kit_video.Video"]
VideoWidget --> MediaKitEngine["MediaKit Engine"]
MediaKitEngine --> MPVBackend["MPV Backend<br/>Error Logging Level"]
```

**Diagram sources**
- [player_initializer.dart:159-169](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart#L159-L169)
- [video_area.dart:56-72](file://platform/plugins/english_listening/lib/widgets/player/video_area.dart#L56-L72)

### Platform-Specific Configuration
The pubspec.yaml has been updated to include MediaKit dependencies:
- `media_kit: ^1.1.0` - Core media framework
- `media_kit_video: ^1.2.0` - Video rendering component  
- `media_kit_libs_windows_video: ^1.0.0` - Windows-specific libraries

**Section sources**
- [media_player_adapter.dart:1-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L1-L138)
- [video_area.dart:1-74](file://platform/plugins/english_listening/lib/widgets/player/video_area.dart#L1-L74)
- [player_initializer.dart:159-169](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart#L159-L169)
- [pubspec.yaml:14-16](file://platform/plugins/english_listening/pubspec.yaml#L14-L16)
- [standalone.dart:9-11](file://platform/plugins/english_listening/lib/standalone.dart#L9-L11)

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
- **Updated**: Client-side dependencies:
  - MediaKit framework for cross-platform media playback
  - media_kit_video for video rendering
  - Platform-specific native libraries (Windows/macOS/Linux/Android/iOS)
  - Optimized MPV backend with error-level logging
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
Client["Flutter Client"] --> MK["MediaKit"]
Client --> MKV["media_kit_video"]
MK --> WinLibs["media_kit_libs_windows_video"]
MK --> MPV["MPV Backend<br/>Error Logging"]
```

**Diagram sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [video.py:79-101](file://platform/server/routers/video.py#L79-L101)
- [video.py:159-194](file://platform/server/routers/video.py#L159-L194)
- [songs.py:449-476](file://platform/server/routers/songs.py#L449-L476)
- [songs.py:482-498](file://platform/server/routers/songs.py#L482-L498)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [pubspec.yaml:14-16](file://platform/plugins/english_listening/pubspec.yaml#L14-L16)

**Section sources**
- [main.py:22-37](file://platform/server/main.py#L22-L37)
- [video.py:79-101](file://platform/server/routers/video.py#L79-L101)
- [video.py:159-194](file://platform/server/routers/video.py#L159-L194)
- [songs.py:449-476](file://platform/server/routers/songs.py#L449-L476)
- [songs.py:482-498](file://platform/server/routers/songs.py#L482-L498)
- [database.py:10-11](file://platform/server/database.py#L10-L11)
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [pubspec.yaml:14-16](file://platform/plugins/english_listening/pubspec.yaml#L14-L16)

## Performance Considerations
- Asynchronous Tasks: Long-running downloads use asyncio to avoid blocking request handlers.
- Streaming Responses: Media and audio are streamed to reduce memory usage and improve latency.
- Caching: MP3 files are cached locally to avoid repeated downloads and conversions.
- Tool Timeouts: Subprocess calls enforce timeouts to prevent hanging operations.
- Directory Organization: Per-file_id directories simplify cleanup and retrieval.
- **Updated**: MediaKit Optimization:
  - Efficient libmpv backend utilization
  - Hardware acceleration support across platforms
  - Memory-efficient stream processing
  - Automatic resource cleanup and disposal
  - **Optimized MPV logging at error level** to reduce overhead while maintaining debugging capability

## Troubleshooting Guide
Common issues and resolutions:
- yt-dlp not installed: Ensure yt-dlp is available in the configured Python environment.
- Network timeouts: Increase timeout values or check network connectivity to external services.
- Missing subtitles: Some platforms may not provide subtitles; verify has_subtitles flag before download.
- No video file found: Confirm successful download and check directory contents.
- Subtitle index out of range: Validate index against available subtitle files.
- Audio not found: Fallback chain includes QQ Music, YouTube, and iTunes preview; ensure at least one provider is reachable.
- **Updated**: MediaKit Issues:
  - Windows build errors: Install required Visual Studio Build Tools
  - MediaKit initialization failures: Verify platform-specific dependencies are properly installed
  - Playback issues on specific formats: Check if format is supported by libmpv backend
  - Resource leaks: Ensure MediaController.dispose() is called when controllers are no longer needed
  - **MPV logging issues**: If experiencing performance problems, verify MPV logging level is set to 'error' rather than debug levels
  - **Debugging playback issues**: Use the error-level logs to identify specific playback failures without overwhelming output

**Section sources**
- [video.py:79-101](file://platform/server/routers/video.py#L79-L101)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)
- [video.py:216-260](file://platform/server/routers/video.py#L216-L260)
- [songs.py:95-141](file://platform/server/routers/songs.py#L95-L141)
- [songs.py:419-476](file://platform/server/routers/songs.py#L419-L476)
- [media_player_adapter.dart:126-138](file://platform/plugins/english_listening/lib/services/media_player_adapter.dart#L126-L138)

## Conclusion
Pixel Listen's media processing pipeline integrates FastAPI with external tools to deliver a robust workflow for importing, validating, storing, and serving multimedia content. The enhanced MediaKit-based media player system provides cross-platform compatibility, particularly improving Windows support while maintaining the same API surface for existing code. The optimized MPV logging configuration balances debugging capabilities with performance, ensuring efficient playback while retaining essential error information. The system supports multiple platforms and formats, extracts and normalizes subtitles, and provides reliable streaming and progress tracking. The design emphasizes asynchronous processing, caching, clear separation of concerns across routers and shared infrastructure, and robust cross-platform media playback capabilities with optimized logging configuration.