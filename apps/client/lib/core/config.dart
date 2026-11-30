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

  /// Wersja do wyświetlenia, np. „0.1.57”.
  static String get versionLabel => appVersionLabel(version, build);
}

/// Wersja w postaci „główna.poboczna.kompilacja”, np. „0.1.57” — tak samo
/// w aplikacji, w powiadomieniu o aktualizacji i w nazwie wydania.
/// Starsze wydania zapisywały „0.1.0” i numer osobno, więc liczy się
/// tylko „0.1” z wersji. Bez numeru kompilacji (kompilacja lokalna) —
/// wersja bez zmian.
String appVersionLabel(String version, int build) {
  if (build <= 0) return version;
  final parts = version.split('.');
  final base = parts.length >= 2 ? '${parts[0]}.${parts[1]}' : (version.isEmpty ? '0' : version);
  return '$base.$build';
}
