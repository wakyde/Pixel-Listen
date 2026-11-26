# Authentication API

<cite>
**Referenced Files in This Document**
- [platform/server/routers/auth.py](file://platform/server/routers/auth.py)
- [platform/server/middleware/auth.py](file://platform/server/middleware/auth.py)
- [platform/server/config.py](file://platform/server/config.py)
- [platform/server/database.py](file://platform/server/database.py)
- [platform/shared/shared_auth/lib/auth_service.dart](file://platform/shared/shared_auth/lib/auth_service.dart)
- [platform/shared/shared_auth/lib/models.dart](file://platform/shared/shared_auth/lib/models.dart)
- [platform/shared/shared_auth/lib/auth_provider.dart](file://platform/shared/shared_auth/lib/auth_provider.dart)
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
This document provides comprehensive API documentation for the authentication system, covering user registration, login, refresh token handling, and current user retrieval. It explains JWT token generation, password hashing, security middleware, and client-side integration patterns for Flutter applications. It also outlines error codes, request/response schemas, and best practices for secure token storage and multi-device logout strategies.

## Project Structure
The authentication feature spans both backend (FastAPI/Python) and frontend (Flutter/Dart):

- Backend:
  - FastAPI router defines auth endpoints and token logic.
  - Middleware validates bearer tokens and resolves the current user.
  - Configuration holds JWT secrets and expiration settings.
  - Database models define users and persistence layer.

- Frontend:
  - AuthService manages HTTP calls, token storage, and session state.
  - Models represent User and AuthTokens.
  - Provider exposes current user and login state to the UI.

```mermaid
graph TB
subgraph "Backend"
A["FastAPI Router<br/>auth.py"]
B["Auth Middleware<br/>middleware/auth.py"]
C["Configuration<br/>config.py"]
D["Database Models<br/>database.py"]
end
subgraph "Frontend (Flutter)"
E["AuthService<br/>auth_service.dart"]
F["Models<br/>models.dart"]
G["Riverpod Providers<br/>auth_provider.dart"]
end
E --> A
A --> B
A --> C
A --> D
G --> E
E --> F
```

**Diagram sources**
- [platform/server/routers/auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [platform/server/middleware/auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:22-31](file://platform/server/database.py#L22-L31)
- [platform/shared/shared_auth/lib/auth_service.dart:9-168](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L168)
- [platform/shared/shared_auth/lib/models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)
- [platform/shared/shared_auth/lib/auth_provider.dart:1-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L11)

**Section sources**
- [platform/server/routers/auth.py:14-157](file://platform/server/routers/auth.py#L14-L157)
- [platform/server/middleware/auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:22-31](file://platform/server/database.py#L22-L31)
- [platform/shared/shared_auth/lib/auth_service.dart:9-168](file://platform/shared/shared_auth/lib/auth_service.dart#L9-L168)
- [platform/shared/shared_auth/lib/models.dart:1-48](file://platform/shared/shared_auth/lib/models.dart#L1-L48)
- [platform/shared/shared_auth/lib/auth_provider.dart:1-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L11)

## Core Components
- Authentication Endpoints:
  - POST /api/auth/register: Create a new user and return access and refresh tokens.
  - POST /api/auth/login: Authenticate with email/password and return tokens.
  - POST /api/auth/refresh: Exchange a valid refresh token for new tokens.
  - GET /api/auth/me: Retrieve current user profile using a valid access token.

- Security:
  - Passwords are hashed with bcrypt before storage.
  - JWT access and refresh tokens are signed using HS256 with configurable secret and expiration.
  - Bearer token validation is enforced via middleware for protected routes.

- Client Integration:
  - Flutter’s AuthService handles registration, login, token storage, automatic refresh, and logout.
  - Riverpod providers expose current user and login state to the UI.

**Section sources**
- [platform/server/routers/auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)
- [platform/server/middleware/auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [platform/shared/shared_auth/lib/auth_service.dart:68-139](file://platform/shared/shared_auth/lib/auth_service.dart#L68-L139)

## Architecture Overview
The authentication flow uses short-lived access tokens and longer-lived refresh tokens. The client stores both tokens securely and attaches the access token to requests. When an access token expires or is invalid, the client attempts to refresh it using the refresh token endpoint. If refresh fails, the user is logged out.

```mermaid
sequenceDiagram
participant Client as "Flutter App"
participant API as "FastAPI Server"
participant DB as "Database"
participant MW as "Auth Middleware"
Client->>API : POST /api/auth/register {username,email,password}
API->>DB : Check uniqueness
DB-->>API : Result
API->>DB : Create user with hashed password
API-->>Client : {access_token, refresh_token}
Client->>API : POST /api/auth/login {email,password}
API->>DB : Lookup user by email
DB-->>API : User record
API-->>Client : {access_token, refresh_token}
Client->>API : GET /api/auth/me (Bearer access_token)
API->>MW : Validate token
MW->>DB : Verify user exists
DB-->>MW : User id
MW-->>API : user_id
API-->>Client : {id, username, email, created_at}
Note over Client,API : On 401 or network error, try refresh
Client->>API : POST /api/auth/refresh {refresh_token}
API->>API : Decode and validate refresh token
API-->>Client : {access_token, refresh_token}
```

**Diagram sources**
- [platform/server/routers/auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)
- [platform/server/middleware/auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)
- [platform/shared/shared_auth/lib/auth_service.dart:111-139](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L139)

## Detailed Component Analysis

### Authentication Endpoints

#### POST /api/auth/register
- Purpose: Create a new user account and issue initial tokens.
- Request body:
  - username: string
  - email: string (validated as email)
  - password: string
- Response:
  - access_token: string
  - refresh_token: string
  - token_type: string ("bearer")
- Behavior:
  - Checks for existing username or email; returns conflict if found.
  - Hashes password with bcrypt before saving.
  - Creates user and returns tokens.

Error codes:
- 409 Conflict: Username or email already exists.
- 422 Validation Error: Invalid input format.

Security notes:
- Passwords are truncated to 72 bytes before hashing per bcrypt constraints.

**Section sources**
- [platform/server/routers/auth.py:33-48](file://platform/server/routers/auth.py#L33-L48)
- [platform/server/routers/auth.py:78-99](file://platform/server/routers/auth.py#L78-L99)
- [platform/server/routers/auth.py:19-30](file://platform/server/routers/auth.py#L19-L30)

#### POST /api/auth/login
- Purpose: Authenticate user credentials and issue tokens.
- Request body:
  - email: string (validated as email)
  - password: string
- Response:
  - access_token: string
  - refresh_token: string
  - token_type: string ("bearer")
- Behavior:
  - Looks up user by email and verifies password hash.
  - Returns tokens on success.

Error codes:
- 401 Unauthorized: Invalid credentials.
- 422 Validation Error: Invalid input format.

**Section sources**
- [platform/server/routers/auth.py:39-48](file://platform/server/routers/auth.py#L39-L48)
- [platform/server/routers/auth.py:102-113](file://platform/server/routers/auth.py#L102-L113)
- [platform/server/routers/auth.py:19-30](file://platform/server/routers/auth.py#L19-L30)

#### POST /api/auth/refresh
- Purpose: Exchange a refresh token for new access and refresh tokens.
- Request body:
  - refresh_token: string
- Response:
  - access_token: string
  - refresh_token: string
  - token_type: string ("bearer")
- Behavior:
  - Decodes and validates refresh token type and expiration.
  - Verifies user still exists.
  - Issues new tokens.

Error codes:
- 400 Bad Request: Missing refresh token.
- 401 Unauthorized: Invalid or expired refresh token, or user not found.

**Section sources**
- [platform/server/routers/auth.py:116-145](file://platform/server/routers/auth.py#L116-L145)

#### GET /api/auth/me
- Purpose: Retrieve current authenticated user profile.
- Authorization: Bearer access token required.
- Response:
  - id: string
  - username: string
  - email: string
  - created_at: datetime (ISO 8601)
- Behavior:
  - Middleware decodes access token and resolves user id.
  - Fetches user from database and returns profile.

Error codes:
- 401 Unauthorized: Invalid or missing token, or user not found.

**Section sources**
- [platform/server/routers/auth.py:148-157](file://platform/server/routers/auth.py#L148-L157)
- [platform/server/middleware/auth.py:15-52](file://platform/server/middleware/auth.py#L15-L52)

### Token Generation and Refresh Logic
- Access token:
  - Contains subject (user id) and expiration set by configuration.
  - Short-lived for improved security.
- Refresh token:
  - Contains subject (user id), type marker, and longer expiration.
  - Used only to obtain new access tokens.

Token creation function:
- Encodes both tokens using configured algorithm and secret key.
- Sets appropriate expirations based on configuration.

**Section sources**
- [platform/server/routers/auth.py:57-75](file://platform/server/routers/auth.py#L57-L75)
- [platform/server/config.py:6-10](file://platform/server/config.py#L6-L10)

### Password Encryption Methods
- Hashing:
  - Uses bcrypt with generated salt.
  - Truncates password to 72 bytes to comply with bcrypt limits.
- Verification:
  - Compares provided password against stored hash after truncation.

Best practices:
- Enforce strong password policies on the client side.
- Never log or transmit raw passwords.

**Section sources**
- [platform/server/routers/auth.py:19-30](file://platform/server/routers/auth.py#L19-L30)
- [platform/shared/shared_auth/lib/auth_service.dart:142-163](file://platform/shared/shared_auth/lib/auth_service.dart#L142-L163)

### Role-Based Access Control and Permissions
Current implementation:
- No role or permission fields are present in the User model or JWT payload.
- Protected routes rely solely on bearer token validation.

Recommendations:
- Add roles/permissions to the User model and include them in JWT claims.
- Implement middleware or decorators to enforce role-based access control.
- Validate permissions at route handlers for fine-grained authorization.

[No sources needed since this section proposes future enhancements without analyzing specific files]

### Security Middleware Integration
- Bearer token validation:
  - Extracts Authorization header and decodes JWT.
  - Resolves user id and ensures user exists.
- Optional user resolution:
  - Provides optional user id when token may be absent.

Mock mode:
- Supports a mock token for development/testing that auto-creates a mock user.

**Section sources**
- [platform/server/middleware/auth.py:12-69](file://platform/server/middleware/auth.py#L12-L69)

## Dependency Analysis
The authentication system has clear dependencies between components:

```mermaid
graph LR
R["routers/auth.py"] --> M["middleware/auth.py"]
R --> C["config.py"]
R --> D["database.py"]
S["shared_auth/auth_service.dart"] --> R
S --> M
P["shared_auth/auth_provider.dart"] --> S
```

**Diagram sources**
- [platform/server/routers/auth.py:10-12](file://platform/server/routers/auth.py#L10-L12)
- [platform/server/middleware/auth.py:9-10](file://platform/server/middleware/auth.py#L9-L10)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:8-11](file://platform/server/database.py#L8-L11)
- [platform/shared/shared_auth/lib/auth_service.dart:3-7](file://platform/shared/shared_auth/lib/auth_service.dart#L3-L7)
- [platform/shared/shared_auth/lib/auth_provider.dart:1-3](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L3)

**Section sources**
- [platform/server/routers/auth.py:10-12](file://platform/server/routers/auth.py#L10-L12)
- [platform/server/middleware/auth.py:9-10](file://platform/server/middleware/auth.py#L9-L10)
- [platform/server/config.py:6-20](file://platform/server/config.py#L6-L20)
- [platform/server/database.py:8-11](file://platform/server/database.py#L8-L11)
- [platform/shared/shared_auth/lib/auth_service.dart:3-7](file://platform/shared/shared_auth/lib/auth_service.dart#L3-L7)
- [platform/shared/shared_auth/lib/auth_provider.dart:1-3](file://platform/shared/shared_auth/lib/auth_provider.dart#L1-L3)

## Performance Considerations
- Use short-lived access tokens to reduce exposure window.
- Cache user profile after successful authentication to avoid repeated calls.
- Avoid unnecessary refresh calls; retry only on 401 or network errors.
- Prefer asynchronous database operations and connection pooling.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Registration conflicts:
  - Occurs when username or email already exists.
  - Resolve by changing inputs or checking existence before registration.
- Invalid credentials:
  - Occurs when email/password mismatch.
  - Ensure correct credentials and verify password policy compliance.
- Invalid refresh token:
  - Occurs when refresh token is missing, malformed, or expired.
  - Clear stored tokens and force re-login.
- Token validation failures:
  - Occurs when access token is missing or invalid.
  - Ensure Authorization header is set correctly and consider automatic refresh.

Operational checks:
- Verify JWT secret and algorithm configuration matches between server and client expectations.
- Confirm database connectivity and user records exist.

**Section sources**
- [platform/server/routers/auth.py:85-89](file://platform/server/routers/auth.py#L85-L89)
- [platform/server/routers/auth.py:107-111](file://platform/server/routers/auth.py#L107-L111)
- [platform/server/routers/auth.py:118-145](file://platform/server/routers/auth.py#L118-L145)
- [platform/server/middleware/auth.py:30-52](file://platform/server/middleware/auth.py#L30-L52)

## Conclusion
The authentication system implements secure registration, login, and token management using bcrypt and JWT. The Flutter client integrates seamlessly with the backend, handling token storage, automatic refresh, and session state. While role-based access control is not yet implemented, the architecture supports future extensions. Following the recommended best practices will improve security and reliability across devices.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Request/Response Schemas

- Register Request
  - Fields:
    - username: string
    - email: string (email format)
    - password: string
  - Success Response:
    - access_token: string
    - refresh_token: string
    - token_type: string ("bearer")
  - Errors:
    - 409 Conflict: Username or email already exists
    - 422 Validation Error: Invalid input

- Login Request
  - Fields:
    - email: string (email format)
    - password: string
  - Success Response:
    - access_token: string
    - refresh_token: string
    - token_type: string ("bearer")
  - Errors:
    - 401 Unauthorized: Invalid credentials
    - 422 Validation Error: Invalid input

- Refresh Request
  - Fields:
    - refresh_token: string
  - Success Response:
    - access_token: string
    - refresh_token: string
    - token_type: string ("bearer")
  - Errors:
    - 400 Bad Request: Missing refresh token
    - 401 Unauthorized: Invalid or expired refresh token, or user not found

- Get Me Response
  - Fields:
    - id: string
    - username: string
    - email: string
    - created_at: datetime (ISO 8601)
  - Errors:
    - 401 Unauthorized: Invalid or missing token, or user not found

**Section sources**
- [platform/server/routers/auth.py:33-55](file://platform/server/routers/auth.py#L33-L55)
- [platform/server/routers/auth.py:78-157](file://platform/server/routers/auth.py#L78-L157)

### Client-Side Integration Examples (Flutter)

- Initialize AuthService:
  - Set base URL and add interceptors.
  - Optionally enable mock mode for development.

- Register:
  - Call register with username, email, and password.
  - Handle success by storing tokens and fetching current user.
  - Handle errors such as conflicts or validation failures.

- Login:
  - Call login with email and password.
  - Store tokens and fetch current user on success.
  - Handle invalid credentials.

- Automatic Refresh:
  - On failed requests due to 401 or network errors, attempt refresh.
  - Update headers and user state upon successful refresh.
  - Log out if refresh fails.

- Logout:
  - Clear in-memory user state and remove stored tokens.
  - Remove Authorization header from Dio client.

- State Management:
  - Use Riverpod providers to expose current user and login state.
  - Subscribe to user stream to react to authentication changes.

**Section sources**
- [platform/shared/shared_auth/lib/auth_service.dart:29-66](file://platform/shared/shared_auth/lib/auth_service.dart#L29-L66)
- [platform/shared/shared_auth/lib/auth_service.dart:68-109](file://platform/shared/shared_auth/lib/auth_service.dart#L68-L109)
- [platform/shared/shared_auth/lib/auth_service.dart:111-139](file://platform/shared/shared_auth/lib/auth_service.dart#L111-L139)
- [platform/shared/shared_auth/lib/auth_provider.dart:5-11](file://platform/shared/shared_auth/lib/auth_provider.dart#L5-L11)

### Token Storage Strategies and Multi-Device Logout

- Storage:
  - Access and refresh tokens are stored in SharedPreferences.
  - Access token is attached to all requests via Authorization header.

- Automatic Refresh:
  - On initialization, attempt to validate stored access token.
  - If invalid, use refresh token to obtain new tokens.
  - Persist updated tokens and update current user.

- Logout Across Devices:
  - Current logout clears local tokens but does not invalidate server-side tokens.
  - To implement server-wide logout:
    - Maintain a blacklist or revocation list for refresh tokens.
    - Invalidate refresh tokens on logout to prevent further refreshes.
    - Consider adding token versioning or device binding to mitigate replay attacks.

**Section sources**
- [platform/shared/shared_auth/lib/auth_service.dart:102-139](file://platform/shared/shared_auth/lib/auth_service.dart#L102-L139)
- [platform/server/routers/auth.py:116-145](file://platform/server/routers/auth.py#L116-L145)