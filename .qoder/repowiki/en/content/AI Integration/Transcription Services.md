# Transcription Services

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [config.py](file://platform/server/config.py)
- [database.py](file://platform/server/database.py)
- [ai.py](file://platform/server/routers/ai.py)
- [video.py](file://platform/server/routers/video.py)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)
- [player_initializer.dart](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart)
- [subtitle_parser.dart](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart)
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
This document explains the automatic transcription system that uses Whisper AI to generate subtitles from uploaded or downloaded video/audio content. It covers the full pipeline from media ingestion to subtitle generation, supported formats, language handling, accuracy optimization techniques, subtitle format conversion and time synchronization, batch processing, progress tracking, error recovery, performance tuning, memory management for large files, and integration with the Flutter playback system for real-time subtitle display.

The system consists of:
- A FastAPI backend that orchestrates media downloads, audio extraction, Whisper transcription via Groq, SRT generation, caching, and subtitle serving.
- A Flutter client that integrates with the backend, loads subtitles, and renders them synchronized with playback.

**Section sources**
- [README.md:5-24](file://README.md#L5-L24)
- [README.md:64-70](file://README.md#L64-L70)

## Project Structure
At a high level:
- Backend (FastAPI):
  - Media download and metadata parsing using yt-dlp.
  - Audio extraction using ffmpeg.
  - Whisper transcription via Groq API.
  - SRT generation and file-based caching.
  - Subtitle retrieval endpoints.
- Frontend (Flutter):
  - Service layer calling backend transcription and cache endpoints.
  - Player initialization that loads local, remote, or AI-generated subtitles.
  - Subtitle parser supporting SRT, VTT, ASS/SSA.

```mermaid
graph TB
Client["Flutter Client<br/>Player + AIService"] --> API["FastAPI Backend<br/>/api/video, /api/ai"]
API --> YTDL["yt-dlp<br/>Download & Metadata"]
API --> FF["ffmpeg<br/>Audio Extraction"]
API --> GROQ["Groq Whisper API<br/>whisper-large-v3"]
API --> Cache["File Cache<br/>ai_subtitles/*.srt"]
API --> DB["SQLite<br/>AI Cache Table"]
Client --> Parser["SubtitleParser<br/>SRT/VTT/ASS"]
```

**Diagram sources**
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:601-653](file://platform/server/routers/ai.py#L601-L653)
- [ai_service.dart:102-136](file://platform/plugins/english_listening/lib/services/ai_service.dart#L102-L136)
- [subtitle_parser.dart:320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)

**Section sources**
- [README.md:5-24](file://README.md#L5-L24)
- [video.py:18-23](file://platform/server/routers/video.py#L18-L23)
- [ai.py:20-25](file://platform/server/routers/ai.py#L20-L25)

## Core Components
- Media Ingestion and Download:
  - Parses platform URLs, detects platforms, and downloads videos with optional subtitles using yt-dlp.
  - Tracks task progress and returns paths to downloaded media and subtitles.
- Audio Extraction:
  - Converts input media to a mono 16 kHz MP3 stream optimized for Whisper transcription.
- Whisper Transcription:
  - Calls Groq’s Whisper endpoint with verbose JSON response containing segments and timestamps.
  - Converts Whisper output into SRT format.
- Caching:
  - File-based SRT cache keyed by media path hash.
  - Database-backed cache for other AI tasks.
- Subtitle Serving:
  - Endpoints to retrieve generated or downloaded subtitles by index.
- Flutter Integration:
  - Checks server-side subtitle cache before transcription.
  - Loads subtitles and parses them for playback.

**Section sources**
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:601-653](file://platform/server/routers/ai.py#L601-L653)
- [ai_service.dart:102-136](file://platform/plugins/english_listening/lib/services/ai_service.dart#L102-L136)

## Architecture Overview
The transcription workflow connects multiple services and tools:

```mermaid
sequenceDiagram
participant UI as "Flutter UI"
participant AIS as "AIService"
participant API as "FastAPI /api/ai"
participant FS as "File System Cache"
participant FF as "ffmpeg"
participant G as "Groq Whisper API"
UI->>AIS : transcribeAudio(mediaPath)
AIS->>API : POST /api/ai/transcribe {media_path}
API->>FS : Check cache key
alt Cached SRT exists
API-->>AIS : srt_content (cached=true)
AIS-->>UI : SRT string
else No cache
API->>FF : Extract audio to MP3
FF-->>API : audio_path
API->>G : whisper-large-v3 verbose_json
G-->>API : segments + timestamps
API->>API : _parse_whisper_to_srt()
API->>FS : Write .srt cache
API-->>AIS : srt_content (cached=false)
AIS-->>UI : SRT string
end
```

**Diagram sources**
- [ai_service.dart:120-136](file://platform/plugins/english_listening/lib/services/ai_service.dart#L120-L136)
- [ai.py:614-653](file://platform/server/routers/ai.py#L614-L653)
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:157-180](file://platform/server/routers/ai.py#L157-L180)

## Detailed Component Analysis

### Media Ingestion and Download Pipeline
- URL Parsing and Platform Detection:
  - Recognizes Bilibili, YouTube, Douyin, TikTok, Xiaohongshu URLs.
- Download Orchestration:
  - Uses yt-dlp to fetch best available video/audio streams up to 720p.
  - Optionally writes subtitles and auto-captions in specified languages and converts to SRT.
- Progress Tracking:
  - Returns a task ID; supports polling and streaming progress updates.
- Output Discovery:
  - Scans output directory for video and subtitle files (.mp4, .mkv, .webm, .srt, .vtt, .ass).

```mermaid
flowchart TD
Start(["POST /api/video/download"]) --> Detect["Detect Platform"]
Detect --> Valid{"Valid URL?"}
Valid --> |No| Error["Return 400 Unsupported URL"]
Valid --> |Yes| CreateTask["Create Task ID + Output Dir"]
CreateTask --> RunYTDL["Run yt-dlp with subs + convert-subs srt"]
RunYTDL --> Success{"Exit Code == 0?"}
Success --> |No| Fail["Mark Task Failed"]
Success --> |Yes| ScanFiles["Scan Video/Subtitle Files"]
ScanFiles --> Done["Mark Task Done + Return Paths"]
```

**Diagram sources**
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)

**Section sources**
- [video.py:27-33](file://platform/server/routers/video.py#L27-L33)
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)

### Audio Extraction and Whisper Transcription
- Audio Extraction:
  - Invokes ffmpeg to extract audio to a temporary MP3 at 16 kHz mono, 32 kbps bitrate.
- Whisper API Call:
  - Sends audio to Groq Whisper endpoint with model whisper-large-v3 and verbose_json response.
- SRT Generation:
  - Parses segments and timestamps from Whisper JSON to produce SRT lines.
- Caching:
  - Writes generated SRT to ai_subtitles directory keyed by media path hash.
- Error Handling:
  - Raises HTTP 503 on missing configuration or transcription failures.

```mermaid
flowchart TD
Entry(["POST /api/ai/transcribe"]) --> Validate["Validate media_path exists"]
Validate --> CacheCheck["Compute cache key + check .srt"]
CacheCheck --> Hit{"Cache hit?"}
Hit --> |Yes| ReturnCached["Return cached SRT"]
Hit --> |No| CheckKey["Check GROQ_API_KEY"]
CheckKey --> Missing{"Key present?"}
Missing --> |No| ErrConfig["HTTP 503 missing key"]
Missing --> |Yes| Extract["ffmpeg extract audio"]
Extract --> Whisper["Call Groq Whisper verbose_json"]
Whisper --> Parse["Parse segments -> SRT"]
Parse --> Save["Write .srt cache"]
Save --> ReturnNew["Return new SRT"]
```

**Diagram sources**
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:601-653](file://platform/server/routers/ai.py#L601-L653)

**Section sources**
- [ai.py:143-197](file://platform/server/routers/ai.py#L143-L197)
- [ai.py:614-653](file://platform/server/routers/ai.py#L614-L653)

### Subtitle Format Conversion and Time Synchronization
- Supported Formats:
  - SRT, VTT, ASS/SSA are parsed and normalized into internal cue objects.
- Time Synchronization:
  - Post-processing sorts cues by start time, removes short duplicates, merges progressive cues, and fixes overlapping intervals by nudging start times forward.
- Bilingual Splitting:
  - Heuristics split English and native text based on CJK character ratio.

```mermaid
flowchart TD
Input["Subtitle Content"] --> DetectExt["Detect Extension"]
DetectExt --> Parse["Parse SRT/VTT/ASS"]
Parse --> Normalize["Normalize Text + Strip Tags"]
Normalize --> Sort["Sort by Start Time"]
Sort --> Dedup["Remove Short Duplicates"]
Dedup --> Merge["Merge Progressive Cues"]
Merge --> FixOverlap["Fix Overlaps (+10ms)"]
FixOverlap --> Output["Cue List for Playback"]
```

**Diagram sources**
- [subtitle_parser.dart:320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [subtitle_parser.dart:345-378](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L378)
- [subtitle_parser.dart:380-434](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L380-L434)

**Section sources**
- [subtitle_parser.dart:6-55](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L6-L55)
- [subtitle_parser.dart:57-141](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L57-L141)
- [subtitle_parser.dart:143-204](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L143-L204)
- [subtitle_parser.dart:320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [subtitle_parser.dart:345-434](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L434)

### Flutter Playback Integration
- Subtitle Loading Strategy:
  - If local content/path provided, parse directly.
  - Otherwise, attempt AI transcription:
    - First check server-side cache.
    - If not cached, call transcription endpoint.
    - On failure, fall back to sample subtitles.
- CEFR Detection:
  - After loading cues, detect CEFR tokens for vocabulary highlighting.

```mermaid
sequenceDiagram
participant UI as "Flutter Player"
participant PI as "PlayerInitializer"
participant AIS as "AIService"
participant API as "FastAPI /api/ai"
UI->>PI : initAll()
PI->>PI : Load CEFR dictionary
alt Local subtitle content/path
PI->>PI : Parse subtitles
else AI subtitles
PI->>AIS : checkAISubtitleCache(mediaPath)
AIS->>API : GET /api/ai/subtitle-cache
API-->>AIS : cached? + srt_content?
alt Cached
AIS-->>PI : srt_content
PI->>PI : Parse SRT
else Not cached
PI->>AIS : transcribeAudio(mediaPath)
AIS->>API : POST /api/ai/transcribe
API-->>AIS : srt_content
AIS-->>PI : srt_content
PI->>PI : Parse SRT
end
end
PI-->>UI : Cues loaded + Source set
```

**Diagram sources**
- [player_initializer.dart:48-100](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart#L48-L100)
- [player_initializer.dart:102-133](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart#L102-L133)
- [ai_service.dart:102-136](file://platform/plugins/english_listening/lib/services/ai_service.dart#L102-L136)

**Section sources**
- [player_initializer.dart:48-100](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart#L48-L100)
- [player_initializer.dart:102-133](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart#L102-L133)
- [ai_service.dart:102-136](file://platform/plugins/english_listening/lib/services/ai_service.dart#L102-L136)

### Batch Processing and Progress Tracking
- Batch Downloads:
  - Each download request spawns an asynchronous task; tasks are tracked in-memory with status and progress.
- Streaming Progress:
  - SSE endpoint streams task state until completion or failure.
- Subtitle Retrieval:
  - Endpoint serves subtitle files by index after download completes.

```mermaid
flowchart TD
Req["POST /api/video/download"] --> Spawn["Spawn Background Task"]
Spawn --> Track["Update Task Status/Progress"]
Track --> Stream["GET /progress/{id}/stream"]
Stream --> Poll["Client polls or subscribes"]
Poll --> Done{"Status done/failed?"}
Done --> |No| Poll
Done --> |Yes| Serve["GET /files/{id}/subtitle/{index}"]
```

**Diagram sources**
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)
- [video.py:216-237](file://platform/server/routers/video.py#L216-L237)

**Section sources**
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)
- [video.py:196-213](file://platform/server/routers/video.py#L196-L213)
- [video.py:216-237](file://platform/server/routers/video.py#L216-L237)

### Language Detection Capabilities
- Whisper Model:
  - Uses whisper-large-v3 via Groq API with verbose_json response including segment-level timestamps and text.
- Language Handling:
  - The backend does not explicitly enforce a source language; Whisper infers language from audio content.
  - For downloaded platform subtitles, the system requests English and Simplified Chinese captions when available.

**Section sources**
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [video.py:166-169](file://platform/server/routers/video.py#L166-L169)

### Accuracy Optimization Techniques
- Audio Preprocessing:
  - Mono 16 kHz MP3 extraction reduces noise and aligns with Whisper’s expected input characteristics.
- Model Selection:
  - whisper-large-v3 is used for higher transcription accuracy.
- Response Format:
  - verbose_json provides segment boundaries enabling precise SRT generation.
- Subtitle Post-processing:
  - Removes short duplicates, merges progressive cues, and fixes overlaps to improve readability and timing.

**Section sources**
- [ai.py:143-154](file://platform/server/routers/ai.py#L143-L154)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [subtitle_parser.dart:345-434](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L434)

### Subtitle Format Conversion Details
- SRT Generation:
  - Maps Whisper segment start/end times to SRT timestamp format HH:MM:SS,mmm.
- Supported Formats:
  - SRT, VTT, ASS/SSA are parsed and normalized.
- Time Sync Algorithm:
  - Sorting, duplicate removal, progressive merging, overlap correction.

**Section sources**
- [ai.py:157-180](file://platform/server/routers/ai.py#L157-L180)
- [subtitle_parser.dart:320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [subtitle_parser.dart:345-434](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L345-L434)

### Memory Management for Large Files
- Temporary Audio Files:
  - ffmpeg extracts audio to a temp file which is deleted after transcription.
- Streaming Responses:
  - Media streaming avoids loading entire files into memory.
- In-Memory Task Map:
  - Download tasks are tracked in a process-local dictionary; consider persistence for long-running servers.

**Section sources**
- [ai.py:637-653](file://platform/server/routers/ai.py#L637-L653)
- [video.py:240-260](file://platform/server/routers/video.py#L240-L260)
- [video.py:25-26](file://platform/server/routers/video.py#L25-L26)

### Configuration and Environment
- API Keys and Base URLs:
  - Groq API key required for Whisper transcription.
  - Optional Ollama, Gemini, DeepSeek, MLX base URLs/models for other AI features.
- Database:
  - SQLite async engine configured via settings.

**Section sources**
- [config.py:6-20](file://platform/server/config.py#L6-L20)
- [database.py:10-11](file://platform/server/database.py#L10-L11)

## Dependency Analysis
```mermaid
graph LR
AIS["AIService (Flutter)"] --> API_Ai["/api/ai (FastAPI)"]
AIS --> API_Video["/api/video (FastAPI)"]
API_Ai --> Config["Settings (.env)"]
API_Ai --> DB["SQLite (AI Cache)"]
API_Ai --> FF["ffmpeg"]
API_Ai --> Groq["Groq Whisper API"]
API_Video --> YTDL["yt-dlp"]
```

**Diagram sources**
- [ai_service.dart:102-136](file://platform/plugins/english_listening/lib/services/ai_service.dart#L102-L136)
- [ai.py:16-18](file://platform/server/routers/ai.py#L16-L18)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)

**Section sources**
- [ai_service.dart:102-136](file://platform/plugins/english_listening/lib/services/ai_service.dart#L102-L136)
- [ai.py:16-18](file://platform/server/routers/ai.py#L16-L18)
- [video.py:136-193](file://platform/server/routers/video.py#L136-L193)

## Performance Considerations
- Transcription Latency:
  - Network latency to Groq dominates; consider caching repeated media paths.
- Audio Quality vs Size:
  - 16 kHz mono MP3 balances Whisper accuracy and upload size.
- Subtitle Parsing Efficiency:
  - Post-processing ensures stable timing and reduces redundant cues.
- Concurrency:
  - Use background tasks for downloads; avoid blocking the main event loop.
- Caching Strategy:
  - File-based SRT cache reduces repeated transcription; database cache for other AI responses.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Missing Groq API Key:
  - The transcription endpoint returns HTTP 503 if GROQ_API_KEY is not configured.
- Audio Extraction Failure:
  - ffmpeg errors are propagated as HTTP 503 with stderr snippet.
- Whisper API Errors:
  - Non-200 responses raise runtime errors; ensure network connectivity and valid credentials.
- Subtitle Parsing Issues:
  - Ensure correct extension; parser auto-detects WEBVTT, ASS headers, otherwise defaults to SRT.
- Playback Fallback:
  - If AI transcription fails, the player falls back to sample subtitles to keep the UI functional.

**Section sources**
- [ai.py:631-653](file://platform/server/routers/ai.py#L631-L653)
- [ai.py:183-197](file://platform/server/routers/ai.py#L183-L197)
- [subtitle_parser.dart:320-343](file://platform/plugins/english_listening/lib/services/subtitle_parser.dart#L320-L343)
- [player_initializer.dart:120-133](file://platform/plugins/english_listening/lib/screens/player/player_initializer.dart#L120-L133)

## Conclusion
The automatic transcription system combines robust media ingestion, efficient audio preprocessing, Whisper-powered transcription, and resilient subtitle parsing to deliver synchronized subtitles for playback. It leverages file and database caching to optimize performance, supports multiple subtitle formats, and integrates seamlessly with the Flutter player. Proper configuration of environment variables and external tools (ffmpeg, yt-dlp) is essential for reliable operation.

[No sources needed since this section summarizes without analyzing specific files]