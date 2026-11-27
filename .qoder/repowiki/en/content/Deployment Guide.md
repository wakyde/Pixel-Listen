# Deployment Guide

<cite>
**Referenced Files in This Document**
- [README.md](file://README.md)
- [platform/server/main.py](file://platform/server/main.py)
- [platform/server/config.py](file://platform/server/config.py)
- [platform/server/database.py](file://platform/server/database.py)
- [platform/server/requirements.txt](file://platform/server/requirements.txt)
- [platform/shell/pubspec.yaml](file://platform/shell/pubspec.yaml)
- [platform/shell/android/app/build.gradle.kts](file://platform/shell/android/app/build.gradle.kts)
- [platform/shell/ios/Runner/Info.plist](file://platform/shell/ios/Runner/Info.plist)
- [scripts/check_all.ps1](file://scripts/check_all.ps1)
- [scripts/run_windows.ps1](file://scripts/run_windows.ps1)
- [scripts/start_server.ps1](file://scripts/start_server.ps1)
- [platform/shell/windows/CMakeLists.txt](file://platform/shell/windows/CMakeLists.txt)
- [platform/shell/lib/main.dart](file://platform/shell/lib/main.dart)
- [platform/plugins/english_listening/lib/standalone.dart](file://platform/plugins/english_listening/lib/standalone.dart)
- [platform/shell/windows/runner/main.cpp](file://platform/shell/windows/runner/main.cpp)
</cite>

## Update Summary
**Changes Made**
- Added comprehensive Windows platform support documentation including PowerShell development scripts
- Updated desktop deployment section with Windows-specific build and runtime requirements
- Added MediaKit initialization requirements for cross-platform media playback
- Enhanced Windows development workflow with automated scripts for checking, running, and server management
- Updated architecture diagrams to reflect Windows platform integration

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
This guide provides comprehensive deployment instructions for Pixel Listen across Android, iOS, Web, and Desktop platforms (including Windows), as well as production setup for the FastAPI backend. It covers environment configuration, CI/CD pipeline design, app store submission steps, monitoring, scaling, load balancing, disaster recovery, troubleshooting, and performance optimization. The project now includes full Windows platform support with PowerShell development scripts and MediaKit initialization requirements.

## Project Structure
Pixel Listen consists of:
- A Flutter-based shell application that composes plugins and shared packages for cross-platform delivery (Android, iOS, Web, Linux, macOS, Windows).
- A FastAPI backend providing authentication, media handling, AI features, favorites, flashcards, sync, and Anki import/export.
- Shared Dart packages for auth, database, and UI components.
- Feature plugins for English listening, songs, and flashcards.
- PowerShell development scripts for Windows platform automation.

```mermaid
graph TB
subgraph "Client Apps"
Shell["Flutter Shell App"]
Plugins["Feature Plugins<br/>english_listening, english_songs, flashcards"]
Shared["Shared Packages<br/>shared_auth, shared_db, shared_ui"]
WindowsScripts["PowerShell Scripts<br/>check_all.ps1, run_windows.ps1, start_server.ps1"]
end
subgraph "Backend"
API["FastAPI App"]
DB["SQLAlchemy Models<br/>SQLite/PostgreSQL"]
Config["Settings (.env)"]
end
Shell --> Plugins
Shell --> Shared
Plugins --> Shared
Shell --> API
API --> DB
API --> Config
WindowsScripts --> Shell
WindowsScripts --> API
```

**Diagram sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)
- [scripts/run_windows.ps1:1-6](file://scripts/run_windows.ps1#L1-L6)
- [scripts/start_server.ps1:1-12](file://scripts/start_server.ps1#L1-L12)

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)

## Core Components
- Backend entrypoint and middleware: FastAPI app with CORS and health endpoint.
- Configuration: Pydantic settings loaded from .env.
- Database: Async SQLAlchemy models and session management.
- Client: Flutter shell app composing plugins and shared packages with MediaKit initialization.
- Windows Platform Support: PowerShell scripts for development automation and MediaKit initialization requirements.

Key responsibilities:
- Backend: Authentication, media processing, AI integrations, favorites, flashcards, sync, Anki import/export.
- Client: Cross-platform UI, local storage, plugin orchestration, notifications, media playback via MediaKit.
- Windows Development: Automated testing, building, and server management through PowerShell scripts.

**Section sources**
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/shell/lib/main.dart:1-25](file://platform/shell/lib/main.dart#L1-L25)

## Architecture Overview
The system comprises a Flutter client communicating with a FastAPI backend over HTTP(S). The backend uses async SQLAlchemy to interact with a database. Settings are injected via environment variables. The client initializes MediaKit for cross-platform media playback and supports Windows platform through PowerShell development scripts.

```mermaid
sequenceDiagram
participant Client as "Flutter Client"
participant WinScripts as "PowerShell Scripts"
participant API as "FastAPI Server"
participant DB as "Database"
participant Config as "Settings (.env)"
WinScripts->>Client : "Development automation"
Client->>API : "HTTP request (auth/media/AI/etc.)"
API->>Config : "Load settings"
API->>DB : "Async query/mutation"
DB-->>API : "Result set"
API-->>Client : "JSON response"
```

**Diagram sources**
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)

## Detailed Component Analysis

### Backend Production Setup (FastAPI)
- Application lifecycle: Initializes database on startup.
- Middleware: CORS configured; adjust origins for production.
- Health check: GET /api/health returns status.
- Configuration: All runtime settings via pydantic-settings from .env.
- Dependencies: Defined in requirements.txt.

Production checklist:
- Provision a server or container runtime (Linux VM, Kubernetes pod, etc.).
- Install Python dependencies from requirements.txt.
- Provide a secure .env file with all required settings.
- Run uvicorn behind a reverse proxy (nginx/Caddy) with HTTPS.
- Configure a persistent database (SQLite file path or PostgreSQL URL).
- Set up log rotation and process supervision (systemd/supervisor).

Environment variables (from settings):
- secret_key: JWT signing secret.
- algorithm: JWT algorithm.
- access_token_expire_hours: Access token TTL.
- refresh_token_expire_days: Refresh token TTL.
- database_url: SQLAlchemy async connection string.
- ollama_base_url, ollama_model: Local LLM integration.
- gemini_api_key, deepseek_api_key, groq_api_key: Optional third-party AI keys.

Security notes:
- Replace default secret_key in production.
- Restrict CORS allow_origins to your domains.
- Use HTTPS everywhere; enforce HSTS at the reverse proxy.

**Section sources**
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)
- [platform/server/requirements.txt:1-13](file://platform/server/requirements.txt#L1-L13)

#### Database Configuration
- Models: Users, Favorites, Collocations, Flashcards, Flashcard Reviews, AI Cache, Typing Results, AB History, Sync Status, Video Sources, Anki Import Logs.
- Engine: Async SQLAlchemy engine created from settings.database_url.
- Session: AsyncSession factory provided via get_db dependency.
- Initialization: Tables created on startup via lifespan hook.

Recommendations:
- For SQLite: Ensure the data directory is writable and backed up regularly.
- For PostgreSQL: Use a managed service; tune connection pooling and timeouts.
- Migrations: Introduce Alembic for schema evolution.

**Section sources**
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)

#### SSL Certificate Management
- Obtain certificates from Let's Encrypt or your provider.
- Place certs at known paths and configure nginx/Caddy to terminate TLS.
- Automate renewal with certbot or ACME client.
- Ensure the backend runs behind the reverse proxy; do not expose uvicorn directly.

### Mobile Build Configurations

#### Android
- Gradle build defines Java/Kotlin 17 compatibility.
- Application ID and versioning sourced from Flutter tooling.
- Release build currently uses debug signing; replace with a release keystore for production.

Steps:
- Generate a release keystore and configure signing in build.gradle.kts.
- Update applicationId if needed.
- Build signed APK/AAB for distribution.

**Section sources**
- [platform/shell/android/app/build.gradle.kts:1-50](file://platform/shell/android/app/build.gradle.kts#L1-L50)

#### iOS
- Info.plist contains standard app metadata and supported orientations.
- Bundle identifiers and versions are templated by Flutter tooling.

Steps:
- Configure signing and provisioning profiles in Xcode.
- Ensure entitlements and capabilities match your app's needs.
- Archive and distribute via TestFlight/App Store Connect.

**Section sources**
- [platform/shell/ios/Runner/Info.plist:1-71](file://platform/shell/ios/Runner/Info.plist#L1-L71)

#### Web
- Flutter web target builds static assets served by a web server or CDN.
- Ensure CORS is correctly configured on the backend for your domain.

Steps:
- Build web artifacts with Flutter.
- Deploy to a static hosting service (e.g., Cloudflare Pages, Vercel, S3 + CloudFront).
- Configure DNS and HTTPS.

#### Desktop (Linux, macOS, Windows)
- Flutter desktop targets are included in the project structure.
- Sign and notarize per platform guidelines before distribution.
- **Updated**: Windows platform now includes comprehensive PowerShell development scripts and MediaKit initialization requirements.

**Updated** Added Windows platform support with PowerShell automation scripts and MediaKit initialization for cross-platform media playback.

**Section sources**
- [platform/shell/windows/CMakeLists.txt:1-109](file://platform/shell/windows/CMakeLists.txt#L1-L109)
- [platform/shell/lib/main.dart:1-25](file://platform/shell/lib/main.dart#L1-L25)

### Windows Platform Support

#### PowerShell Development Scripts
The project includes three PowerShell scripts for Windows development automation:

**check_all.ps1** - Comprehensive validation script that runs dart analyze and flutter test across all packages (shell, english_listening, english_songs, flashcards).

**run_windows.ps1** - Simplified script to launch the Windows client application.

**start_server.ps1** - Backend server launcher with automatic virtual environment detection and activation.

#### MediaKit Initialization Requirements
MediaKit must be initialized before Flutter widgets are built to ensure proper media playback functionality across all platforms including Windows.

Initialization is performed in:
- Main application entry point (`platform/shell/lib/main.dart`)
- Standalone plugin entry point (`platform/plugins/english_listening/lib/standalone.dart`)

#### Windows Build Configuration
- CMake configuration for Windows desktop builds
- Visual Studio 2022 Build Tools integration
- MSVC compiler and Windows SDK requirements
- Unicode compilation flags and exception handling configuration

**Section sources**
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)
- [scripts/run_windows.ps1:1-6](file://scripts/run_windows.ps1#L1-L6)
- [scripts/start_server.ps1:1-12](file://scripts/start_server.ps1#L1-L12)
- [platform/shell/lib/main.dart:1-25](file://platform/shell/lib/main.dart#L1-L25)
- [platform/plugins/english_listening/lib/standalone.dart:1-29](file://platform/plugins/english_listening/lib/standalone.dart#L1-L29)
- [platform/shell/windows/CMakeLists.txt:1-109](file://platform/shell/windows/CMakeLists.txt#L1-L109)

### App Store Submission Processes

#### Google Play Store (Android)
- Prepare signed AAB.
- Complete store listing, privacy policy, and content rating.
- Upload AAB and submit for review.

#### Apple App Store (iOS)
- Archive in Xcode and upload via Transporter/App Store Connect.
- Fill out app metadata, screenshots, and privacy details.
- Submit for review and handle feedback.

### Web Deployment Strategies
- Serve static assets via a CDN for performance.
- Enable caching headers and compression.
- Configure reverse proxy for WebSocket support if used.

### Environment Variable Management and Best Practices
- Centralize secrets in a secure vault (e.g., cloud secret manager).
- Inject secrets into containers or servers at runtime.
- Never commit .env to version control.
- Validate required variables at startup.
- Rotate secrets periodically.

### Monitoring and Observability
- Expose metrics endpoints (application-level counters, latency).
- Aggregate logs centrally (structured JSON logs).
- Set up alerting for error rates, latency spikes, and resource exhaustion.
- Monitor database connections and slow queries.

## Dependency Analysis
The Flutter shell depends on shared packages and feature plugins. The backend depends on FastAPI, SQLAlchemy, and optional AI providers. MediaKit is now a core dependency for cross-platform media playback.

```mermaid
graph LR
Shell["shell (pubspec.yaml)"] --> SharedAuth["shared_auth"]
Shell --> SharedDb["shared_db"]
Shell --> SharedUi["shared_ui"]
Shell --> PluginEL["plugins/english_listening"]
Shell --> PluginSongs["plugins/english_songs"]
Shell --> PluginFlash["plugins/flashcards"]
Shell --> MediaKit["media_kit"]
API["FastAPI main.py"] --> Routers["routers/*"]
API --> DBMod["database.py"]
API --> Cfg["config.py"]
WinScripts["PowerShell Scripts"] --> Shell
WinScripts --> API
```

**Diagram sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)

**Section sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)

## Performance Considerations
- Backend:
  - Tune uvicorn workers based on CPU cores.
  - Use connection pooling for databases.
  - Cache AI responses where appropriate.
  - Offload heavy tasks to background workers.
- Client:
  - Minimize payload sizes; paginate lists.
  - Use efficient media streaming and caching strategies with MediaKit.
  - Profile rendering and memory usage on mobile devices.
  - Initialize MediaKit early for optimal media playback performance.
- Windows Platform:
  - Leverage PowerShell scripts for automated testing and deployment.
  - Optimize CMake build configurations for Windows releases.

## Troubleshooting Guide
Common issues and resolutions:
- CORS errors:
  - Verify allow_origins matches your frontend domain(s).
  - Ensure credentials and methods are allowed when needed.
- Database connectivity:
  - Confirm database_url points to a reachable instance.
  - Check permissions and network rules.
- Missing environment variables:
  - Validate .env presence and correct values for secrets and API keys.
- Media download failures:
  - Check yt-dlp availability and network egress.
- High latency:
  - Inspect AI provider rate limits and timeouts.
  - Add retries and backoff for external calls.
- **Updated**: Windows platform issues:
  - MediaKit initialization failures: Ensure `MediaKit.ensureInitialized()` is called before widget building.
  - PowerShell script execution: Check execution policy with `Set-ExecutionPolicy RemoteSigned`.
  - Build toolchain issues: Verify Visual Studio 2022 Build Tools installation with C++ desktop development workload.
  - FFmpeg dependency: Ensure FFmpeg is installed via winget for media format support.

**Section sources**
- [platform/server/main.py:22-28](file://platform/server/main.py#L22-L28)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/shell/lib/main.dart:9-11](file://platform/shell/lib/main.dart#L9-L11)
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)

## Conclusion
You now have a complete deployment blueprint for Pixel Listen across platforms and environments, including comprehensive Windows platform support with PowerShell development automation and MediaKit initialization requirements. Follow the production checklist, secure your secrets, enable HTTPS, and implement monitoring and autoscaling to ensure reliability and performance.

## Appendices

### CI/CD Pipeline Blueprint
- Stages:
  - Lint and analyze code (Dart and Python).
  - Unit and widget tests.
  - Build artifacts (Android AAB, iOS IPA, Web, Desktop binaries).
  - Deploy backend to staging, run integration tests, then promote to production.
- Secrets:
  - Store signing keys, API tokens, and environment variables in CI secret stores.
- Artifacts:
  - Publish AAB/IPA to internal repos or app stores.
  - Push Docker images to a registry.
- **Updated**: Windows platform integration:
  - Include PowerShell script execution for automated testing.
  - Build Windows desktop binaries using CMake and Visual Studio toolchain.

### Scaling and Load Balancing
- Horizontal scaling:
  - Run multiple backend instances behind a load balancer.
  - Use sticky sessions only if necessary; prefer stateless services.
- Database scaling:
  - Move to a managed relational database with read replicas if needed.
- Caching:
  - Introduce Redis for session/cache layers if applicable.

### Disaster Recovery
- Backups:
  - Schedule automated backups for the database and media storage.
- Restore procedures:
  - Document restore steps and test them regularly.
- Failover:
  - Configure multi-region deployments for critical services.

### Windows Development Workflow
- Toolchain setup:
  - Flutter SDK 3.x stable version
  - Visual Studio 2022 Build Tools with C++ desktop development
  - Python 3.11+ with virtual environment support
  - FFmpeg for media format support
- Development commands:
  - `.\scripts\check_all.ps1` - Run all validations
  - `.\scripts\run_windows.ps1` - Launch Windows client
  - `.\scripts\start_server.ps1` - Start backend server
- MediaKit requirements:
  - Initialize before Flutter widget building
  - Ensure proper disposal of media resources
  - Handle platform-specific media codec availability

**Section sources**
- [README.md:25-62](file://README.md#L25-L62)
- [scripts/check_all.ps1:1-34](file://scripts/check_all.ps1#L1-L34)
- [scripts/run_windows.ps1:1-6](file://scripts/run_windows.ps1#L1-L6)
- [scripts/start_server.ps1:1-12](file://scripts/start_server.ps1#L1-L12)