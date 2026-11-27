---
kind: logging_system
name: No Centralized Logging System — Ad-hoc debugPrint and print() Usage
category: logging_system
scope:
    - '**'
source_files:
    - platform/server/main.py
    - platform/server/benchmark_lookup.py
    - platform/plugins/english_listening/lib/services/ai_service.dart
    - platform/plugins/english_listening/lib/providers/favorites_store.dart
    - platform/plugins/english_listening/lib/providers/ab_loop_history.dart
---

## Summary

This repository does **not** implement a centralized logging system. There is no dedicated logger framework, no log-level configuration, no structured log fields, and no log routing/sinks. Both the Flutter/Dart client side and the Python FastAPI server side rely on ad-hoc console output.

## Evidence

### Python (FastAPI server)

- `platform/server/main.py` — the FastAPI application entry point imports only `contextlib`, `fastapi`, `fastapi.middleware.cors.CORSMiddleware`, and local modules (`database`, `routers`). It configures CORS and includes routers but performs **no logging setup** (no `logging.basicConfig`, no `uvicorn` log config, no third-party logger).
- A grep for `import logging|from logging|logger|loguru|structlog|python-json-logger` across all `.py` files returns zero matches.
- The only stdout usage in the server is in `platform/server/benchmark_lookup.py`, which uses bare `print()` calls to render a benchmark table to the console. This is a one-off diagnostic script, not a logging facility.
- No `logging.config`, no `LOG_LEVEL` environment variable handling, no request/response middleware that logs HTTP traffic.

### Dart/Flutter (client and plugins)

- Client-side diagnostics use `debugPrint` from `package:flutter/foundation.dart`. Examples include:
  - `platform/plugins/english_listening/lib/providers/ab_loop_history.dart`: `debugPrint('[ABLoopHistory] _loadFromPrefs failed: $e\n$st')`
  - `platform/plugins/english_listening/lib/providers/favorites_store.dart`: `debugPrint('[FavoritesStore] _loadFromDb failed: $e\n$st')`
  - `platform/plugins/english_listening/lib/services/ai_service.dart`: repeated `debugPrint('[AIService] ... failed: $e\n$st')` patterns across translate, detectCollocationsAI, generateCloze, checkAISubtitleCache, transcribeAudio, lookupWord, tutorChat, analyzeMistakes, generateDictation, generateExamples, evaluateChunk, generateMemoTemplate, analyzeGrammar.
  - Other stores (`flashcard_store.dart`, `listening_history_store.dart`, `memorization_provider.dart`) and screens (`import_screen.dart`, `player_initializer.dart`) follow the same pattern.
- There is no import of any logging package such as `package:logger`, `package:logging`, or `package:pretty_logging` in the scanned files.
- The shared packages under `platform/shared/` (`shared_auth`, `shared_db`, `shared_ui`) do not introduce a logging abstraction either.

## Conventions Observed

- Console-only diagnostics: both Python and Dart code write directly to stdout/stderr via `print()` / `debugPrint()`.
- Error messages are formatted inline with bracketed component names (e.g. `[AIService]`, `[FavoritesStore]`) followed by the exception message and stack trace — this is a human-readable convention, not a structured log format.
- No log levels (DEBUG/INFO/WARNING/ERROR) are configured or used anywhere.
- No sinks, file writers, remote collectors, or log rotation exist.
- No central initialization point exists where a logger would be bootstrapped; each module prints independently.

## Rules Enforced

There are no documented or enforced rules governing logging in this repository. The absence of a logging framework means there are no constraints beyond what the language runtimes provide (stdout/stderr). Lint rules (`analysis_options.yaml` per package) and CI scripts (`scripts/check_all.ps1`, `scripts/run_windows.ps1`) do not enforce any logging policy.

## Conclusion

The logging concern is effectively unimplemented: the project has no logging system, no framework, and no conventions beyond informal `print`/`debugPrint` statements.