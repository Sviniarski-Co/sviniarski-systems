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

  static const version = '0.1.0';
}
