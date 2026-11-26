# Authentication Flow

<cite>
**Referenced Files in This Document**
- [auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [auth_provider.dart](file://platform/shared/shared_auth/lib/auth_provider.dart)
- [auth_interceptor.dart](file://platform/shared/shared_auth/lib/auth_interceptor.dart)
- [models.dart](file://platform/shared/shared_auth/lib/models.dart)
- [auth.py](file://platform/server/routers/auth.py)
- [auth.py](file://platform/server/middleware/auth.py)
- [config.py](file://platform/server/config.py)
- [database.py](file://platform/server/database.py)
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
This document explains the complete authentication lifecycle in Pixel Listen, covering:
- Flutter-side authentication service using Riverpod providers
- HTTP interceptor patterns for automatic token attachment and refresh
- Local session storage with persistent tokens
- Server-side authentication endpoints, JWT handling, password hashing, and security measures
- Sequence diagrams for login, token refresh, error handling, and logout
- Cross-platform considerations, session persistence, and security best practices

The implementation is split between a shared Flutter package for client-side logic and a FastAPI server for backend services.

## Project Structure
The authentication system spans two main areas:
- Flutter shared package: `platform/shared/shared_auth`
  - Service layer, Riverpod providers, Dio interceptor, and data models
- Python server: `platform/server`
  - Authentication router, middleware for bearer token validation, configuration, and database models

```mermaid
graph TB
subgraph "Flutter Shared Auth"
AS["AuthService<br/>login/register/logout/refresh"]
AP["AuthProvider<br/>Riverpod providers"]
AI["AuthInterceptor<br/>Dio interceptor"]
MD["Models<br/>User, AuthTokens"]
end
subgraph "Server"
AR["Auth Router<br/>/api/auth/*"]
MW["Auth Middleware<br/>get_current_user"]
CFG["Config<br/>JWT settings"]
DB["Database Models<br/>User table"]
end
AS --> AI
AS --> MD
AP --> AS
AI --> AR
AS --> AR
AR --> MW
AR --> DB
MW --> DB
AR --> CFG
```

**Diagram sources**
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)
- [auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

**Section sources**
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)
- [auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

## Core Components
- AuthService (Flutter): Central API for authentication operations, manages current user state, token storage, and network calls via Dio.
- AuthInterceptor (Flutter): Dio interceptor that attaches Authorization headers and handles 401 responses by refreshing tokens.
- Auth Providers (Flutter): Riverpod providers exposing current user and login status to UI components.
- Models (Flutter): Data structures for User and AuthTokens used across the app.
- Auth Router (Server): FastAPI endpoints for register, login, refresh, and me.
- Auth Middleware (Server): Bearer token validation and optional mock-token support.
- Config (Server): JWT secret, algorithm, and token expiration settings.
- Database (Server): SQLAlchemy models including User.

Key responsibilities:
- Client-side:
  - Initialize Dio with base URL and interceptors
  - Persist access and refresh tokens locally
  - Stream current user updates to UI
  - Validate passwords on the client before sending requests
- Server-side:
  - Hash and verify passwords with bcrypt
  - Issue short-lived access tokens and longer-lived refresh tokens
  - Validate bearer tokens for protected routes
  - Provide user profile endpoint

**Section sources**
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)
- [auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

## Architecture Overview
The authentication flow uses a dual-layer approach:
- Flutter side:
  - AuthService orchestrates login, registration, logout, and token refresh
  - AuthInterceptor ensures all outgoing requests carry the Authorization header and automatically attempts token refresh on 401 errors
  - Riverpod providers expose current user and login state to the UI
- Server side:
  - Auth router exposes endpoints for account management and token operations
  - Middleware validates bearer tokens and supports a mock token for development
  - Passwords are hashed with bcrypt; JWTs are signed with HS256 using a configurable secret

```mermaid
sequenceDiagram
participant UI as "Flutter UI"
participant Provider as "AuthProvider"
participant Service as "AuthService"
participant Interceptor as "AuthInterceptor"
participant Server as "FastAPI Server"
participant DB as "SQLAlchemy DB"
UI->>Provider : Watch isLoggedIn / currentUser
Provider->>Service : Read current user state
Service-->>Provider : User? or null
UI->>Service : login(email, password)
Service->>Server : POST /api/auth/login
Server->>DB : Lookup user by email
DB-->>Server : User record
Server->>Server : Verify password (bcrypt)
Server->>Server : Create JWT access + refresh tokens
Server-->>Service : {access_token, refresh_token}
Service->>Service : Save tokens locally
Service->>Server : GET /api/auth/me
Server->>DB : Fetch user profile
DB-->>Server : User profile
Server-->>Service : User object
Service-->>UI : Update current user stream
Note over Service,Interceptor : Subsequent requests include Authorization header
```

**Diagram sources**
- [auth_service.dart:97-152](file://platform/shared/shared_auth/lib/auth_service.dart#L97-L152)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [auth.py:102-113](file://platform/server/routers/auth.py#L102-L113)
- [auth.py:148-157](file://platform/server/routers/auth.py#L148-L157)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

## Detailed Component Analysis

### Flutter AuthService
Responsibilities:
- Initialize Dio with base URL, timeouts, and default headers
- Add AuthInterceptor to attach Authorization headers and handle 401 errors
- Manage current user state via a broadcast stream
- Persist access and refresh tokens using SharedPreferences
- Provide login, register, logout, and internal refresh helpers
- Enforce client-side password policy

Key behaviors:
- On initialization, if a persisted token exists, it sets the Authorization header and fetches the current user; otherwise, it attempts a token refresh if needed
- Login and register save tokens, then fetch the current user and update the stream
- Logout clears in-memory state, removes Authorization header, and deletes persisted tokens
- Internal refresh helper attempts to exchange refresh token for new tokens and re-fetch user

```mermaid
flowchart TD
Start(["Initialize AuthService"]) --> CheckMock{"Mock mode?"}
CheckMock --> |Yes| SetMockUser["Set mock user and return"]
CheckMock --> |No| LoadPrefs["Load tokens from SharedPreferences"]
LoadPrefs --> HasToken{"Has access token?"}
HasToken --> |Yes| SetHeader["Set Authorization header"]
SetHeader --> FetchMe["GET /api/auth/me"]
FetchMe --> MeSuccess{"200 OK?"}
MeSuccess --> |Yes| SetCurrentUser["Set current user and emit stream"]
MeSuccess --> |No| TryRefresh["_tryRefreshToken()"]
HasToken --> |No| EndInit(["Initialization complete"])
TryRefresh --> RefreshResult{"Refresh success?"}
RefreshResult --> |Yes| SetCurrentUser
RefreshResult --> |No| EndInit
```

**Diagram sources**
- [auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)
- [auth_service.dart:122-138](file://platform/shared/shared_auth/lib/auth_service.dart#L122-L138)

**Section sources**
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)

### Flutter AuthInterceptor
Responsibilities:
- Intercept Dio errors and detect 401 Unauthorized responses
- Attempt automatic token refresh using the stored refresh token
- Persist updated tokens upon successful refresh
- Re-attempt the original request after refresh

Behavioral notes:
- The interceptor creates a separate Dio instance configured with the base URL to call the refresh endpoint
- If refresh fails, it still forwards the original error to the caller

```mermaid
flowchart TD
OnError["onError(err)"] --> Is401{"Status 401?"}
Is401 --> |No| NextErr["handler.next(err)"]
Is401 --> |Yes| TryAutoRefresh["_tryAutoRefresh()"]
TryAutoRefresh --> RefreshOK{"Refresh succeeded?"}
RefreshOK --> |Yes| RetryReq["handler.next(err) to retry original request"]
RefreshOK --> |No| NextErr
```

**Diagram sources**
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)

**Section sources**
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)

### Flutter AuthProviders
Responsibilities:
- Expose current user and login status through Riverpod providers
- Allow UI components to reactively observe authentication state

Usage pattern:
- UI watches isLoggedInProvider to gate protected screens
- UI watches currentUserProvider to display user details

**Section sources**
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

### Flutter Models
Responsibilities:
- Define User and AuthTokens classes with JSON serialization/deserialization
- Ensure consistent data contracts between client and server

Notes:
- User includes id, username, email, createdAt
- AuthTokens includes accessToken and refreshToken

**Section sources**
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)

### Server Auth Router
Endpoints:
- POST /api/auth/register: Creates a new user with hashed password and returns tokens
- POST /api/auth/login: Verifies credentials and returns tokens
- POST /api/auth/refresh: Validates refresh token and issues new tokens
- GET /api/auth/me: Returns current user profile when authenticated

Security measures:
- Password hashing with bcrypt
- JWT encoding/decoding with HS256 using a configurable secret
- Token payload validation and type checks for refresh tokens
- Conflict detection for duplicate usernames or emails

```mermaid
sequenceDiagram
participant Client as "Flutter App"
participant Router as "Auth Router"
participant DB as "SQLAlchemy DB"
Client->>Router : POST /api/auth/register
Router->>DB : Check existing username/email
DB-->>Router : Result
Router->>DB : Insert new user with hashed password
Router->>Router : Create access + refresh tokens
Router-->>Client : Tokens
Client->>Router : POST /api/auth/login
Router->>DB : Find user by email
DB-->>Router : User
Router->>Router : Verify password (bcrypt)
Router->>Router : Create tokens
Router-->>Client : Tokens
Client->>Router : POST /api/auth/refresh
Router->>Router : Decode refresh token and validate type
Router->>DB : Confirm user exists
Router->>Router : Create new tokens
Router-->>Client : Tokens
Client->>Router : GET /api/auth/me
Router->>Router : Validate bearer token (middleware)
Router->>DB : Fetch user profile
Router-->>Client : User profile
```

**Diagram sources**
- [auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

**Section sources**
- [auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)

### Server Auth Middleware
Responsibilities:
- Extract and validate bearer tokens from incoming requests
- Support a development-only mock token for local testing
- Resolve user ID from JWT payload and ensure user existence

Behavioral notes:
- get_current_user enforces authentication and returns user_id
- get_optional_user allows optional authentication where present

```mermaid
flowchart TD
Request["Incoming Request"] --> Extract["Extract Authorization header"]
Extract --> MockCheck{"Token == 'mock-token'?"}
MockCheck --> |Yes| MockFlow["Ensure mock user exists<br/>Return 'mock-user'"]
MockCheck --> |No| Decode["Decode JWT with secret and algorithm"]
Decode --> Valid{"Valid payload and sub?"}
Valid --> |No| Unauthorized["HTTP 401 Invalid token"]
Valid --> |Yes| Lookup["Lookup user by id"]
Lookup --> Found{"User found?"}
Found --> |No| Unauthorized
Found --> |Yes| ReturnId["Return user_id"]
```

**Diagram sources**
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)

**Section sources**
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)

### Server Configuration and Database
Configuration:
- Secret key, algorithm, and token expiration durations are defined in Settings
- Database URL and other service URLs are configurable via environment variables

Database:
- User model includes unique username and email fields, password hash, and timestamps
- Other domain models exist but are not directly involved in authentication

**Section sources**
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

## Dependency Analysis
Component relationships:
- AuthService depends on Dio, SharedPreferences, and AuthInterceptor
- AuthInterceptor depends on Dio and SharedPreferences
- AuthProviders depend on AuthService
- Auth Router depends on FastAPI dependencies, Pydantic models, SQLAlchemy sessions, bcrypt, and JWT utilities
- Auth Middleware depends on FastAPI security, JWT utilities, and SQLAlchemy sessions
- Server configuration centralizes JWT parameters and database connection settings

```mermaid
graph LR
AS["AuthService"] --> DI["Dio"]
AS --> SP["SharedPreferences"]
AS --> AI["AuthInterceptor"]
AP["AuthProvider"] --> AS
AI --> DI
AI --> SP
AR["Auth Router"] --> MW["Auth Middleware"]
AR --> CFG["Config"]
AR --> DBM["Database Models"]
MW --> CFG
MW --> DBM
```

**Diagram sources**
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

**Section sources**
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [config.py:6-23](file://platform/server/config.py#L6-L23)
- [database.py:22-31](file://platform/server/database.py#L22-L31)

## Performance Considerations
- Network timeouts: Dio is configured with connect and receive timeouts to avoid hanging requests.
- Token refresh overhead: Automatic refresh adds an extra network call on 401; consider batching retries or caching strategies if necessary.
- Password hashing cost: bcrypt is intentionally slow; keep password length within limits to avoid excessive processing time.
- Database queries: Authentication endpoints perform minimal queries; ensure indexes on email and id columns for optimal lookup performance.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- 401 Unauthorized on protected endpoints:
  - Ensure AccessToken is present in Authorization header
  - Verify refresh token exists and is valid; if invalid, force re-login
- Token refresh failures:
  - Check that refresh token is persisted and matches server expectations
  - Confirm server secret and algorithm match client expectations
- Login/register failures:
  - Validate email format and password policy on the client
  - Check for duplicate username/email conflicts on the server
- Mock mode behavior:
  - When mockMode is enabled, the client sets a mock user and uses a mock token recognized by the server middleware

Operational tips:
- Clear persisted tokens if experiencing inconsistent states
- Log network errors from Dio interceptors to diagnose refresh flows
- Verify server configuration values for JWT secret and algorithms

**Section sources**
- [auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)
- [auth_service.dart:122-138](file://platform/shared/shared_auth/lib/auth_service.dart#L122-L138)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [auth.py:116-145](file://platform/server/routers/auth.py#L116-L145)
- [auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)

## Conclusion
Pixel Listen’s authentication system combines a robust Flutter client with a secure FastAPI server:
- The client manages tokens, persists sessions, and streams user state to the UI
- The server enforces strong password hashing, issues short-lived access tokens and longer-lived refresh tokens, and validates bearer tokens for protected routes
- The architecture supports cross-platform operation through shared Dart code and standard HTTP/JWT mechanisms
- Security best practices include bcrypt hashing, HS256-signed JWTs, explicit token type checks, and mock token support for development

[No sources needed since this section summarizes without analyzing specific files]