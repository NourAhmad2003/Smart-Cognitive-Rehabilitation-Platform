from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    database_url: str = "sqlite:///./cognitive_rehab.db"
    cors_origins: str = "http://localhost:5173,http://127.0.0.1:5173,http://localhost:8080,http://127.0.0.1:8080,http://localhost:8081,http://127.0.0.1:8081,http://localhost:8082,http://127.0.0.1:8082"
    seed_demo_data: bool = True
    email_smtp_host: str = ""
    email_smtp_port: int = 587
    email_smtp_user: str = ""
    email_smtp_password: str = ""
    email_from: str = ""
    email_use_tls: bool = True
    # Allows local password-reset codes to work when SMTP is unavailable. Turn off in production.
    email_dev_mode: bool = True
    # Email confirmation can be enabled later once a real mail provider is configured.
    email_verification_required: bool = False

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


settings = Settings()
