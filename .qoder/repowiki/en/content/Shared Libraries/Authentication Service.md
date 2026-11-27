# Authentication Service

<cite>
**Referenced Files in This Document**
- [api_config.dart](file://platform/shared/shared_auth/lib/api_config.dart)
- [auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [auth_interceptor.dart](file://platform/shared/shared_auth/lib/auth_interceptor.dart)
- [auth_provider.dart](file://platform/shared/shared_auth/lib/auth_provider.dart)
- [models.dart](file://platform/shared/shared_auth/lib/models.dart)
- [shared_auth.dart](file://platform/shared/shared_auth/lib/shared_auth.dart)
</cite>

## Update Summary
**Changes Made**
- Added new ApiConfig section documenting centralized API configuration management
- Updated initialization examples to use ApiConfig.baseUrl() method
- Enhanced architecture diagrams to include ApiConfig component
- Updated usage examples to demonstrate proper API configuration patterns
- Added security considerations for backend URL management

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
This document describes the shared authentication service used across Flutter clients and its integration with a backend API. It covers user session management, token storage and refresh mechanisms, automatic persistence, HTTP interceptor behavior for header injection and unauthorized error handling, reactive state via providers, centralized API configuration management, security considerations, usage examples for widgets and route protection, and the complete API surface.

## Project Structure
The authentication package is organized into focused modules:
- Models define data contracts for users and tokens.
- AuthService centralizes network calls, session state, and token lifecycle.
- AuthInterceptor handles per-request headers and 401 recovery.
- Providers expose reactive state to Flutter UI.
- ApiConfig provides centralized API configuration management.
- A single barrel file exports the public API.

```mermaid
graph TB
subgraph "Shared Auth Package"
AC["api_config.dart"]
M["models.dart"]
S["auth_service.dart"]
I["auth_interceptor.dart"]
P["auth_provider.dart"]
E["shared_auth.dart"]
end
E --> AC
E --> S
E --> I
E --> P
E --> M
S --> I
S --> M
S --> AC
P --> S
P --> M
I --> AC
```

**Diagram sources**
- [shared_auth.dart:1-5](file://platform/shared/shared_auth/lib/shared_auth.dart#L1-L5)
- [api_config.dart:1-19](file://platform/shared/shared_auth/lib/api_config.dart#L1-L19)
- [auth_service.dart:1-180](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L180)
- [auth_interceptor.dart:1-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L43)
- [auth_provider.dart:1-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L11)
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)

**Section sources**
- [shared_auth.dart:1-5](file://platform/shared/shared_auth/lib/shared_auth.dart#L1-L5)

## Core Components
- Models: User and AuthTokens define typed payloads for API responses and local token storage.
- AuthService: Static facade that initializes Dio, manages current user stream, performs login/register/logout, persists tokens, and refreshes sessions.
- AuthInterceptor: Dio interceptor that attaches Authorization headers and retries failed requests after refreshing tokens on 401.
- Providers: Riverpod providers exposing current user and login status reactively.
- ApiConfig: Centralized API configuration management providing base URL access from SharedPreferences with caching.

Key responsibilities:
- Session initialization and restoration from persistent storage.
- Token lifecycle (save, inject, refresh).
- Reactive user state broadcasting.
- Centralized HTTP configuration and error handling.
- Unified backend URL management with default fallbacks.

**Section sources**
- [models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)
- [auth_interceptor.dart:4-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L4-L43)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [api_config.dart:5-19](file://platform/shared/shared_auth/lib/api_config.dart#L5-L19)

## Architecture Overview
The authentication flow combines a static service layer with an HTTP interceptor, reactive providers, and centralized API configuration.

```mermaid
sequenceDiagram
participant App as "App/Widgets"
participant Provider as "Riverpod Providers"
participant Service as "AuthService"
participant Config as "ApiConfig"
participant Dio as "Dio Client"
participant Interceptor as "AuthInterceptor"
participant Storage as "SharedPreferences"
participant Server as "Backend API"
App->>Service : initialize(mockMode)
Service->>Config : baseUrl()
Config->>Storage : read backend_url
Storage-->>Config : cached URL or default
Config-->>Service : base URL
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
Interceptor->>Config : currentBaseUrl
Config-->>Interceptor : cached base URL
Interceptor->>Server : request
Server-->>Dio : 401 Unauthorized
Dio->>Interceptor : onError(401)
Interceptor->>Storage : read refresh_token
Interceptor->>Config : currentBaseUrl
Interceptor->>Server : POST /api/auth/refresh
Server-->>Interceptor : new tokens
Interceptor->>Storage : persist tokens
Interceptor->>Dio : retry original request
```

**Diagram sources**
- [auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)
- [auth_service.dart:122-138](file://platform/shared/shared_auth/lib/auth_service.dart#L122-L138)
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [api_config.dart:11-19](file://platform/shared/shared_auth/lib/api_config.dart#L11-L19)

## Detailed Component Analysis

### ApiConfig
Responsibilities:
- Provide centralized access to backend API base URL configuration.
- Cache base URL from SharedPreferences for performance.
- Offer both async and sync access methods for different use cases.
- Maintain default fallback URL when no configuration exists.

Important behaviors:
- Async baseUrl() method reads from SharedPreferences and caches the result.
- Sync currentBaseUrl getter returns cached value or default fallback.
- Default base URL is 'http://localhost:8000'.
- Configuration is stored under 'backend_url' key in SharedPreferences.

```mermaid
flowchart TD
Start([Access Base URL]) --> Method{"Method Type?"}
Method --> |Async| AsyncCall["baseUrl()"]
Method --> |Sync| SyncCall["currentBaseUrl"]
AsyncCall --> GetPrefs["Read SharedPreferences"]
GetPrefs --> CacheCheck{"Cached value?"}
CacheCheck --> |No| ReadValue["Read 'backend_url' from prefs"]
CacheCheck --> |Yes| UseCache["Use cached value"]
ReadValue --> SetCache["Set cache"]
SetCache --> ReturnAsync["Return URL"]
UseCache --> ReturnAsync
SyncCall --> CheckCache{"Has cached value?"}
CheckCache --> |Yes| ReturnSync["Return cached URL"]
CheckCache --> |No| ReturnDefault["Return default URL"]
ReturnAsync --> End([URL Available])
ReturnSync --> End
ReturnDefault --> End
```

**Diagram sources**
- [api_config.dart:11-19](file://platform/shared/shared_auth/lib/api_config.dart#L11-L19)

**Section sources**
- [api_config.dart:1-19](file://platform/shared/shared_auth/lib/api_config.dart#L1-L19)

### AuthService
Responsibilities:
- Initialize Dio with base URL from ApiConfig, timeouts, and default headers.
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
- [auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)
- [auth_service.dart:122-138](file://platform/shared/shared_auth/lib/auth_service.dart#L122-L138)

**Section sources**
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)

### AuthInterceptor
Responsibilities:
- Intercept errors and detect 401 Unauthorized responses.
- Attempt to refresh tokens using the stored refresh token.
- Persist newly issued tokens and retry the original request automatically.
- Use centralized ApiConfig for base URL resolution.

Behavioral notes:
- If no refresh token is available, it passes the error downstream without retry.
- The interceptor creates a temporary Dio instance for the refresh call using ApiConfig.currentBaseUrl.

```mermaid
flowchart TD
OnError(["onError(err)"]) --> Is401{"Status 401?"}
Is401 --> |No| NextErr["handler.next(err)"]
Is401 --> |Yes| ReadRT["Read refresh_token from storage"]
ReadRT --> HasRT{"Refresh token present?"}
HasRT --> |No| NextErr
HasRT --> |Yes| GetBase["Get base URL from ApiConfig"]
GetBase --> CallRefresh["POST /api/auth/refresh"]
CallRefresh --> RefreshOK{"Success?"}
RefreshOK --> |Yes| SaveTokens["Persist new tokens"]
SaveTokens --> Retry["handler.next(original error)"]
RefreshOK --> |No| NextErr
```

**Diagram sources**
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)

**Section sources**
- [auth_interceptor.dart:1-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L43)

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
SharedAuth["shared_auth.dart"] --> ApiConfig["api_config.dart"]
SharedAuth --> AuthService["auth_service.dart"]
SharedAuth --> AuthInterceptor["auth_interceptor.dart"]
SharedAuth --> AuthProvider["auth_provider.dart"]
SharedAuth --> Models["models.dart"]
AuthService --> Dio["dio"]
AuthService --> SP["shared_preferences"]
AuthService --> Models
AuthService --> ApiConfig
AuthInterceptor --> Dio
AuthInterceptor --> SP
AuthInterceptor --> ApiConfig
AuthProvider --> Riverpod["flutter_riverpod"]
AuthProvider --> AuthService
AuthProvider --> Models
```

**Diagram sources**
- [shared_auth.dart:1-5](file://platform/shared/shared_auth/lib/shared_auth.dart#L1-L5)
- [api_config.dart:1-19](file://platform/shared/shared_auth/lib/api_config.dart#L1-L19)
- [auth_service.dart:1-8](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L8)
- [auth_interceptor.dart:1-4](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L4)
- [auth_provider.dart:1-3](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L3)

**Section sources**
- [auth_service.dart:1-8](file://platform/shared/shared_auth/lib/auth_service.dart#L1-L8)
- [auth_interceptor.dart:1-4](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L1-L4)
- [auth_provider.dart:1-3](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L3)

## Performance Considerations
- Dio initialization is performed once during AuthService.initialize; reuse the singleton client for all requests.
- Broadcast stream ensures late listeners receive the latest user snapshot without extra network calls.
- Token refresh is attempted only on 401 to minimize unnecessary network overhead.
- SharedPreferences operations are asynchronous; batch token writes where possible to reduce I/O.
- ApiConfig caches base URL to avoid repeated SharedPreferences reads.

[No sources needed since this section provides general guidance]

## Security Considerations
Current implementation details:
- Tokens are stored in SharedPreferences as plain strings.
- Authorization header is attached to requests via Dio options and interceptor.
- Basic password validation is enforced before registration.
- Backend URL is managed centrally through ApiConfig with SharedPreferences storage.

Recommendations:
- Prefer platform-specific secure storage (e.g., flutter_secure_storage) for tokens to avoid plaintext persistence.
- Validate token expiry client-side and proactively refresh before expiration.
- Implement token rotation and revocation strategies on the server.
- Use HTTPS-only endpoints and enforce certificate pinning where appropriate.
- Sanitize and validate all inputs on both client and server.
- Avoid logging sensitive data such as tokens or credentials.
- Secure backend URL configuration to prevent tampering.
- Validate base URL format and protocol (HTTPS preferred).

**Updated** Added security considerations for centralized API configuration management including backend URL validation and protection against tampering.

[No sources needed since this section provides general guidance]

## Usage Examples

### Configure API Base URL
- Set the backend URL in your settings page using SharedPreferences.
- The ApiConfig will automatically read and cache this value.

```dart
// In your settings page
final prefs = await SharedPreferences.getInstance();
await prefs.setString('backend_url', 'https://your-api-domain.com');
```

**Section sources**
- [api_config.dart:11-19](file://platform/shared/shared_auth/lib/api_config.dart#L11-L19)

### Initialize the Authentication Service
- Call AuthService.initialize early in your app bootstrap.
- The service will automatically use ApiConfig for base URL resolution.
- Optionally enable mockMode for development to seed a demo user.

```mermaid
sequenceDiagram
participant Main as "main()"
participant Service as "AuthService"
participant Config as "ApiConfig"
participant SP as "SharedPreferences"
participant Server as "Backend API"
Main->>Service : initialize(mockMode)
Service->>Config : baseUrl()
Config->>SP : getInstance()
SP-->>Config : backend_url or default
Config-->>Service : base URL
Service->>SP : read tokens
Service->>Server : GET /api/auth/me (if token exists)
Server-->>Service : User or error
Service->>Service : _tryRefreshToken() on error
```

**Diagram sources**
- [auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)
- [auth_service.dart:122-138](file://platform/shared/shared_auth/lib/auth_service.dart#L122-L138)
- [api_config.dart:11-19](file://platform/shared/shared_auth/lib/api_config.dart#L11-L19)

**Section sources**
- [auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)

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
- [auth_service.dart:97-110](file://platform/shared/shared_auth/lib/auth_service.dart#L97-L110)
- [auth_service.dart:148-152](file://platform/shared/shared_auth/lib/auth_service.dart#L148-L152)

**Section sources**
- [auth_service.dart:97-110](file://platform/shared/shared_auth/lib/auth_service.dart#L97-L110)
- [auth_service.dart:148-152](file://platform/shared/shared_auth/lib/auth_service.dart#L148-L152)

### Register Flow
- Validate password locally (AuthService.validatePassword enforces rules).
- Call AuthService.register and store tokens.

**Section sources**
- [auth_service.dart:78-95](file://platform/shared/shared_auth/lib/auth_service.dart#L78-L95)
- [auth_service.dart:154-175](file://platform/shared/shared_auth/lib/auth_service.dart#L154-L175)

### Logout Flow
- Call AuthService.logout to clear in-memory state, remove headers, and delete tokens from storage.
- UI will rebuild to reflect logged-out state.

**Section sources**
- [auth_service.dart:112-120](file://platform/shared/shared_auth/lib/auth_service.dart#L112-L120)

### Protecting Routes
- Use isLoggedInProvider to guard routes and redirect unauthenticated users.
- Use currentUserProvider to display user-specific content.

**Section sources**
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

## API Surface

### ApiConfig
- baseUrl()
  - Async method that reads base URL from SharedPreferences and caches it.
  - Returns the configured backend URL or default fallback.
- currentBaseUrl
  - Sync getter that returns cached base URL or default fallback.
  - Useful for immediate access without async/await.

**Section sources**
- [api_config.dart:11-19](file://platform/shared/shared_auth/lib/api_config.dart#L11-L19)

### AuthService
- initialize({bool mockMode})
  - Initializes Dio with base URL from ApiConfig, adds AuthInterceptor, restores session if tokens exist, and validates current user.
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
- [auth_service.dart:9-180](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L180)

### AuthInterceptor
- onError(DioException, ErrorInterceptorHandler)
  - Handles 401 errors by attempting token refresh and retrying the original request.

**Section sources**
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)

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
  - Resolution: Ensure refresh token is persisted and valid; verify server's /api/auth/refresh endpoint returns proper tokens.
- Session not restored on app start
  - Cause: No token found or token invalid and refresh fails.
  - Resolution: Confirm tokens are saved after login/register; check network connectivity and server availability.
- Header not attached to requests
  - Cause: Dio not initialized or AuthInterceptor not added.
  - Resolution: Call AuthService.initialize before making any API calls.
- UI does not update after login/logout
  - Cause: Not watching providers or not rebuilding affected widgets.
  - Resolution: Use ref.watch(currentUserProvider) or ref.watch(isLoggedInProvider) in widgets.
- Wrong API endpoint being called
  - Cause: Incorrect backend URL configuration in SharedPreferences.
  - Resolution: Verify 'backend_url' is set correctly in settings; check ApiConfig.currentBaseUrl returns expected value.
- Base URL not loading
  - Cause: SharedPreferences not initialized or permission issues.
  - Resolution: Ensure SharedPreferences is accessible; check for storage permissions on mobile platforms.

**Updated** Added troubleshooting entries for API configuration issues related to ApiConfig.

**Section sources**
- [auth_interceptor.dart:6-43](file://platform/shared/shared_auth/lib/auth_interceptor.dart#L6-L43)
- [auth_service.dart:37-76](file://platform/shared/shared_auth/lib/auth_service.dart#L37-L76)
- [auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)
- [api_config.dart:11-19](file://platform/shared/shared_auth/lib/api_config.dart#L11-L19)

## Conclusion
The shared authentication service provides a cohesive solution for managing user sessions, token lifecycle, and reactive UI state in Flutter applications. With the addition of centralized API configuration management through ApiConfig, the service now offers unified backend URL management with caching and fallback support. It integrates tightly with Dio for HTTP communication, uses SharedPreferences for both token and configuration persistence, and exposes simple APIs for common authentication workflows. For production-grade security, consider migrating to secure storage, implementing proactive token refresh, enforcing strict input validation and transport security, and securing backend URL configuration against tampering.

**Updated** Enhanced conclusion to reflect the addition of centralized API configuration management capabilities.

[No sources needed since this section summarizes without analyzing specific files]