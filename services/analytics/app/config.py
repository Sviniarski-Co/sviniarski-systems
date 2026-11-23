from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Konfiguracja z pliku .env lub zmiennych środowiskowych."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    supabase_url: str = ""
    # Klucz secret — serwis działa tylko wewnętrznie (za Hubem), nigdy w aplikacji.
    supabase_secret_key: str = ""
    # Wspólny sekret Hub ↔ analytics. Bez niego każde żądanie jest odrzucane.
    analytics_token: str = ""
    # Strefa czasowa domu: doby, godziny w profilu i miesiące rachunku.
    timezone: str = "Europe/Warsaw"
    mlflow_tracking_uri: str | None = None
    mlflow_experiment: str = "sviniarski-energy-forecast"


@lru_cache
def get_settings() -> Settings:
    return Settings()
