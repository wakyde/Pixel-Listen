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
This guide provides comprehensive deployment instructions for Pixel Listen across Android, iOS, Web, and Desktop platforms, as well as production setup for the FastAPI backend. It covers environment configuration, CI/CD pipeline design, app store submission steps, monitoring, scaling, load balancing, disaster recovery, troubleshooting, and performance optimization.

## Project Structure
Pixel Listen consists of:
- A Flutter-based shell application that composes plugins and shared packages for cross-platform delivery (Android, iOS, Web, Linux, macOS, Windows).
- A FastAPI backend providing authentication, media handling, AI features, favorites, flashcards, sync, and Anki import/export.
- Shared Dart packages for auth, database, and UI components.
- Feature plugins for English listening, songs, and flashcards.

```mermaid
graph TB
subgraph "Client Apps"
Shell["Flutter Shell App"]
Plugins["Feature Plugins<br/>english_listening, english_songs, flashcards"]
Shared["Shared Packages<br/>shared_auth, shared_db, shared_ui"]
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
```

**Diagram sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)

**Section sources**
- [README.md:1-39](file://README.md#L1-L39)
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)

## Core Components
- Backend entrypoint and middleware: FastAPI app with CORS and health endpoint.
- Configuration: Pydantic settings loaded from .env.
- Database: Async SQLAlchemy models and session management.
- Client: Flutter shell app composing plugins and shared packages.

Key responsibilities:
- Backend: Authentication, media processing, AI integrations, favorites, flashcards, sync, Anki import/export.
- Client: Cross-platform UI, local storage, plugin orchestration, notifications.

**Section sources**
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)

## Architecture Overview
The system comprises a Flutter client communicating with a FastAPI backend over HTTP(S). The backend uses async SQLAlchemy to interact with a database. Settings are injected via environment variables.

```mermaid
sequenceDiagram
participant Client as "Flutter Client"
participant API as "FastAPI Server"
participant DB as "Database"
participant Config as "Settings (.env)"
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
- Obtain certificates from Let’s Encrypt or your provider.
- Place certs at known paths and configure nginx/Caddy to terminate TLS.
- Automate renewal with certbot or ACME client.
- Ensure the backend runs behind the reverse proxy; do not expose uvicorn directly.

[No sources needed since this section provides general guidance]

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
- Ensure entitlements and capabilities match your app’s needs.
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

[No sources needed since this section provides general guidance]

#### Desktop (Linux, macOS, Windows)
- Flutter desktop targets are included in the project structure.
- Sign and notarize per platform guidelines before distribution.

[No sources needed since this section provides general guidance]

### App Store Submission Processes

#### Google Play Store (Android)
- Prepare signed AAB.
- Complete store listing, privacy policy, and content rating.
- Upload AAB and submit for review.

[No sources needed since this section provides general guidance]

#### Apple App Store (iOS)
- Archive in Xcode and upload via Transporter/App Store Connect.
- Fill out app metadata, screenshots, and privacy details.
- Submit for review and handle feedback.

[No sources needed since this section provides general guidance]

### Web Deployment Strategies
- Serve static assets via a CDN for performance.
- Enable caching headers and compression.
- Configure reverse proxy for WebSocket support if used.

[No sources needed since this section provides general guidance]

### Environment Variable Management and Best Practices
- Centralize secrets in a secure vault (e.g., cloud secret manager).
- Inject secrets into containers or servers at runtime.
- Never commit .env to version control.
- Validate required variables at startup.
- Rotate secrets periodically.

[No sources needed since this section provides general guidance]

### Monitoring and Observability
- Expose metrics endpoints (application-level counters, latency).
- Aggregate logs centrally (structured JSON logs).
- Set up alerting for error rates, latency spikes, and resource exhaustion.
- Monitor database connections and slow queries.

[No sources needed since this section provides general guidance]

## Dependency Analysis
The Flutter shell depends on shared packages and feature plugins. The backend depends on FastAPI, SQLAlchemy, and optional AI providers.

```mermaid
graph LR
Shell["shell (pubspec.yaml)"] --> SharedAuth["shared_auth"]
Shell --> SharedDb["shared_db"]
Shell --> SharedUi["shared_ui"]
Shell --> PluginEL["plugins/english_listening"]
Shell --> PluginSongs["plugins/english_songs"]
Shell --> PluginFlash["plugins/flashcards"]
API["FastAPI main.py"] --> Routers["routers/*"]
API --> DBMod["database.py"]
API --> Cfg["config.py"]
```

**Diagram sources**
- [platform/shell/pubspec.yaml:1-36](file://platform/shell/pubspec.yaml#L1-L36)
- [platform/server/main.py:1-42](file://platform/server/main.py#L1-L42)
- [platform/server/database.py:1-176](file://platform/server/database.py#L1-L176)
- [platform/server/config.py:1-23](file://platform/server/config.py#L1-L23)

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
  - Use efficient media streaming and caching strategies.
  - Profile rendering and memory usage on mobile devices.

[No sources needed since this section provides general guidance]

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

**Section sources**
- [platform/server/main.py:22-28](file://platform/server/main.py#L22-L28)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)

## Conclusion
You now have a complete deployment blueprint for Pixel Listen across platforms and environments. Follow the production checklist, secure your secrets, enable HTTPS, and implement monitoring and autoscaling to ensure reliability and performance.

[No sources needed since this section summarizes without analyzing specific files]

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

[No sources needed since this section provides general guidance]

### Scaling and Load Balancing
- Horizontal scaling:
  - Run multiple backend instances behind a load balancer.
  - Use sticky sessions only if necessary; prefer stateless services.
- Database scaling:
  - Move to a managed relational database with read replicas if needed.
- Caching:
  - Introduce Redis for session/cache layers if applicable.

[No sources needed since this section provides general guidance]

### Disaster Recovery
- Backups:
  - Schedule automated backups for the database and media storage.
- Restore procedures:
  - Document restore steps and test them regularly.
- Failover:
  - Configure multi-region deployments for critical services.

[No sources needed since this section provides general guidance]