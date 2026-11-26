# Video Processing API

<cite>
**Referenced Files in This Document**
- [main.py](file://platform/server/main.py)
- [video.py](file://platform/server/routers/video.py)
- [ai.py](file://platform/server/routers/ai.py)
- [subtitle_parser_test.dart](file://platform/plugins/english_listening/test/subtitle_parser_test.dart)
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
This document provides detailed API documentation for the video processing endpoints exposed by the server. It covers:
- Media file upload and remote video download workflows
- Format conversion and subtitle extraction
- Subtitle parsing, synchronization, and multi-format support (SRT, VTT, ASS)
- AI-powered transcription services using Groq Whisper
- Language detection and translation capabilities
- File storage management, temporary file cleanup, and large file handling strategies
- Progress tracking for long-running operations
- Error recovery mechanisms and performance optimization techniques
- Examples of batch processing workflows and integration with external AI services

The system is built on FastAPI and integrates with external tools such as yt-dlp, ffmpeg, and multiple AI providers.

## Project Structure
The relevant backend code lives under `platform/server`. The main application registers routers for authentication, songs, video, AI, favorites, flashcards, sync, and Anki import. The video and AI routers implement the core functionality described in this document.

```mermaid
graph TB
App["FastAPI Application<br/>platform/server/main.py"] --> RouterVideo["Video Router<br/>platform/server/routers/video.py"]
App --> RouterAI["AI Router<br/>platform/server/routers/ai.py"]
RouterVideo --> YtDlp["yt-dlp Process"]
RouterVideo --> FileSystem["Local Media Storage<br/>media/<file_id>"]
RouterAI --> FFmpeg["ffmpeg Process"]
RouterAI --> GroqWhisper["Groq Whisper API"]
RouterAI --> Ollama["Ollama Chat API"]
RouterAI --> Gemini["Gemini API"]
RouterAI --> Deepseek["Deepseek API"]
RouterAI --> MLX["MLX API"]
RouterAI --> DB["SQLAlchemy Async Session"]
```

**Diagram sources**
- [main.py:16-37](file://platform/server/main.py#L16-L37)
- [video.py:18-260](file://platform/server/routers/video.py#L18-L260)
- [ai.py:20-1155](file://platform/server/routers/ai.py#L20-L1155)

**Section sources**
- [main.py:16-37](file://platform/server/main.py#L16-L37)

## Core Components
- Video router: parses remote video metadata, downloads media and subtitles, stores files locally, streams media and subtitles, and exposes progress endpoints for background tasks.
- AI router: performs audio transcription via Groq Whisper, caches results, translates text, detects collocations, generates cloze exercises, looks up words, analyzes grammar, evaluates subtitle chunks, and generates dictation exercises.
- Subtitle parser tests: validate SRT, VTT, and bilingual ASS parsing logic used by the frontend plugin.

Key responsibilities:
- Remote video acquisition and metadata inspection
- Local file organization by hashed URL-based file IDs
- Background task tracking with polling and streaming progress
- Transcription pipeline with audio extraction, external API calls, and SRT generation
- Multi-provider AI fallback chain for language tasks
- Caching layer for both disk and database-backed AI responses

**Section sources**
- [video.py:18-260](file://platform/server/routers/video.py#L18-L260)
- [ai.py:20-1155](file://platform/server/routers/ai.py#L20-L1155)
- [subtitle_parser_test.dart:1-242](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L1-L242)

## Architecture Overview
The video processing workflow combines HTTP endpoints, subprocess orchestration, local filesystem storage, and external AI services.

```mermaid
sequenceDiagram
participant Client as "Client"
participant API as "FastAPI Server"
participant VideoRouter as "Video Router"
participant AIRouter as "AI Router"
participant FS as "Filesystem"
participant YtDlp as "yt-dlp"
participant FFmpeg as "ffmpeg"
participant Groq as "Groq Whisper"
participant Providers as "AI Providers"
Client->>API : POST /api/video/parse
API->>VideoRouter : parse_video()
VideoRouter->>YtDlp : dump-json metadata
YtDlp-->>VideoRouter : JSON metadata
VideoRouter-->>Client : platform/title/thumbnail/duration/has_subtitles
Client->>API : POST /api/video/download
API->>VideoRouter : download_video()
VideoRouter->>FS : create media/<file_id>
VideoRouter->>YtDlp : download + write subs
YtDlp-->>VideoRouter : files written
VideoRouter-->>Client : {task_id, status}
Client->>API : GET /api/video/progress/{task_id}
API->>VideoRouter : get_progress()
VideoRouter-->>Client : {status, progress, ...}
Client->>API : GET /api/video/files/{file_id}/stream
API->>VideoRouter : stream_media()
VideoRouter-->>Client : video file bytes
Client->>API : GET /api/video/files/{file_id}/subtitle/{index}
API->>VideoRouter : get_subtitle()
VideoRouter-->>Client : {name, content, extension}
Client->>API : POST /api/ai/transcribe
API->>AIRouter : transcribe_audio()
AIRouter->>FFmpeg : extract audio to mp3
AIRouter->>Groq : whisper transcription
Groq-->>AIRouter : segments JSON
AIRouter->>FS : cache .srt
AIRouter-->>Client : {srt_content, cached}
Client->>API : POST /api/ai/translate
API->>AIRouter : translate()
AIRouter->>Providers : chat completions fallback
Providers-->>AIRouter : translated text
AIRouter-->>Client : {translation, cached}
```

**Diagram sources**
- [video.py:104-260](file://platform/server/routers/video.py#L104-L260)
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:378-400](file://platform/server/routers/ai.py#L378-L400)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)

## Detailed Component Analysis

### Video Endpoints

#### Parse Video Metadata
- Endpoint: `POST /api/video/parse`
- Purpose: Detect platform from URL, fetch metadata via yt-dlp, and return platform, title, thumbnail URL, duration, and whether subtitles are available.
- Behavior:
  - Validates URL against supported platforms (Bilibili, YouTube, Douyin, TikTok, Xiaohongshu).
  - Runs yt-dlp with `--dump-json` to retrieve metadata.
  - Parses JSON response; raises error if invalid or empty.
  - Returns structured response including subtitle availability flag.

```mermaid
flowchart TD
Start(["POST /api/video/parse"]) --> Detect["Detect platform from URL"]
Detect --> Valid{"Supported URL?"}
Valid --> |No| ErrUnsupported["HTTP 400 Unsupported URL"]
Valid --> |Yes| RunYtDlp["Run yt-dlp --dump-json"]
RunYtDlp --> ParseJSON{"Valid JSON?"}
ParseJSON --> |No| ErrParse["HTTP 400 Failed to parse video"]
ParseJSON --> |Yes| BuildResp["Build ParseResponse"]
BuildResp --> End(["Return metadata"])
```

**Diagram sources**
- [video.py:68-133](file://platform/server/routers/video.py#L68-L133)

**Section sources**
- [video.py:68-133](file://platform/server/routers/video.py#L68-L133)

#### Download Video and Subtitles
- Endpoint: `POST /api/video/download`
- Purpose: Start a background download job that saves video and subtitles into a per-task directory under `media/<file_id>`.
- Behavior:
  - Creates a unique task ID and a deterministic file ID derived from the URL hash.
  - Initializes an in-memory task tracker with status and progress.
  - Launches a background coroutine to run yt-dlp with options to:
    - Prefer video quality up to 720p
    - Continue interrupted downloads
    - Write manual and automatic subtitles
    - Convert subtitles to SRT
    - Use Node runtime and Android player client for specific sites
  - On success, records paths to video and subtitle files and sets completion status.
  - On failure, records error message and failed status.

```mermaid
flowchart TD
Start(["POST /api/video/download"]) --> Validate["Validate URL"]
Validate --> CreateTask["Create task_id and file_id"]
CreateTask --> InitTracker["Initialize _TASKS[task_id]"]
InitTracker --> Spawn["Spawn background _do_download()"]
Spawn --> RunYtDlp["Run yt-dlp with download + subs options"]
RunYtDlp --> Success{"Exit code == 0?"}
Success --> |No| MarkFailed["Mark task failed with error"]
Success --> |Yes| ListFiles["List video and subtitle files"]
ListFiles --> UpdateDone["Update task status=done with paths"]
MarkFailed --> End(["Return {task_id, status}"])
UpdateDone --> End
```

**Diagram sources**
- [video.py:136-194](file://platform/server/routers/video.py#L136-L194)

**Section sources**
- [video.py:136-194](file://platform/server/routers/video.py#L136-L194)

#### Progress Tracking
- Endpoints:
  - `GET /api/video/progress/{task_id}`
  - `GET /api/video/progress/{task_id}/stream`
- Purpose: Poll or stream task status updates until completion or failure.
- Behavior:
  - Polling returns current task state from in-memory `_TASKS`.
  - Streaming uses Server-Sent Events to push updates every second until terminal states.

```mermaid
sequenceDiagram
participant Client as "Client"
participant API as "FastAPI"
participant VideoRouter as "Video Router"
participant Tracker as "_TASKS"
Client->>API : GET /api/video/progress/{task_id}
API->>VideoRouter : get_progress(task_id)
VideoRouter->>Tracker : read task state
Tracker-->>VideoRouter : task dict
VideoRouter-->>Client : {status, progress, ...}
Client->>API : GET /api/video/progress/{task_id}/stream
API->>VideoRouter : stream_progress(task_id)
loop Every 1s
VideoRouter->>Tracker : read latest state
Tracker-->>VideoRouter : task dict
VideoRouter-->>Client : data : {json}
end
```

**Diagram sources**
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)

**Section sources**
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)

#### Stream Media and Subtitles
- Endpoints:
  - `GET /api/video/files/{file_id}/stream`
  - `GET /api/video/files/{file_id}/subtitle/{index}`
- Purpose: Serve downloaded video files and subtitle contents.
- Behavior:
  - Streams the first matching video file found in the media directory.
  - Reads subtitle files by index among discovered `.srt`, `.vtt`, and `.ass` files.
  - Returns structured subtitle payload with name, content, and extension.

```mermaid
flowchart TD
StartMedia(["GET /files/{file_id}/stream"]) --> CheckDir["Check media/<file_id> exists"]
CheckDir --> FindVideo["Find first *.mp4/*.mkv/*.webm"]
FindVideo --> HasVideo{"Found video?"}
HasVideo --> |No| ErrNoVideo["HTTP 404 No video file found"]
HasVideo --> |Yes| ReturnVideo["FileResponse(video)"]
StartSub(["GET /files/{file_id}/subtitle/{index}"]) --> CheckDirSub["Check media/<file_id> exists"]
CheckDirSub --> ListSubs["List *.srt/*.vtt/*.ass"]
ListSubs --> ValidIndex{"Index valid?"}
ValidIndex --> |No| ErrNotFound["HTTP 404 Subtitle not found"]
ValidIndex --> |Yes| ReadContent["Read UTF-8 content"]
ReadContent --> ReturnSub["Return {name, content, extension}"]
```

**Diagram sources**
- [video.py:216-260](file://platform/server/routers/video.py#L216-L260)

**Section sources**
- [video.py:216-260](file://platform/server/routers/video.py#L216-L260)

### AI Endpoints

#### Transcription Service
- Endpoint: `POST /api/ai/transcribe`
- Purpose: Extract audio from a media file, call Groq Whisper, generate synchronized SRT, and cache results.
- Behavior:
  - Validates input media path.
  - Checks disk cache for existing SRT based on file size and modification time.
  - Requires Groq API key; otherwise returns 503.
  - Extracts audio using ffmpeg to MP3 at 16kHz mono 32kbps.
  - Calls Groq Whisper with verbose JSON response format.
  - Parses segments into SRT lines with timestamps.
  - Writes SRT to cache directory and cleans up temporary audio file.

```mermaid
flowchart TD
Start(["POST /api/ai/transcribe"]) --> ValidatePath["Validate media_path exists"]
ValidatePath --> CacheCheck["Compute cache key and check .srt"]
CacheCheck --> Cached{"Cache hit?"}
Cached --> |Yes| ReturnCached["Return cached srt_content"]
Cached --> |No| CheckKey["Check GROQ_API_KEY"]
CheckKey --> Missing{"Key present?"}
Missing --> |No| ErrMissing["HTTP 503 GROQ_API_KEY not configured"]
Missing --> |Yes| ExtractAudio["ffmpeg extract audio to temp mp3"]
ExtractAudio --> CallWhisper["Call Groq Whisper verbose_json"]
CallWhisper --> ParseSRT["Parse segments to SRT"]
ParseSRT --> WriteCache["Write .srt to ai_subtitles cache"]
WriteCache --> Cleanup["Delete temp audio file"]
Cleanup --> ReturnNew["Return new srt_content"]
```

**Diagram sources**
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)

**Section sources**
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)

#### Translation Service
- Endpoint: `POST /api/ai/translate`
- Purpose: Translate English text to Chinese using AI providers with caching.
- Behavior:
  - Enforces maximum input length.
  - Checks database cache for previous translations.
  - Uses fallback chain across Ollama, MLX, Gemini, Deepseek, and Groq.
  - Stores successful translation in cache with expiration.

```mermaid
sequenceDiagram
participant Client as "Client"
participant API as "FastAPI"
participant AIRouter as "AI Router"
participant DB as "Database"
participant Fallback as "AI Fallback Chain"
Client->>API : POST /api/ai/translate
API->>AIRouter : translate(req)
AIRouter->>DB : check_cache("translate", text)
DB-->>AIRouter : cached?
alt Cached
AIRouter-->>Client : {translation, cached=True}
else Not cached
AIRouter->>Fallback : call_ai_fallback(prompt, system_prompt)
Fallback-->>AIRouter : translated text
AIRouter->>DB : write_cache("translate", text, result)
AIRouter-->>Client : {translation, cached=False}
end
```

**Diagram sources**
- [ai.py:378-400](file://platform/server/routers/ai.py#L378-L400)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)

**Section sources**
- [ai.py:378-400](file://platform/server/routers/ai.py#L378-L400)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)

#### Additional AI Capabilities
- Collocation detection: `POST /api/ai/detect-collocations`
- Cloze exercise generation: `POST /api/ai/generate-cloze`
- Example sentence generation: `POST /api/ai/generate-examples`
- Word lookup: `POST /api/ai/lookup-word`
- Tutor chat: `POST /api/ai/tutor-chat`
- Mistake analysis: `POST /api/ai/analyze-mistakes`
- Dictation generation: `POST /api/ai/generate-dictation`
- Chunk evaluation: `POST /api/ai/evaluate-chunk`
- Memo template generation: `POST /api/ai/generate-memo-template`
- Grammar analysis: `POST /api/ai/analyze-grammar`

All these endpoints follow similar patterns:
- Input validation and length limits
- Database-backed caching with TTL
- Fallback chain across multiple AI providers
- Robust JSON parsing and error handling

**Section sources**
- [ai.py:402-474](file://platform/server/routers/ai.py#L402-L474)
- [ai.py:477-518](file://platform/server/routers/ai.py#L477-L518)
- [ai.py:521-598](file://platform/server/routers/ai.py#L521-L598)
- [ai.py:656-748](file://platform/server/routers/ai.py#L656-L748)
- [ai.py:751-809](file://platform/server/routers/ai.py#L751-L809)
- [ai.py:812-868](file://platform/server/routers/ai.py#L812-L868)
- [ai.py:911-974](file://platform/server/routers/ai.py#L911-L974)
- [ai.py:977-1063](file://platform/server/routers/ai.py#L977-L1063)
- [ai.py:1087-1155](file://platform/server/routers/ai.py#L1087-L1155)

### Subtitle Parsing and Synchronization

#### Supported Formats
- SRT: Standard subtitle format with numeric indices and timestamp ranges.
- VTT: WebVTT format with optional header and cue settings.
- ASS: Advanced SubStation Alpha format supporting bilingual cues.

#### Parsing Logic
- SRT parsing:
  - Handles standard entries, multi-line text, HTML tag stripping, entity conversion, and malformed time skipping.
- VTT parsing:
  - Skips WEBVTT header and metadata, strips cue settings, and handles missing cues gracefully.
- ASS parsing:
  - Extracts bilingual cues where native translation precedes English text within dialogue lines.

#### Synchronization
- SRT generation from Whisper segments:
  - Converts start/end times to SRT timestamp format.
  - Generates sequential numbering and trims whitespace.
  - Handles single-segment fallback when no segments are present.

```mermaid
classDiagram
class SubtitleParser {
+parseSrt(content) list
+parseVtt(content) list
+parseFromContent(content, ext) list
+parseAss(content) list
}
class Cue {
+string id
+Duration start
+Duration end
+string text
+string nativeTranslation
}
SubtitleParser --> Cue : "produces"
```

**Diagram sources**
- [subtitle_parser_test.dart:6-91](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L6-L91)
- [subtitle_parser_test.dart:93-158](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L93-L158)
- [subtitle_parser_test.dart:160-195](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L160-L195)
- [subtitle_parser_test.dart:197-240](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L197-L240)

**Section sources**
- [subtitle_parser_test.dart:6-91](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L6-L91)
- [subtitle_parser_test.dart:93-158](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L93-L158)
- [subtitle_parser_test.dart:160-195](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L160-L195)
- [subtitle_parser_test.dart:197-240](file://platform/plugins/english_listening/test/subtitle_parser_test.dart#L197-L240)
- [ai.py:157-180](file://platform/server/routers/ai.py#L157-L180)

## Dependency Analysis
The system has clear separation between HTTP routing, external tool orchestration, and AI service integration.

```mermaid
graph LR
Main["main.py"] --> Video["routers/video.py"]
Main --> AI["routers/ai.py"]
Video --> YtDlp["yt-dlp"]
Video --> FS["filesystem"]
AI --> FFmpeg["ffmpeg"]
AI --> Groq["Groq Whisper"]
AI --> Providers["Ollama/Gemini/Deepseek/MLX"]
AI --> DB["SQLAlchemy AsyncSession"]
```

**Diagram sources**
- [main.py:16-37](file://platform/server/main.py#L16-L37)
- [video.py:18-260](file://platform/server/routers/video.py#L18-L260)
- [ai.py:20-1155](file://platform/server/routers/ai.py#L20-L1155)

**Section sources**
- [main.py:16-37](file://platform/server/main.py#L16-L37)
- [video.py:18-260](file://platform/server/routers/video.py#L18-L260)
- [ai.py:20-1155](file://platform/server/routers/ai.py#L20-L1155)

## Performance Considerations
- Background tasks: Use asynchronous coroutines for long-running downloads and transcription jobs to avoid blocking request handlers.
- Streaming progress: Implement Server-Sent Events for real-time progress updates during lengthy operations.
- Caching:
  - Disk cache for transcription outputs reduces redundant API calls.
  - Database cache for AI responses improves throughput and reduces latency.
- Audio extraction:
  - Downsample to 16kHz mono MP3 to minimize bandwidth and processing time for Whisper.
- File I/O:
  - Organize media files by deterministic file IDs to avoid collisions and simplify cleanup.
- External tool timeouts:
  - Set explicit timeouts for yt-dlp and HTTP clients to prevent hanging processes.
- Concurrency:
  - Avoid global locks where possible; use in-memory task trackers carefully and consider persistence for production.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Unsupported URL format:
  - Ensure URLs match supported platforms (Bilibili, YouTube, Douyin, TikTok, Xiaohongshu).
- yt-dlp not installed:
  - Install yt-dlp and ensure it is accessible via the configured Python executable.
- Groq API key missing:
  - Configure `GROQ_API_KEY` environment variable to enable transcription.
- AI service unavailable:
  - Verify API keys and network connectivity for Ollama, Gemini, Deepseek, MLX, and Groq.
- Subtitle not found:
  - Confirm that subtitles were downloaded and the index is within range.
- Task not found:
  - Check that the task ID is valid and still active in memory.

Error handling patterns:
- HTTP exceptions with descriptive messages for client errors.
- Runtime exceptions wrapped in 503 responses for service unavailability.
- JSON parsing errors caught and reported with context.

**Section sources**
- [video.py:104-133](file://platform/server/routers/video.py#L104-L133)
- [video.py:136-194](file://platform/server/routers/video.py#L136-L194)
- [video.py:196-260](file://platform/server/routers/video.py#L196-L260)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [ai.py:378-400](file://platform/server/routers/ai.py#L378-L400)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)

## Conclusion
The Video Processing API provides a comprehensive set of endpoints for downloading media, extracting and serving subtitles, performing AI-powered transcription, and leveraging multiple AI providers for language tasks. It emphasizes robust error handling, caching, and streaming progress for long-running operations. For production deployments, consider persisting task state, implementing rate limiting, and adding automated cleanup for temporary and cached files.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Batch Processing Workflows
- Batch download:
  - Iterate over a list of URLs, invoking `/api/video/download` for each and collecting task IDs.
  - Poll `/api/video/progress/{task_id}` or subscribe to `/api/video/progress/{task_id}/stream` to track completion.
  - After completion, retrieve subtitles via `/api/video/files/{file_id}/subtitle/{index}` and process them in parallel.
- Batch transcription:
  - For local media files, call `/api/ai/transcribe` sequentially or concurrently depending on resource constraints.
  - Leverage disk cache to avoid reprocessing unchanged files.
- Batch AI tasks:
  - Group requests to `/api/ai/translate`, `/api/ai/detect-collocations`, etc., and handle caching responses efficiently.

### Integration with External AI Services
- Groq Whisper:
  - Used for high-quality speech-to-text with verbose JSON output.
- Ollama, Gemini, Deepseek, MLX:
  - Provide fallback chat completions for translation, collocation detection, example generation, and other language tasks.
- Configuration:
  - Set appropriate API keys and base URLs in environment variables.
  - Monitor provider availability and implement retries with exponential backoff.

[No sources needed since this section provides general guidance]