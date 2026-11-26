# Authentication Service

<cite>
**Referenced Files in This Document**
- [auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [auth_interceptor.dart](file://platform/shared/shared_auth/lib/auth_interceptor.dart)
- [auth_provider.dart](file://platform/shared/shared_auth/lib/auth_provider.dart)
- [models.dart](file://platform/shared/shared_auth/lib/models.dart)
- [shared_auth.dart](file://platform/shared/shared_auth/lib/shared_auth.dart)
</cite>

## Table of Contents
1. [Introduction](#introduction)
2. [Project Structure](#project-structure)
3. [Core Components](#core-components)
4. [Architecture Overview](#architecture-overview)
5. [Detailed Component Analysis](#detailed-component-analysis)
6. [Dependency Analysis](#dependency-analysis)
7. [Performance Considerations](#performance-considerations)
8. [Security Considerations](#security-considerations)
9. [Usage Examples](#usage-examples)
10. [API Surface](#api-surface)
11. [Troubleshooting Guide](#troubleshooting-guide)
12. [Conclusion](#conclusion)

## Introduction
This document describes the shared authentication service used across Flutter clients and its integration with a backend API. It covers user session management, token storage and refresh mechanisms, automatic persistence, HTTP interceptor behavior for header injection and unauthorized error handling, reactive state via providers, security considerations, usage examples for widgets and route protection, and the complete API surface.

## Project Structure
The authentication package is organized into focused modules:
- Models define data contracts for users and tokens.
- AuthService centralizes network calls, session state, and token lifecycle.
- AuthInterceptor handles per-request headers and 401 recovery.
- Providers expose reactive state to Flutter UI.
- A single barrel file exports the public API.

```mermaid
graph TB
subgraph "Shared Auth Package"
M["models.dart"]
S["auth_service.dart"]
I["auth_interceptor.dart"]
P["auth_provider.dart"]
E["shared_auth.dart"]
end
E --> S
E --> I
E --> P
E --> M
S --> I
S --> M
P --> S
P --> M
```

**Diagram sources**
- [shared_auth.dart:1-4](file://platform/shared/shared_auth/lib/shared_auth.dart#L1-L4)
- [auth_service.dart:1-168](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L168)
- [auth_interceptor.dart:1-41](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L41)
- [auth_provider.dart:1-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L11)
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)

**Section sources**
- [shared_auth.dart:1-4](file://platform/shared/shared_auth/lib/shared_auth.dart#L1-L4)

## Core Components
- Models: User and AuthTokens define typed payloads for API responses and local token storage.
- AuthService: Static facade that initializes Dio, manages current user stream, performs login/register/logout, persists tokens, and refreshes sessions.
- AuthInterceptor: Dio interceptor that attaches Authorization headers and retries failed requests after refreshing tokens on 401.
- Providers: Riverpod providers exposing current user and login status reactively.

Key responsibilities:
- Session initialization and restoration from persistent storage.
- Token lifecycle (save, inject, refresh).
- Reactive user state broadcasting.
- Centralized HTTP configuration and error handling.

**Section sources**
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)
- [auth_service.dart:9-168](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L168)
- [auth_interceptor.dart:4-41](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L4-L41)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

## Architecture Overview
The authentication flow combines a static service layer with an HTTP interceptor and reactive providers.

```mermaid
sequenceDiagram
participant App as "App/Widgets"
participant Provider as "Riverpod Providers"
participant Service as "AuthService"
participant Dio as "Dio Client"
participant Interceptor as "AuthInterceptor"
participant Storage as "SharedPreferences"
participant Server as "Backend API"
App->>Service : initialize()
Service->>Storage : read tokens
alt Has token
Service->>Dio : set Authorization header
Service->>Server : GET /api/auth/me
Server-->>Service : User or error
Service->>Service : _tryRefreshToken() on error
else No token
Service-->>App : not logged in
end
App->>Provider : watch isLoggedIn/currentUser
Provider-->>App : reactive state updates
Note over Dio,Interceptor : All outgoing requests pass through interceptor
Dio->>Interceptor : request
Interceptor->>Dio : attach Authorization header
Dio->>Server : request
Server-->>Dio : 401 Unauthorized
Dio->>Interceptor : onError(401)
Interceptor->>Storage : read refresh_token
Interceptor->>Server : POST /api/auth/refresh
Server-->>Interceptor : new tokens
Interceptor->>Storage : persist tokens
Interceptor->>Dio : retry original request
```

**Diagram sources**
- [auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)
- [auth_service.dart:111-127](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L127)
- [auth_interceptor.dart:6-40](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L40)

## Detailed Component Analysis

### AuthService
Responsibilities:
- Initialize Dio with base URL, timeouts, and default headers.
- Attach AuthInterceptor to all requests.
- Restore session at startup by reading persisted tokens and validating them against the server.
- Provide login, register, logout, and token refresh flows.
- Broadcast current user changes via a broadcast stream.

Important behaviors:
- On app start, if a token exists, it sets the Authorization header and fetches the current user; on failure, it attempts a token refresh.
- Login/register save tokens and immediately fetch the current user.
- Logout clears in-memory user, broadcasts null, removes Authorization header, and deletes both access and refresh tokens from storage.
- Password validation enforces minimum length and character class requirements before registration.

```mermaid
flowchart TD
Start([Initialize]) --> CheckToken{"Has persisted token?"}
CheckToken --> |No| Idle["Not logged in"]
CheckToken --> |Yes| SetHeader["Set Authorization header"]
SetHeader --> FetchMe["GET /api/auth/me"]
FetchMe --> MeOk{"Success?"}
MeOk --> |Yes| UpdateUser["Update currentUser + broadcast"]
MeOk --> |No| TryRefresh["_tryRefreshToken()"]
TryRefresh --> RefreshOk{"Refresh success?"}
RefreshOk --> |Yes| UpdateUser
RefreshOk --> |No| Idle
UpdateUser --> End([Ready])
Idle --> End
```

**Diagram sources**
- [auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)
- [auth_service.dart:111-127](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L127)

**Section sources**
- [auth_service.dart:9-168](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L168)

### AuthInterceptor
Responsibilities:
- Intercept errors and detect 401 Unauthorized responses.
- Attempt to refresh tokens using the stored refresh token.
- Persist newly issued tokens and retry the original request automatically.

Behavioral notes:
- If no refresh token is available, it passes the error downstream without retry.
- The interceptor creates a temporary Dio instance for the refresh call with a fixed base URL.

```mermaid
flowchart TD
OnError(["onError(err)"]) --> Is401{"Status 401?"}
Is401 --> |No| NextErr["handler.next(err)"]
Is401 --> |Yes| ReadRT["Read refresh_token from storage"]
ReadRT --> HasRT{"Refresh token present?"}
HasRT --> |No| NextErr
HasRT --> |Yes| CallRefresh["POST /api/auth/refresh"]
CallRefresh --> RefreshOK{"Success?"}
RefreshOK --> |Yes| SaveTokens["Persist new tokens"]
SaveTokens --> Retry["handler.next(original error)"]
RefreshOK --> |No| NextErr
```

**Diagram sources**
- [auth_interceptor.dart:6-40](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L40)

**Section sources**
- [auth_interceptor.dart:1-41](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L41)

### Providers
Responsibilities:
- Expose current user and login status via Riverpod providers.
- Derive isLoggedIn from the presence of a current user.

Integration:
- Widgets can watch these providers to rebuild when authentication state changes.

**Section sources**
- [auth_provider.dart:1-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L11)

### Models
Responsibilities:
- Define User and AuthTokens types with JSON serialization helpers.
- Used by AuthService and interceptors to parse API responses and manage tokens.

**Section sources**
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)

## Dependency Analysis
The following diagram shows how components depend on each other and external packages.

```mermaid
graph LR
SharedAuth["shared_auth.dart"] --> AuthService["auth_service.dart"]
SharedAuth --> AuthInterceptor["auth_interceptor.dart"]
SharedAuth --> AuthProvider["auth_provider.dart"]
SharedAuth --> Models["models.dart"]
AuthService --> Dio["dio"]
AuthService --> SP["shared_preferences"]
AuthService --> Models
AuthInterceptor --> Dio
AuthInterceptor --> SP
AuthProvider --> Riverpod["flutter_riverpod"]
AuthProvider --> AuthService
AuthProvider --> Models
```

**Diagram sources**
- [shared_auth.dart:1-4](file://platform/shared/shared_auth/lib/shared_auth.dart#L1-L4)
- [auth_service.dart:1-8](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L8)
- [auth_interceptor.dart:1-3](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L3)
- [auth_provider.dart:1-3](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L3)

**Section sources**
- [auth_service.dart:1-8](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L8)
- [auth_interceptor.dart:1-3](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L3)
- [auth_provider.dart:1-3](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L3)

## Performance Considerations
- Dio initialization is performed once during AuthService.initialize; reuse the singleton client for all requests.
- Broadcast stream ensures late listeners receive the latest user snapshot without extra network calls.
- Token refresh is attempted only on 401 to minimize unnecessary network overhead.
- SharedPreferences operations are asynchronous; batch token writes where possible to reduce I/O.

[No sources needed since this section provides general guidance]

## Security Considerations
Current implementation details:
- Tokens are stored in SharedPreferences as plain strings.
- Authorization header is attached to requests via Dio options and interceptor.
- Basic password validation is enforced before registration.

Recommendations:
- Prefer platform-specific secure storage (e.g., flutter_secure_storage) for tokens to avoid plaintext persistence.
- Validate token expiry client-side and proactively refresh before expiration.
- Implement token rotation and revocation strategies on the server.
- Use HTTPS-only endpoints and enforce certificate pinning where appropriate.
- Sanitize and validate all inputs on both client and server.
- Avoid logging sensitive data such as tokens or credentials.

[No sources needed since this section provides general guidance]

## Usage Examples

### Initialize the Authentication Service
- Call AuthService.initialize early in your app bootstrap with the correct baseUrl.
- Optionally enable mockMode for development to seed a demo user.

```mermaid
sequenceDiagram
participant Main as "main()"
participant Service as "AuthService"
participant SP as "SharedPreferences"
participant Server as "Backend API"
Main->>Service : initialize(baseUrl, mockMode)
Service->>SP : getInstance()
Service->>Server : GET /api/auth/me (if token exists)
Server-->>Service : User or error
Service->>Service : _tryRefreshToken() on error
```

**Diagram sources**
- [auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)
- [auth_service.dart:111-127](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L127)

**Section sources**
- [auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)

### Login Flow
- Collect email and password from a form.
- Call AuthService.login and handle returned tokens.
- On success, the current user is fetched and broadcasted; UI reacts via providers.

```mermaid
sequenceDiagram
participant Form as "Login Form"
participant Service as "AuthService"
participant Dio as "Dio"
participant Server as "Backend API"
participant Provider as "Providers"
Form->>Service : login(email, password)
Service->>Dio : POST /api/auth/login
Dio->>Server : request
Server-->>Dio : {access_token, refresh_token}
Dio-->>Service : response
Service->>Service : _saveTokens()
Service->>Service : _fetchCurrentUser()
Service->>Provider : broadcast user
Provider-->>Form : rebuild UI
```

**Diagram sources**
- [auth_service.dart:87-100](file://platform/shared/shared_auth/lib/auth_service.dart#L87-L100)
- [auth_service.dart:129-140](file://platform/shared/shared_auth/lib/auth_service.dart#L129-L140)

**Section sources**
- [auth_service.dart:87-100](file://platform/shared/shared_auth/lib/auth_service.dart#L87-L100)
- [auth_service.dart:129-140](file://platform/shared/shared_auth/lib/auth_service.dart#L129-L140)

### Register Flow
- Validate password locally (AuthService.validatePassword enforces rules).
- Call AuthService.register and store tokens.

**Section sources**
- [auth_service.dart:68-85](file://platform/shared/shared_auth/lib/auth_service.dart#L68-L85)
- [auth_service.dart:142-163](file://platform/shared/shared_auth/lib/auth_service.dart#L142-L163)

### Logout Flow
- Call AuthService.logout to clear in-memory state, remove headers, and delete tokens from storage.
- UI will rebuild to reflect logged-out state.

**Section sources**
- [auth_service.dart:102-109](file://platform/shared/shared_auth/lib/auth_service.dart#L102-L109)

### Protecting Routes
- Use isLoggedInProvider to guard routes and redirect unauthenticated users.
- Use currentUserProvider to display user-specific content.

**Section sources**
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

## API Surface

### AuthService
- initialize({bool mockMode, String baseUrl})
  - Initializes Dio, adds AuthInterceptor, restores session if tokens exist, and validates current user.
- register({required String username, required String email, required String password})
  - Validates password, registers user, saves tokens, and fetches current user.
- login({required String email, required String password})
  - Authenticates user, saves tokens, and fetches current user.
- logout()
  - Clears current user, removes Authorization header, and deletes tokens from storage.
- dio
  - Returns the configured Dio client used for all authenticated requests.
- userStream
  - Broadcast stream emitting the current user whenever it changes.
- currentUser
  - Current user object or null if not logged in.
- isLoggedIn
  - Boolean indicating whether a user is currently logged in.

Internal methods (not exported):
- _tryRefreshToken()
- _saveTokens(AuthTokens)
- _fetchCurrentUser()
- _validatePassword(String)

**Section sources**
- [auth_service.dart:9-168](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L168)

### AuthInterceptor
- onError(DioException, ErrorInterceptorHandler)
  - Handles 401 errors by attempting token refresh and retrying the original request.

**Section sources**
- [auth_interceptor.dart:4-41](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L4-L41)

### Providers
- currentUserProvider
  - Provides the current User? from AuthService.currentUser.
- isLoggedInProvider
  - Provides a boolean derived from the presence of a current user.

**Section sources**
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

### Models
- User
  - Fields: id, username, email, createdAt.
  - Methods: fromJson, toJson.
- AuthTokens
  - Fields: accessToken, refreshToken.
  - Method: fromJson.

**Section sources**
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)

## Troubleshooting Guide

Common issues and resolutions:
- 401 Unauthorized loop
  - Cause: Missing or invalid refresh token; interceptor cannot recover.
  - Resolution: Ensure refresh token is persisted and valid; verify server’s /api/auth/refresh endpoint returns proper tokens.
- Session not restored on app start
  - Cause: No token found or token invalid and refresh fails.
  - Resolution: Confirm tokens are saved after login/register; check network connectivity and server availability.
- Header not attached to requests
  - Cause: Dio not initialized or AuthInterceptor not added.
  - Resolution: Call AuthService.initialize before making any API calls.
- UI does not update after login/logout
  - Cause: Not watching providers or not rebuilding affected widgets.
  - Resolution: Use ref.watch(currentUserProvider) or ref.watch(isLoggedInProvider) in widgets.

**Section sources**
- [auth_interceptor.dart:6-40](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L40)
- [auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

## Conclusion
The shared authentication service provides a cohesive solution for managing user sessions, token lifecycle, and reactive UI state in Flutter applications. It integrates tightly with Dio for HTTP communication, uses SharedPreferences for token persistence, and exposes simple APIs for common authentication workflows. For production-grade security, consider migrating to secure storage, implementing proactive token refresh, and enforcing strict input validation and transport security.

[No sources needed since this section summarizes without analyzing specific files]