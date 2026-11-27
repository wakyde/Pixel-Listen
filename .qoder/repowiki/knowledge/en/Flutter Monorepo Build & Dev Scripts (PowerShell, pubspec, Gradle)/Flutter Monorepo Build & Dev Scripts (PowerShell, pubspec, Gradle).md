---
kind: build_system
name: Flutter Monorepo Build & Dev Scripts (PowerShell, pubspec, Gradle)
category: build_system
scope:
    - '**'
source_files:
    - scripts/check_all.ps1
    - scripts/run_windows.ps1
    - scripts/start_server.ps1
    - platform/shell/pubspec.yaml
    - platform/plugins/english_listening/pubspec.yaml
    - platform/plugins/english_songs/pubspec.yaml
    - platform/plugins/flashcards/pubspec.yaml
    - platform/shell/analysis_options.yaml
    - platform/server/requirements.txt
    - platform/shell/android/build.gradle.kts
---

## What system/approach is used

The repository is a Flutter monorepo with no centralized build orchestrator. Each Dart package under `platform/plugins/*` and the shell app under `platform/shell` are built independently via `flutter pub get` / `flutter analyze` / `flutter test`, driven by per-package `pubspec.yaml` files that declare dependencies through **path references** to sibling packages (`../shared/shared_ui`, `../plugins/english_listening`, etc.). The Python backend under `platform/server` uses a standard `requirements.txt` + virtualenv setup, launched via `uvicorn`. There is no Makefile, Dockerfile, CI pipeline, or release automation present in the repository.

## Key files and packages

- `platform/shell/pubspec.yaml` — main Flutter app manifest; declares path deps on all plugins and shared packages; pins SDK `^3.13.0`; sets `publish_to: 'none'`.
- `platform/plugins/*/pubspec.yaml` — plugin manifests (english_listening, english_songs, flashcards); each also has `publish_to: none` and depends on shared packages via relative paths.
- `platform/shell/analysis_options.yaml` — lints inherit from `package:flutter_lints/flutter.yaml`; excludes generated/platform directories (`build/**`, `android/**`, `ios/**`, `web/**`, `windows/**`, `macos/**`, `linux/**`).
- `platform/server/requirements.txt` — pinned FastAPI 0.115.6, uvicorn 0.34.0, SQLAlchemy 2.0.36, pydantic 2.10.3, yt-dlp, curl-cffi, etc.
- `scripts/check_all.ps1` — single entrypoint that iterates over `shell`, `plugins\english_listening`, `plugins\english_songs`, `plugins\flashcards`, running `flutter pub get` → `dart analyze` → `flutter test` for each, exiting non-zero on any failure.
- `scripts/run_windows.ps1` — runs `flutter run -d windows` from `platform/shell`.
- `scripts/start_server.ps1` — activates `.venv` inside `platform/server` and starts `uvicorn main:app --host 0.0.0.0 --port 8000`.
- `platform/shell/android/build.gradle.kts` — top-level Gradle file that redirects all build output to `platform/shell/build/` via `rootProject.layout.buildDirectory`.

## Architecture and conventions

- **Per-package dependency management**: every Dart package owns its own `pubspec.yaml` with explicit `path:` dependencies on sibling packages rather than a workspace-level dependency graph. This keeps each plugin self-contained but requires callers to keep path strings in sync.
- **Path-only publishing**: all packages set `publish_to: 'none'`, indicating they are not published to pub.dev and are consumed only locally within the monorepo.
- **SDK pinning**: all Dart packages target `sdk: ^3.13.0` and `flutter: ">=1.17.0"`, ensuring consistent tooling across the repo.
- **Linting convention**: `analysis_options.yaml` in each package includes `package:flutter_lints/flutter.yaml`; custom rules are left commented out, so the default Flutter lint suite is the de-facto standard.
- **Test execution**: tests live in each package's `test/` directory and are invoked via `flutter test`; the PowerShell aggregator enforces running tests after analysis for every package.
- **Backend dev workflow**: the server uses a local `.venv` virtual environment checked into the repo tree; `start_server.ps1` refuses to run if `.venv\Scripts\python.exe` is missing and prints the exact bootstrap command.

## Conventions and constraints

- **Build order is implicit**: `scripts/check_all.ps1` processes packages in a fixed order (`shell`, then the three plugins). Because each script `Push-Location`s into the package directory before invoking commands, this ordering matters when packages depend on one another via path refs.
- **Failure semantics**: `check_all.ps1` uses `$ErrorActionPreference = 'Stop'` and collects failures per step (`pub get`, `analyze`, `test`) into an array, printing a summary and `exit 1` if any step fails — there is no partial-success reporting beyond the printed list.
- **Platform builds are delegated to Flutter/Gradle/Xcode/CMake**: the repo contains no custom build scripts for Android, iOS, Windows, macOS, Linux, or Web targets; native platform code lives under each Flutter target directory (`android/`, `ios/`, `windows/`, `macos/`, `linux/`, `web/`) and is built by the respective platform toolchains.
- **Android build output is centralized**: `platform/shell/android/build.gradle.kts` overrides the root build directory to `../../build` (i.e., `platform/shell/build/`) and registers a `clean` task that deletes it — this prevents Gradle artifacts from scattering alongside source.
- **No CI/release configuration**: grep across the repository finds no `.github/`, `.gitlab-ci.yml`, `Dockerfile`, `docker-compose.yml`, `Makefile`, `fastlane/`, or `build.yaml`. Release packaging and continuous integration are therefore outside the scope of this repository.