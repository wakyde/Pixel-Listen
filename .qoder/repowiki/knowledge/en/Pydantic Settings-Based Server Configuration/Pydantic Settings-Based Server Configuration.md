---
kind: configuration_system
name: Pydantic Settings-Based Server Configuration
category: configuration_system
scope:
    - '**'
source_files:
    - platform/server/config.py
    - platform/server/database.py
    - platform/server/middleware/auth.py
    - platform/server/main.py
---

## What system/approach is used

The server-side configuration is built on **pydantic-settings** (`BaseSettings`). A single `Settings` class in `platform/server/config.py` declares every runtime setting with a Python type and default value; pydantic then auto-maps environment variables to fields and loads them from an `.env` file.

No other configuration framework (e.g. YAML, TOML, dotenv-only) is used in the server codebase.

## Key files and packages

- `platform/server/config.py` — defines the `Settings(BaseSettings)` model and the module-level `settings` singleton consumed everywhere.
- `platform/server/database.py` — imports `settings` to obtain `database_url` for the async SQLAlchemy engine.
- `platform/server/middleware/auth.py` — imports `settings` to read `secret_key` and `algorithm` for JWT decode/encode.
- `platform/server/main.py` — FastAPI entry point; does not load config itself but depends on routers/services that consume `settings`.

## Architecture and conventions

1. **Single source of truth**: All server settings live in one `Settings` class. Consumers import the module-level `settings = Settings()` instance rather than instantiating it themselves.
2. **Typed defaults**: Every field has a typed default, so the app runs out-of-the-box with development values:
   - `secret_key: str = "dev-secret-key-change-in-production"`
   - `algorithm: str = "HS256"`
   - `access_token_expire_hours: int = 24`
   - `refresh_token_expire_days: int = 30`
   - `database_url: str = "sqlite+aiosqlite:///./data.db"`
   - `ollama_base_url`, `ollama_model`, optional API keys for Gemini/DeepSeek/Groq.
3. **Environment variable mapping**: Field names are converted by pydantic-settings to uppercase env var names (e.g. `SECRET_KEY`, `DATABASE_URL`, `OLLAMA_BASE_URL`).
4. **`.env` file loading**: The class sets `model_config = {"env_file": ".env", "env_file_encoding": "utf-8"}`, so a `.env` file at the server root overrides defaults without needing explicit `dotenv.load_dotenv()` calls.
5. **Optional secrets**: API keys (`gemini_api_key`, `deepseek_api_key`, `groq_api_key`) are declared as `Optional[str]` with no default, making them truly optional at startup.
6. **Consumption pattern**: Other modules do `from config import settings` and access attributes directly (e.g. `settings.database_url`, `settings.secret_key`, `settings.algorithm`). There is no config object passed through dependency injection.

## Conventions and constraints

- **Rule: New settings must be added as fields on the `Settings` class in `config.py`**, not via ad-hoc env reads elsewhere. This is enforced by the fact that all consumers reference `settings.<field>`; adding a new attribute outside the class would break pydantic's env-file mapping and type checking.
- **Rule: Secrets go into `.env`** (or the process environment). The `env_file` model config explicitly points to `.env`; there is no fallback loader or secret manager integration.
- **Rule: Defaults are development values**. The defaults (SQLite DB, localhost Ollama, a placeholder secret key) allow the server to start without any external service, which is the intended dev experience.
- **Constraint: Only the server side uses this configuration system**. The Flutter plugins and shell app do not use pydantic-settings; they are Dart/Flutter projects with their own package manifests (`pubspec.yaml`) and platform-native configs (Xcode `.xcconfig`, Android `gradle.properties`, etc.), which are separate from the server's runtime configuration concern.