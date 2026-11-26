---
kind: error_handling
name: Error Handling Across FastAPI Backend and Flutter Plugins
category: error_handling
scope:
    - '**'
source_files:
    - platform/server/main.py
    - platform/server/middleware/auth.py
    - platform/server/routers/auth.py
    - platform/server/routers/anki_import.py
    - platform/server/routers/favorites.py
    - platform/plugins/english_listening/lib/widgets/error_boundary.dart
    - platform/plugins/english_listening/test/error_boundary_test.dart
---

## Overview

The Pixel Listen monorepo has two distinct error-handling strategies, one per language/runtime:

- **Python backend** (`platform/server/`): uses FastAPI's `HTTPException` with explicit HTTP status codes for all API-level errors; no custom exception hierarchy is defined.
- **Flutter plugins** (`platform/plugins/english_listening/`, `platform/shell/`, `platform/shared/`): use idiomatic Dart `try/catch` around I/O and async operations, plus a shared `ErrorBoundary` widget that intercepts unhandled Flutter framework errors via `ErrorWidget.builder`.

There is no repository-wide error-code enum, no sentinel-error pattern, and no global panic/recover equivalent. Errors are handled locally at the point of failure.

## Python / FastAPI Backend

### Central entry point

`platform/server/main.py` registers only CORS middleware and routers; there is no custom `@app.exception_handler` or global error handler. All request-level errors are raised as `fastapi.HTTPException` from route handlers and dependencies, and FastAPI converts them to JSON responses automatically.

### Authentication dependency

`platform/server/middleware/auth.py` defines two dependencies:

- `get_current_user`: raises `HTTPException(status_code=401, detail="Invalid token")` on malformed JWT (`except JWTError`) or missing `sub`; raises `HTTPException(401, "User not found")` when the user row is absent.
- `get_optional_user`: catches `JWTError` and returns `None` instead of raising — this is the deliberate "optional auth" path used by routes that work without a token.

Both branches explicitly catch `jose.JWTError`; they do not swallow generic `Exception`s.

### Route handlers

Across `routers/auth.py`, `routers/favorites.py`, `routers/anki_import.py`, etc., the pattern is uniform:

| Situation | Status code | Detail |
|---|---:|---|
| Duplicate registration (username/email) | `HTTP_409_CONFLICT` | `"Username or email already exists"` |
| Wrong password / unknown user in login | `HTTP_401_UNAUTHORIZED` | `"Invalid credentials"` |
| Missing refresh token | `HTTP_400_BAD_REQUEST` | `"Refresh token is required"` |
| Invalid/expired refresh token | `HTTP_401_UNAUTHORIZED` | `"Invalid refresh token"` |
| User not found after refresh | `HTTP_401_UNAUTHORIZED` | `"User not found"` |

In `routers/auth.py`, the `/refresh` endpoint wraps `jwt.decode` in a broad `except Exception` before re-raising `HTTPException(401)` — this is the only place in the server where a generic `Exception` is caught rather than a specific `JWTError`.

### Database / service-layer errors

No custom exceptions are defined in `database.py`, `services/`, or anywhere else under `platform/server/`. Database failures propagate up to FastAPI's default 500 handler; there is no application-specific error type wrapping SQLAlchemy errors.

### Non-route scripts

`benchmark_lookup.py` catches `Exception as e` in its top-level script logic — this is outside the HTTP layer and does not affect API responses.

## Flutter Plugins

### Local try/catch convention

Most stateful providers and services wrap file I/O, SQLite access, and network calls in `try { ... } catch (e, st) { ... }` blocks. The captured stack trace (`st`) is typically logged or ignored; the methods return a default value (often `null` or an empty list) so the UI stays responsive. Examples include:

- `lib/providers/ab_loop_history.dart`
- `lib/providers/favorites_store.dart`
- `lib/providers/flashcard_store.dart`
- `lib/providers/listening_history_store.dart`
- `lib/providers/media_category_provider.dart`
- `lib/providers/media_record_provider.dart`
- `lib/providers/memorization_provider.dart`
- `lib/screens/import_screen.dart`
- `lib/screens/player/player_initializer.dart`
- `lib/services/cefr_detector.dart` (catches `_`)
- `lib/services/file_picker_service_native.dart` (catches `_`)

This is a local resilience pattern, not a typed error propagation mechanism — callers receive null/default values rather than thrown errors.

### Global Flutter error boundary

`platform/plugins/english_listening/lib/widgets/error_boundary.dart` defines `ErrorBoundary`, a `StatefulWidget` that:

1. Saves the previous `ErrorWidget.builder` in `initState`.
2. Replaces `ErrorWidget.builder` with a closure that sets internal `_error` state and renders a centered error icon + message + optional retry button.
3. Restores the previous builder in `dispose`.

It is used to wrap entire screen trees (e.g. `player_screen.dart` wraps its body in `ErrorBoundary(...)`) so that any unhandled Flutter framework error inside the subtree renders a friendly UI instead of crashing the app. The test file `test/error_boundary_test.dart` verifies child rendering, default message display, custom message, and retry callback behavior.

### Shared packages

The shared packages (`shared_auth`, `shared_db`, `shared_ui`) follow the same local `try/catch` pattern; no custom error types are exported from them.

## Conventions Observed

1. **FastAPI routes raise `HTTPException` with explicit `status.HTTP_*` constants** — no string literals for status codes, no custom exception classes.
2. **Authentication failures consistently map to 401 Unauthorized**, while duplicate-registration maps to 409 Conflict and missing input maps to 400 Bad Request.
3. **Optional authentication** is implemented by catching `JWTError` and returning `None` from `get_optional_user`, rather than raising.
4. **Dart side avoids throwing domain errors upward**; instead, I/O-heavy methods catch exceptions and return safe defaults, keeping UI widgets simple.
5. **Unhandled Flutter framework errors are intercepted globally per subtree** via `ErrorWidget.builder` in `ErrorBoundary`, which also provides a retry action through an `onRetry` callback.
6. **No repository-wide error-code enumeration or sentinel-error class** exists in either Python or Dart layers.