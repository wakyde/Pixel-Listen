# Translation & Grammar Analysis

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [ai.py](file://platform/server/routers/ai.py)
- [ai_service.dart](file://platform/plugins/english_listening/lib/services/ai_service.dart)
- [collocations.json](file://platform/plugins/english_listening/assets/collocations.json)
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
This document explains the translation and grammar analysis features powered by AI models. It covers:
- Multi-language subtitle localization with context-aware translation and terminology consistency
- Grammar analysis including syntax checking, error detection, and correction suggestions
- Vocabulary enhancement with definitions, usage examples, and contextual explanations
- AI prompt engineering strategies for consistent results
- Response caching mechanisms to reduce latency and cost
- Quality assurance processes and customization options such as tone, strictness, and difficulty levels

The system integrates a Flutter plugin client that calls a FastAPI backend. The backend orchestrates multiple AI providers (Ollama, MLX, Gemini, DeepSeek, Groq) and caches responses for repeat requests. Subtitle transcription uses Whisper via Groq, while translation, vocabulary lookup, grammar analysis, and learning aids are provided through structured prompts and JSON-constrained outputs.

**Section sources**
- [README.md:25-31](file://README.md#L25-L31)

## Project Structure
At a high level:
- Flutter plugin exposes an AIService client that calls backend endpoints for translation, collocation detection, cloze generation, example generation, word lookup, tutor chat, mistake analysis, dictation generation, chunk evaluation, memo template generation, and grammar analysis.
- Backend router defines endpoints, request/response schemas, prompt templates, provider fallback logic, and caching.
- Local assets provide a curated list of collocations used alongside AI detection.

```mermaid
graph TB
subgraph "Flutter Plugin"
A["AIService<br/>HTTP client"]
end
subgraph "Backend Server"
B["FastAPI Router /api/ai/*"]
C["AI Provider Fallback<br/>Ollama / MLX / Gemini / DeepSeek / Groq"]
D["Caching Layer<br/>DB + File Cache"]
E["Whisper Transcription<br/>Groq API"]
end
A --> B
B --> C
B --> D
B --> E
```

**Diagram sources**
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [ai.py:20-26](file://platform/server/routers/ai.py#L20-L26)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)
- [ai.py:601-654](file://platform/server/routers/ai.py#L601-L654)

**Section sources**
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [ai.py:20-26](file://platform/server/routers/ai.py#L20-L26)

## Core Components
- Translation endpoint: translates text between languages with cached responses.
- Collocation detection: identifies phrasal verbs, idioms, and fixed expressions; returns positions and meanings.
- Cloze generation: creates fill-in-the-blank exercises from collocations and sentences.
- Example generation: produces natural bilingual example sentences for words.
- Word lookup: returns phonetics, senses, examples, collocations, and confusable words.
- Tutor chat: contextual Q&A about subtitles with surrounding context.
- Mistake analysis: detects patterns in dictation mistakes and provides suggestions.
- Dictation generation: generates practice sentences targeting weak patterns.
- Chunk evaluation: scores subtitle lines for memorization value.
- Memo template generation: builds flashcard templates focusing on key phrases.
- Grammar analysis: analyzes sentence structure, tense, difficulty, and learning notes.

**Section sources**
- [ai.py:28-128](file://platform/server/routers/ai.py#L28-L128)
- [ai.py:378-598](file://platform/server/routers/ai.py#L378-L598)
- [ai.py:656-809](file://platform/server/routers/ai.py#L656-L809)
- [ai.py:812-1063](file://platform/server/routers/ai.py#L812-L1063)
- [ai.py:1066-1155](file://platform/server/routers/ai.py#L1066-L1155)

## Architecture Overview
The translation and grammar analysis pipeline follows a consistent pattern:
1. Client sends a request to a specific /api/ai endpoint.
2. Server validates input and checks cache.
3. If not cached, server constructs a system prompt and user prompt.
4. Server calls AI providers in a defined fallback order.
5. On success, server parses JSON output, writes to cache, and returns structured data.
6. For transcription, audio is extracted and sent to Whisper via Groq; SRT content is cached on disk.

```mermaid
sequenceDiagram
participant Client as "Flutter AIService"
participant Server as "FastAPI Router"
participant Cache as "Cache (DB/File)"
participant Providers as "AI Providers"
participant Whisper as "Groq Whisper"
Client->>Server : POST /translate or /analyze-grammar
Server->>Cache : Check cache
alt Cached
Cache-->>Server : Response
Server-->>Client : Structured result
else Not cached
Server->>Providers : Call fallback chain
Providers-->>Server : JSON response
Server->>Cache : Write cache
Server-->>Client : Structured result
end
Note over Client,Whisper : Transcription path
Client->>Server : POST /transcribe
Server->>Server : Extract audio
Server->>Whisper : Send audio
Whisper-->>Server : Segments
Server->>Server : Parse to SRT
Server->>Cache : Save SRT file
Server-->>Client : SRT content
```

**Diagram sources**
- [ai_service.dart:24-44](file://platform/plugins/english_listening/lib/services/ai_service.dart#L24-L44)
- [ai_service.dart:309-325](file://platform/plugins/english_listening/lib/services/ai_service.dart#L309-L325)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)
- [ai.py:614-654](file://platform/server/routers/ai.py#L614-L654)

## Detailed Component Analysis

### Translation Endpoint
- Purpose: Translate text between source and target languages with tone/style preservation.
- Input validation: Rejects inputs longer than 5000 characters.
- Caching: Uses DB cache keyed by task type and input text.
- Prompt strategy: System prompt instructs accurate translation preserving tone; user prompt enforces returning only the translation.
- Fallback: Tries Ollama, MLX, Gemini, DeepSeek, then Groq.

```mermaid
flowchart TD
Start(["POST /translate"]) --> Validate["Validate length <= 5000"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached translation"]
CheckCache --> |Miss| BuildPrompt["Build system + user prompt"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> |Success| WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return fresh translation"]
CallFallback --> |Failure| Error503["Return 503 AI_SERVICE_UNAVAILABLE"]
```

**Diagram sources**
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:354-375](file://platform/server/routers/ai.py#L354-L375)

**Section sources**
- [ai.py:378-399](file://platform/server/routers/ai.py#L378-L399)

### Collocation Detection
- Purpose: Identify phrasal verbs, idioms, and fixed expressions with positions and meanings.
- Input validation: Rejects inputs longer than 5000 characters.
- Output format: JSON array of items with text, type, meaning, start_index, end_index.
- Parsing robustness: Strips markdown code fences and extracts JSON.

```mermaid
flowchart TD
Start(["POST /detect-collocations"]) --> Validate["Validate length <= 5000"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached collocations"]
CheckCache --> |Miss| BuildPrompt["Build teacher persona prompt"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON array"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return collocations"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:402-438](file://platform/server/routers/ai.py#L402-L438)

**Section sources**
- [ai.py:402-438](file://platform/server/routers/ai.py#L402-L438)
- [collocations.json:1-800](file://platform/plugins/english_listening/assets/collocations.json#L1-L800)

### Cloze Generation
- Purpose: Create fill-in-the-blank exercises for collocations within original sentences.
- Input validation: Requires collocation and original sentence.
- Output format: JSON with cloze_sentence and hint.
- Caching: Key includes both collocation and original sentence.

```mermaid
flowchart TD
Start(["POST /generate-cloze"]) --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached cloze"]
CheckCache --> |Miss| BuildPrompt["Teacher persona + JSON schema"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON object"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return cloze exercise"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:440-474](file://platform/server/routers/ai.py#L440-L474)

**Section sources**
- [ai.py:440-474](file://platform/server/routers/ai.py#L440-L474)

### Example Sentence Generation
- Purpose: Generate natural bilingual example sentences for a given word.
- Input validation: Word must be non-empty and <= 100 characters; count parameter controls number of examples.
- Output format: JSON array of bilingual examples.
- Contextual hints: Optional meaning parameter guides relevance.

```mermaid
flowchart TD
Start(["POST /generate-examples"]) --> Validate["Validate word length and count"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached examples"]
CheckCache --> |Miss| BuildPrompt["Teacher persona + JSON schema"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON array"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return examples"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:477-518](file://platform/server/routers/ai.py#L477-L518)

**Section sources**
- [ai.py:477-518](file://platform/server/routers/ai.py#L477-L518)

### Word Lookup
- Purpose: Provide comprehensive lexical information including phonetics, senses, examples, collocations, and confusable words.
- Input validation: Word must be non-empty and <= 100 characters.
- Output format: Strict JSON object with bilingual fields and lists.
- Parsing robustness: Handles model-specific tokens and strips markdown.

```mermaid
flowchart TD
Start(["POST /lookup-word"]) --> Validate["Validate word length"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached lookup"]
CheckCache --> |Miss| BuildPrompt["Lexicographer persona + strict JSON schema"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Extract JSON object"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return lexical data"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:521-598](file://platform/server/routers/ai.py#L521-L598)

**Section sources**
- [ai.py:521-598](file://platform/server/routers/ai.py#L521-L598)

### Tutor Chat
- Purpose: Answer learner questions about subtitles with surrounding context.
- Input validation: Question length <= 2000 characters.
- Context handling: Combines surrounding subtitles and current subtitle into context.
- Output: Natural language answer in Chinese with English examples.

```mermaid
flowchart TD
Start(["POST /tutor-chat"]) --> Validate["Validate question length"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached answer"]
CheckCache --> |Miss| BuildContext["Assemble context subtitles"]
BuildContext --> BuildPrompt["Tutor persona + rules"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return answer"]
```

**Diagram sources**
- [ai.py:705-748](file://platform/server/routers/ai.py#L705-L748)

**Section sources**
- [ai.py:705-748](file://platform/server/routers/ai.py#L705-L748)

### Mistake Analysis
- Purpose: Analyze dictation mistakes to identify recurring patterns and provide actionable suggestions.
- Input validation: Requires at least one mistake item.
- Output format: JSON with patterns and suggestions.
- Pattern taxonomy: Includes missing prepositions/articles, verb tense errors, plural/singular mismatches, spelling, word order, missing/extra words, homophones, contractions.

```mermaid
flowchart TD
Start(["POST /analyze-mistakes"]) --> Validate["Validate mistakes list"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached analysis"]
CheckCache --> |Miss| BuildPrompt["Teacher persona + pattern taxonomy"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON object"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return patterns and suggestions"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:751-809](file://platform/server/routers/ai.py#L751-L809)

**Section sources**
- [ai.py:751-809](file://platform/server/routers/ai.py#L751-L809)

### Dictation Generation
- Purpose: Generate personalized dictation sentences targeting weak patterns using source sentence vocabulary.
- Input validation: Count must be between 1 and 20.
- Output format: JSON array of sentences with focus patterns.
- Caching: Key includes truncated source sentences, weak patterns, and count.

```mermaid
flowchart TD
Start(["POST /generate-dictation"]) --> Validate["Validate count range"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached sentences"]
CheckCache --> |Miss| BuildPrompt["Teacher persona + constraints"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON array"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return dictation sentences"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:812-868](file://platform/server/routers/ai.py#L812-L868)

**Section sources**
- [ai.py:812-868](file://platform/server/routers/ai.py#L812-L868)

### Chunk Evaluation
- Purpose: Score subtitle lines for memorization value based on practical use, collocations/idioms, reusable patterns, and authenticity.
- Input validation: Lines must be non-empty and <= 30 per chunk.
- Output format: JSON array of evaluations with index, score, reason, highlights, scenario.

```mermaid
flowchart TD
Start(["POST /evaluate-chunk"]) --> Validate["Validate lines count <= 30"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached evaluations"]
CheckCache --> |Miss| BuildPrompt["Teacher persona + scoring rubric"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON array"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return evaluations"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:911-974](file://platform/server/routers/ai.py#L911-L974)

**Section sources**
- [ai.py:911-974](file://platform/server/routers/ai.py#L911-L974)

### Memo Template Generation
- Purpose: Create flashcard templates focusing on key phrases rather than single words.
- Input validation: Text must be non-empty and <= 500 characters.
- Output format: JSON with cloze_text, hint, key_phrases, usage_note.
- Emphasis: Prioritizes phrasal verbs, collocations, idioms, fixed expressions, compound prepositions, and useful sentence patterns.

```mermaid
flowchart TD
Start(["POST /generate-memo-template"]) --> Validate["Validate text length"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached template"]
CheckCache --> |Miss| BuildPrompt["Teacher persona + phrase prioritization"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON object"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return memo template"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:977-1063](file://platform/server/routers/ai.py#L977-L1063)

**Section sources**
- [ai.py:977-1063](file://platform/server/routers/ai.py#L977-L1063)

### Grammar Analysis
- Purpose: Analyze sentence structure, tense, difficulty, and provide grammar points with explanations and examples.
- Input validation: Text must be non-empty and <= 500 characters.
- Output format: JSON with grammar_points, sentence_structure, sentence_type, tense, difficulty, notes.
- Prompt strategy: Enforces Chinese names for grammar points and concise explanations tailored to learners.

```mermaid
flowchart TD
Start(["POST /analyze-grammar"]) --> Validate["Validate text length"]
Validate --> CheckCache["Check DB cache"]
CheckCache --> |Hit| ReturnCached["Return cached analysis"]
CheckCache --> |Miss| BuildPrompt["Grammar teacher persona + JSON schema"]
BuildPrompt --> CallFallback["Call AI fallback chain"]
CallFallback --> ParseJSON["Parse JSON object"]
ParseJSON --> WriteCache["Write to DB cache"]
WriteCache --> ReturnFresh["Return grammar analysis"]
ParseJSON --> |Error| Error500["Return 500 parse error"]
```

**Diagram sources**
- [ai.py:1066-1155](file://platform/server/routers/ai.py#L1066-L1155)

**Section sources**
- [ai.py:1066-1155](file://platform/server/routers/ai.py#L1066-L1155)

### Subtitle Transcription
- Purpose: Transcribe media files to SRT using Whisper via Groq.
- Flow: Checks file existence, computes media cache key, reads cached SRT if available, extracts audio, calls Whisper, parses segments to SRT, saves to disk.
- Concurrency guard: Global flag prevents overlapping transcription jobs.

```mermaid
flowchart TD
Start(["POST /transcribe"]) --> FileCheck["Check media file exists"]
FileCheck --> ComputeKey["Compute media cache key"]
ComputeKey --> ReadCache["Read cached SRT if present"]
ReadCache --> |Found| ReturnCached["Return cached SRT"]
ReadCache --> |Not found| ExtractAudio["Extract audio via ffmpeg"]
ExtractAudio --> CallWhisper["Call Groq Whisper"]
CallWhisper --> ParseSRT["Parse segments to SRT"]
ParseSRT --> SaveCache["Save SRT to disk"]
SaveCache --> ReturnFresh["Return SRT content"]
```

**Diagram sources**
- [ai.py:601-654](file://platform/server/routers/ai.py#L601-L654)

**Section sources**
- [ai.py:601-654](file://platform/server/routers/ai.py#L601-L654)

## Dependency Analysis
- Client-server coupling:
  - Flutter AIService depends on backend endpoints for all AI features.
  - Backend router depends on configuration settings for API keys and base URLs.
- External dependencies:
  - HTTP clients call Ollama, MLX, Gemini, DeepSeek, Groq APIs.
  - Whisper transcription relies on Groq API and ffmpeg for audio extraction.
- Caching dependencies:
  - DB-backed AiCache table stores hashed inputs and responses with expiration.
  - File-based cache stores SRT transcripts keyed by media metadata.

```mermaid
graph LR
Client["Flutter AIService"] --> Router["FastAPI Router"]
Router --> Config["Settings (API keys, URLs)"]
Router --> DB["Database (AiCache)"]
Router --> FileCache["File Cache (SRT)"]
Router --> Providers["AI Providers"]
Router --> Whisper["Groq Whisper"]
```

**Diagram sources**
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [ai.py:16-18](file://platform/server/routers/ai.py#L16-L18)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)
- [ai.py:601-654](file://platform/server/routers/ai.py#L601-L654)

**Section sources**
- [ai_service.dart:8-22](file://platform/plugins/english_listening/lib/services/ai_service.dart#L8-L22)
- [ai.py:16-18](file://platform/server/routers/ai.py#L16-L18)
- [ai.py:200-225](file://platform/server/routers/ai.py#L200-L225)
- [ai.py:228-375](file://platform/server/routers/ai.py#L228-L375)
- [ai.py:601-654](file://platform/server/routers/ai.py#L601-L654)

## Performance Considerations
- Caching reduces repeated AI calls and improves responsiveness:
  - DB cache for text-based tasks with 24-hour TTL.
  - File cache for SRT transcripts keyed by media path and metadata.
- Provider fallback minimizes downtime:
  - Multiple providers ensure availability even if one is down.
- Input limits prevent excessive payloads:
  - Character limits protect against large prompts and expensive calls.
- Audio extraction optimization:
  - ffmpeg parameters reduce bandwidth and processing time for Whisper.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- AI service unavailable:
  - Occurs when no provider responds successfully; check API keys and network connectivity.
- AI response parse error:
  - Indicates malformed JSON from providers; verify prompt constraints and consider adding retry logic.
- Media file not found:
  - Ensure the provided media path is valid and accessible by the server process.
- GROQ_API_KEY not configured:
  - Set environment variables for transcription and provider access.

Operational tips:
- Inspect logs for provider status codes and error messages.
- Validate input lengths before calling endpoints.
- Clear stale caches if results appear outdated.

**Section sources**
- [ai.py:391-399](file://platform/server/routers/ai.py#L391-L399)
- [ai.py:424-438](file://platform/server/routers/ai.py#L424-L438)
- [ai.py:621-635](file://platform/server/routers/ai.py#L621-L635)
- [ai.py:1134-1155](file://platform/server/routers/ai.py#L1134-L1155)

## Conclusion
The translation and grammar analysis system combines structured prompts, multi-provider fallback, and robust caching to deliver reliable, context-aware language learning features. By enforcing JSON schemas, limiting inputs, and providing detailed feedback, it ensures consistent quality across translation, vocabulary enhancement, and grammar analysis. Customization can be achieved by adjusting prompts, provider selection, and caching policies to meet specific tone, strictness, and difficulty requirements.

[No sources needed since this section summarizes without analyzing specific files]