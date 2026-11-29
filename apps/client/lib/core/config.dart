/// Konfiguracja przekazywana przy budowaniu:
///
///   flutter run --dart-define-from-file=env.json
///
/// gdzie env.json zawiera SUPABASE_URL i SUPABASE_PUBLISHABLE_KEY
/// (zob. env.example.json). Klucz publishable jest jawny z założenia –
/// dane chroni Row Level Security w bazie.
/// Bez konfiguracji aplikacja startuje w trybie demo (lokalne logowanie).
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const hubUrl = String.fromEnvironment('HUB_URL');

  static bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  /// Wersja i numer kompilacji — ustawia je workflow „Apps” przy budowaniu
  /// instalatorów (`--dart-define=APP_VERSION=… --dart-define=APP_BUILD=…`).
  /// Kompilacja lokalna ma numer 0 i nie sprawdza aktualizacji.
  static const version = String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');
  static const build = int.fromEnvironment('APP_BUILD');

  /// Adres pliku latest.json z najnowszymi wersjami instalatorów
  /// (np. `https://github.com/<repo>/releases/latest/download/latest.json`).
  static const updateManifestUrl = String.fromEnvironment('UPDATE_MANIFEST_URL');

  /// Wersja do wyświetlenia, np. „0.1.0 (57)”.
  static String get versionLabel => build > 0 ? '$version ($build)' : version;
}
