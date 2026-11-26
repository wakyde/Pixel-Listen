---
kind: dependency_management
name: Flutter pub + Python pip monorepo dependency management
category: dependency_management
scope:
    - '**'
source_files:
    - platform/shell/pubspec.yaml
    - platform/shell/pubspec.lock
    - platform/plugins/english_listening/pubspec.yaml
    - platform/plugins/flashcards/pubspec.yaml
    - platform/plugins/english_songs/pubspec.yaml
    - platform/shared/shared_auth/pubspec.yaml
    - platform/shared/shared_db/pubspec.yaml
    - platform/shared/shared_ui/pubspec.yaml
    - platform/server/requirements.txt
---

## Approach

The Pixel Listen repository is a Flutter/Dart monorepo plus a small Python backend. Dependency management is split along language boundaries:

- **Dart/Flutter packages** — managed by `pub` via per-package `pubspec.yaml` files under `platform/shell`, `platform/plugins/*`, and `platform/shared/*`. A single lockfile (`platform/shell/pubspec.lock`) pins transitive versions for the shell app; individual plugin packages do not ship their own lockfiles.
- **Python server** — managed by `pip` via a flat `platform/server/requirements.txt` with pinned versions (e.g. `fastapi==0.115.6`, `uvicorn[standard]==0.34.0`). No `pyproject.toml`, no virtualenv, no private index configuration.

There is no vendoring of third-party sources: all external packages come from the public registries (`https://pub.dev` for Dart, PyPI for Python).

## Key files

- `platform/shell/pubspec.yaml` — top-level Flutter app manifest; declares direct dependencies on shared libraries and plugins via `path:` references.
- `platform/shell/pubspec.lock` — generated lockfile pinning every transitive package resolved for the shell build.
- `platform/plugins/english_listening/pubspec.yaml`, `platform/plugins/flashcards/pubspec.yaml`, `platform/plugins/english_songs/pubspec.yaml` — plugin manifests.
- `platform/shared/shared_auth/pubspec.yaml`, `platform/shared/shared_db/pubspec.yaml`, `platform/shared/shared_ui/pubspec.yaml` — shared library manifests.
- `platform/server/requirements.txt` — Python dependency list.

## Architecture and conventions

### Dart side

- Every package sets `publish_to: 'none'`, so none of these packages are intended to be published to pub.dev; they are consumed only through local path resolution.
- Internal packages (`shared_ui`, `shared_auth`, `shared_db`, `english_listening`, `flashcards`, `english_songs`) are referenced via relative `path:` entries in `pubspec.yaml` (e.g. `shared_ui: path: ../shared/shared_ui`). The shell app is the only consumer that aggregates them.
- External SDKs are declared as `sdk: flutter` rather than versioned versions, delegating version selection to the Flutter toolchain.
- Third-party Dart packages use caret (`^`) version ranges (e.g. `flutter_riverpod: ^2.6.1`, `go_router: ^14.8.1`, `drift: ^2.31.0`, `dio: ^5.7.0`, `http: ^1.2.0`).
- All packages constrain the Dart SDK to `^3.13.0` and Flutter to `>=1.17.0`.
- Linting is standardized through `flutter_lints: ^6.0.0` in every package's `dev_dependencies`.
- Only the shell app ships a `pubspec.lock`; plugin and shared packages rely on the shell's lockfile for reproducible builds.

No `dependency_overrides` or custom `pubspec_overrides.yaml` were found anywhere in the repo, so there is no active override mechanism in place.

### Python side

- `platform/server/requirements.txt` uses exact pinning (`==`) for most packages and a lower-bound pin (`>=`) for `yt-dlp` and `curl-cffi`, which are frequently updated.
- Extras are used inline: `uvicorn[standard]`, `sqlalchemy[asyncio]`, `python-jose[cryptography]`, `passlib[bcrypt]`, `pydantic[email]`.
- There is no `requirements-dev.txt`, no `setup.py`, no `pyproject.toml`, and no virtual environment committed.

## Conventions and constraints

- **Internal packages are never published**: every `pubspec.yaml` contains `publish_to: 'none'` (verified across all six Dart packages). This is an explicit declaration that the packages are internal-only.
- **Local path resolution is the sole mechanism for intra-repo dependencies**: shared and plugin packages are always referenced via `path:` relative paths in `pubspec.yaml`; no `git:` or hosted source is used for internal code.
- **Transitive determinism is enforced at the shell level only**: `platform/shell/pubspec.lock` is committed and records exact versions + sha256 checksums for every transitive dependency from `https://pub.dev`.
- **External Dart versions are expressed as caret ranges**, not fixed pins, allowing minor/patch upgrades within the major version.
- **Python dependencies are pinned exactly** (with two exceptions noted above), making the server install deterministic from the text file alone.
- **No private registries or proxies** are configured: the only remote source observed in the lockfile is `https://pub.dev`, and no `.netrc`, `PYPIMIRROR`, or `PYPI_URL` configuration was found.