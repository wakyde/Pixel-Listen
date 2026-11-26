# Vocabulary Detection & Flashcard Generation

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [ai.py](file://platform/server/routers/ai.py)
- [flashcards.py](file://platform/server/routers/flashcards.py)
- [constants.dart](file://platform/plugins/english_listening/lib/constants.dart)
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
This document explains the AI-powered vocabulary detection and automated flashcard generation system. It covers how key terms, phrases, and expressions are extracted from transcribed content, how question-answer pairs are generated, how difficulty is assessed, and how spaced repetition scheduling works using an SM2-inspired algorithm. It also documents integration points with external AI providers, caching strategies, scoring and retention tracking, customization options for filtering and templates, and performance considerations for large vocabulary sets.

The project provides a media-first learning experience with subtitle transcription, translation, grammar analysis, and Anki export capabilities. The server exposes REST endpoints for AI tasks (translation, collocation detection, cloze generation, examples, word lookup, dictation, tutor chat) and manages flashcards with review scheduling.

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)

## Project Structure
At a high level, the relevant parts of the codebase include:
- Server-side API routers for AI features and flashcard management
- A Flutter plugin that defines constants and UI-related configuration for language learning
- Shared assets such as vocabulary lists and collocations used by the English listening plugin

```mermaid
graph TB
subgraph "Server"
AI["AI Router<br/>Translation, Collocations, Cloze,<br/>Examples, Lookup, Transcribe"]
FC["Flashcards Router<br/>CRUD, Due Cards, Review"]
end
subgraph "Flutter Plugin"
Const["Constants<br/>CategoryType, PlatformName,<br/>IconName, PlayerConstants"]
end
Client["Client Apps"] --> AI
Client --> FC
Const --> Client
```

**Diagram sources**
- [ai.py:1-800](file://platform/server/routers/ai.py#L1-L800)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [constants.dart:1-51](file://platform/plugins/english_listening/lib/constants.dart#L1-L51)

**Section sources**
- [ai.py:1-800](file://platform/server/routers/ai.py#L1-L800)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [constants.dart:1-51](file://platform/plugins/english_listening/lib/constants.dart#L1-L51)

## Core Components
- AI Router: Provides endpoints for translation, collocation detection, cloze generation, example sentence generation, word lookup, audio transcription, tutor chat, mistake analysis, and dictation generation. It integrates multiple AI backends (Ollama, MLX, Gemini, DeepSeek, Groq) with a fallback chain and caches results to reduce repeated calls.
- Flashcards Router: Implements CRUD operations for flashcards, due-card retrieval, and spaced repetition reviews using an SM2-like algorithm. It tracks intervals, ease factors, review counts, and next review dates.
- Flutter Constants: Define shared constants for categories, platforms, icons, and player behavior used across the English listening plugin.

Key responsibilities:
- Vocabulary extraction via AI-driven collocation detection and word lookup
- Question-answer pair generation through cloze exercises and example sentences
- Difficulty assessment via spaced repetition parameters (interval, ease factor)
- Scheduling via next_review_at derived from interval and current time
- Scoring and retention tracking via review_count and ease_factor

**Section sources**
- [ai.py:1-800](file://platform/server/routers/ai.py#L1-L800)
- [flashcards.py:1-277](file://platform/server/routers/flashcards.py#L1-L277)
- [constants.dart:1-51](file://platform/plugins/english_listening/lib/constants.dart#L1-L51)

## Architecture Overview
The system follows a client-server architecture where clients call server endpoints to perform AI-driven vocabulary tasks and manage flashcards. The AI router orchestrates calls to multiple LLM providers and caches responses. The flashcards router persists card state and schedules reviews.

```mermaid
sequenceDiagram
participant Client as "Client App"
participant AIServer as "AI Router"
participant Provider as "LLM Providers"
participant Cache as "DB Cache"
participant FCServer as "Flashcards Router"
participant DB as "Database"
Client->>AIServer : POST /api/ai/detect-collocations
AIServer->>Cache : Check cache
alt cached
Cache-->>AIServer : JSON result
else not cached
AIServer->>Provider : Call fallback chain
Provider-->>AIServer : Parsed JSON
AIServer->>Cache : Write cache
end
AIServer-->>Client : Collocations
Client->>FCServer : POST /api/flashcards
FCServer->>DB : Create flashcard
FCServer-->>Client : FlashcardResponse
Client->>FCServer : POST /api/flashcards/{id}/review
FCServer->>DB : Update interval/ease_factor/next_review_at
FCServer-->>Client : ReviewResponse
```

**Diagram sources**
- [ai.py:402-437](file://platform/server/routers/ai.py#L402-L437)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

## Detailed Component Analysis

### AI-Powered Vocabulary Detection
The vocabulary detection pipeline identifies key terms, phrases, and expressions from text or subtitles:
- Translation endpoint supports translating text to target languages with caching.
- Collocation detection endpoint extracts phrasal verbs, idioms, and fixed expressions with indices and meanings.
- Word lookup endpoint returns phonetics, senses, examples, collocations, and confusable words.
- Example generation endpoint produces contextual sentences for a given word.
- Cloze generation endpoint creates fill-in-the-blank exercises based on collocations and original sentences.

```mermaid
flowchart TD
Start(["Input Text"]) --> Translate["Translate if needed"]
Translate --> DetectCollocations["Detect Collocations"]
DetectCollocations --> ParseJSON["Parse JSON Response"]
ParseJSON --> EnrichLookup{"Need enrichment?"}
EnrichLookup --> |Yes| LookupWord["Lookup Word Details"]
EnrichLookup --> |No| GenerateCloze["Generate Cloze Exercise"]
LookupWord --> GenerateExamples["Generate Examples"]
GenerateExamples --> GenerateCloze
GenerateCloze --> Output(["Vocabulary Items + Exercises"])
```

**Diagram sources**
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)
- [ai.py:402-437](file://platform/server/routers/ai.py#L402-L437)
- [ai.py:440-474](file://platform/server/routers/ai.py#L440-L474)
- [ai.py:477-518](file://platform/server/routers/ai.py#L477-L518)
- [ai.py:521-598](file://platform/server/routers/ai.py#L521-L598)

**Section sources**
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)
- [ai.py:402-437](file://platform/server/routers/ai.py#L402-L437)
- [ai.py:440-474](file://platform/server/routers/ai.py#L440-L474)
- [ai.py:477-518](file://platform/server/routers/ai.py#L477-L518)
- [ai.py:521-598](file://platform/server/routers/ai.py#L521-L598)

### Flashcard Creation and Management
The flashcard system supports creating, updating, deleting, listing, and reviewing cards. Each card includes front/back text, hints, meanings, original context, media references, tags, source title, and flags indicating AI generation.

```mermaid
classDiagram
class FlashcardCreate {
+string front_text
+string front_hint
+string back_answer
+string back_meaning
+string back_original
+string media_file_path
+string media_file_id
+float media_time
+string cue_id
+string source_title
+string tags
+bool ai_generated
}
class FlashcardUpdate {
+string front_text
+string front_hint
+string back_answer
+string back_meaning
+string back_original
+string tags
}
class FlashcardResponse {
+string id
+string front_text
+string front_hint
+string back_answer
+string back_meaning
+string back_original
+string media_file_path
+string media_file_id
+float media_time
+string cue_id
+string source_title
+string tags
+int review_count
+datetime next_review_at
+float ease_factor
+bool ai_generated
+datetime created_at
+datetime updated_at
}
class FlashcardReviewResponse {
+string id
+string flashcard_id
+int rating
+datetime reviewed_at
}
FlashcardCreate --> FlashcardResponse : "creates"
FlashcardUpdate --> FlashcardResponse : "updates"
FlashcardReviewResponse --> FlashcardResponse : "reviews"
```

**Diagram sources**
- [flashcards.py:15-63](file://platform/server/routers/flashcards.py#L15-L63)
- [flashcards.py:65-74](file://platform/server/routers/flashcards.py#L65-L74)

**Section sources**
- [flashcards.py:15-63](file://platform/server/routers/flashcards.py#L15-L63)
- [flashcards.py:65-74](file://platform/server/routers/flashcards.py#L65-L74)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)
- [flashcards.py:167-191](file://platform/server/routers/flashcards.py#L167-L191)
- [flashcards.py:194-209](file://platform/server/routers/flashcards.py#L194-L209)

### Spaced Repetition Scheduling (SM2-Inspired)
The review endpoint implements an SM2-like algorithm:
- Ratings: 0 (forget), 1 (hard), 2 (good), 3 (easy)
- Interval updates depend on current interval and ease factor
- Ease factor adjustments penalize poor performance and reward good performance
- Next review date is computed by adding the new interval (in days) to the current day at midnight

```mermaid
flowchart TD
Start(["Review Request"]) --> ValidateRating["Validate Rating (0-3)"]
ValidateRating --> LoadCard["Load Card State"]
LoadCard --> ComputeInterval["Compute New Interval"]
ComputeInterval --> AdjustEase["Adjust Ease Factor"]
AdjustEase --> SetNextReview["Set next_review_at = now + interval(days)"]
SetNextReview --> RecordReview["Record Review Entry"]
RecordReview --> End(["Return ReviewResponse"])
```

**Diagram sources**
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

**Section sources**
- [flashcards.py:211-272](file://platform/server/routers/flashcards.py#L211-L272)

### Audio Transcription Pipeline
Transcription uses an external provider (Groq Whisper) with local caching:
- Extracts audio from media files
- Calls provider API with verbose JSON response
- Parses segments into SRT format
- Caches SRT content keyed by media file metadata

```mermaid
sequenceDiagram
participant Client as "Client App"
participant AIServer as "AI Router"
participant FS as "File System"
participant Provider as "Groq Whisper"
Client->>AIServer : POST /api/ai/transcribe
AIServer->>FS : Check cache path
alt cached
FS-->>AIServer : SRT content
AIServer-->>Client : TranscribeResponse(cached=true)
else not cached
AIServer->>FS : Extract audio
AIServer->>Provider : Transcribe audio
Provider-->>AIServer : Segments JSON
AIServer->>AIServer : Parse to SRT
AIServer->>FS : Write SRT cache
AIServer-->>Client : TranscribeResponse(cached=false)
end
```

**Diagram sources**
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)
- [ai.py:143-180](file://platform/server/routers/ai.py#L143-L180)

**Section sources**
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)
- [ai.py:143-180](file://platform/server/routers/ai.py#L143-L180)

### Tutor Chat and Mistake Analysis
Tutor chat provides contextual explanations for learner questions using surrounding subtitles. Mistake analysis identifies patterns in dictation errors and suggests targeted practice.

```mermaid
flowchart TD
Start(["Tutor/Mistakes Input"]) --> ContextBuild["Build Context Subtitles"]
ContextBuild --> PromptGen["Generate Prompt + System Prompt"]
PromptGen --> CallFallback["Call AI Fallback Chain"]
CallFallback --> ParseResult["Parse Result"]
ParseResult --> Return(["Answer/Suggestions"])
```

**Diagram sources**
- [ai.py:705-748](file://platform/server/routers/ai.py#L705-L748)
- [ai.py:751-800](file://platform/server/routers/ai.py#L751-L800)

**Section sources**
- [ai.py:705-748](file://platform/server/routers/ai.py#L705-L748)
- [ai.py:751-800](file://platform/server/routers/ai.py#L751-L800)

### Customization Options
- Vocabulary filtering: Tags can be used to filter flashcards when listing or querying due cards.
- Flashcard templates: Front/back fields support hints, meanings, original context, and media references; AI-generated flag indicates automatic creation.
- Learning progression paths: Sorting by next_review, created_at, or source_title helps organize study sessions; due-card queries prioritize upcoming reviews.

**Section sources**
- [flashcards.py:77-98](file://platform/server/routers/flashcards.py#L77-L98)
- [flashcards.py:101-116](file://platform/server/routers/flashcards.py#L101-L116)
- [flashcards.py:139-164](file://platform/server/routers/flashcards.py#L139-L164)

## Dependency Analysis
The AI router depends on:
- Configuration settings for API keys and base URLs
- HTTP client libraries for calling external AI services
- Database models for caching AI responses and managing flashcards
- Authentication middleware for user-scoped operations

The flashcards router depends on:
- Database models for flashcards and reviews
- Authentication middleware for user-scoped operations
- Time utilities for computing next review dates

```mermaid
graph LR
AIServer["AI Router"] --> Config["Settings"]
AIServer --> HTTP["HTTP Client"]
AIServer --> DB["Database Models"]
AIServer --> Auth["Auth Middleware"]
FCServer["Flashcards Router"] --> DB
FCServer --> Auth
```

**Diagram sources**
- [ai.py:10-18](file://platform/server/routers/ai.py#L10-L18)
- [ai.py:16-18](file://platform/server/routers/ai.py#L16-L18)
- [flashcards.py:4-10](file://platform/server/routers/flashcards.py#L4-L10)

**Section sources**
- [ai.py:10-18](file://platform/server/routers/ai.py#L10-L18)
- [flashcards.py:4-10](file://platform/server/routers/flashcards.py#L4-L10)

## Performance Considerations
- Caching: Both AI responses and SRT transcripts are cached to reduce redundant computation and network calls. Cache keys are derived from inputs or media metadata.
- Concurrency: A global flag prevents overlapping transcription jobs.
- Provider fallback: Multiple AI providers are tried in sequence to improve reliability and reduce latency when some providers are unavailable.
- Query optimization: Due-card queries use indexed conditions on next_review_at and user_id to efficiently retrieve cards needing review.
- Large vocabulary sets: Use tag-based filtering and sorting to limit dataset size per operation; batch operations where possible.

Recommendations:
- Increase cache TTL for stable resources (e.g., translations, collocations).
- Implement pagination for large flashcard lists.
- Precompute due counts and expose them via dedicated endpoints.
- Monitor provider response times and adjust timeouts accordingly.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- AI service unavailable: Ensure API keys are configured for the selected provider(s). The fallback chain will attempt alternative providers.
- Parsing errors: Some providers may return non-JSON or wrapped content; the parser attempts to extract JSON blocks. If parsing fails, check provider output format.
- Media transcription failures: Verify ffmpeg availability and correct media paths. Check logs for extraction errors.
- Flashcard not found: Ensure the card exists and belongs to the authenticated user.

Operational checks:
- Validate input lengths and formats before calling AI endpoints.
- Inspect cache entries to confirm successful writes.
- Review error responses for status codes like 400, 404, 500, 503.

**Section sources**
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)
- [ai.py:402-437](file://platform/server/routers/ai.py#L402-L437)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)
- [flashcards.py:167-191](file://platform/server/routers/flashcards.py#L167-L191)
- [flashcards.py:194-209](file://platform/server/routers/flashcards.py#L194-L209)

## Conclusion
The system combines AI-driven vocabulary detection with robust flashcard management and spaced repetition scheduling. By leveraging multiple AI providers, caching, and structured data models, it delivers efficient learning workflows. Users can customize filters, templates, and progression paths while benefiting from optimized review timing and retention tracking. For large-scale usage, adopt caching, pagination, and batching strategies to maintain performance.

[No sources needed since this section summarizes without analyzing specific files]