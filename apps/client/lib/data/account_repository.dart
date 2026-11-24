import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/auth/auth_repository.dart';
import '../core/config.dart';
import 'hub_client.dart';

/// Profil zalogowanego użytkownika — wspólny dla wszystkich jego urządzeń.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    this.displayName,
    this.avatarUrl,
    this.preferences = const {},
    this.termsAccepted,
  });

  /// Wersja (data) regulaminu zaakceptowana przez użytkownika.
  final String? termsAccepted;

  final String id;
  final String email;
  final String? displayName;

  /// Publiczny adres zdjęcia (Supabase Storage) albo data: URI w trybie offline.
  final String? avatarUrl;

  /// Wygląd i dostępność, wybrany dom — należą do konta, nie do urządzenia.
  final Map<String, Object?> preferences;

  /// Nick albo nazwa z adresu e-mail.
  String get label {
    final n = displayName?.trim();
    if (n != null && n.isNotEmpty) return n;
    final local = email.split('@').first;
    return local.isEmpty ? email : local[0].toUpperCase() + local.substring(1);
  }

  String get initial => label.isEmpty ? '?' : String.fromCharCode(label.runes.first).toUpperCase();

  factory UserProfile.fromJson(Map<String, dynamic> j, {String? fallbackEmail}) => UserProfile(
        id: j['id'] as String,
        email: (j['email'] as String?) ?? fallbackEmail ?? '',
        displayName: j['display_name'] as String?,
        avatarUrl: j['avatar_url'] as String?,
        preferences: Map<String, Object?>.from(j['preferences'] as Map? ?? const {}),
        termsAccepted: j['terms_accepted'] as String?,
      );
}

class WrongPasswordException implements Exception {
  const WrongPasswordException();
}

/// Kod z e-maila jest błędny albo wygasł.
class WrongCodeException implements Exception {
  const WrongCodeException();
}

class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();
}

abstract class AccountRepository {
  static const maxPhotoBytes = 2 * 1024 * 1024;

  Stream<UserProfile?> watchProfile();
  Future<void> updateNickname(String nickname);
  Future<void> uploadAvatar(Uint8List bytes, String extension);
  Future<void> removeAvatar();

  /// Sprawdza obecne hasło, potem ustawia nowe. Rzuca [WrongPasswordException].
  Future<void> changePassword(String current, String next);

  /// Czy konto ma hasło. Konto założone przez Google go nie ma — może je
  /// ustawić, potwierdzając to kodem z e-maila ([sendPasswordCode]).
  bool get hasPassword;

  /// Wysyła 6-cyfrowy kod na adres e-mail konta.
  Future<void> sendPasswordCode();

  /// Ustawia hasło kontu, które go nie ma. Rzuca [WrongCodeException].
  Future<void> setPassword(String next, String emailCode);

  /// Wysyła link potwierdzający na nowy adres; zmiana następuje po kliknięciu.
  Future<void> changeEmail(String email);
  Future<void> savePreferences(Map<String, Object?> preferences);

  /// Język maili z konta (potwierdzenia, reset hasła…): zapisany w danych
  /// logowania, bo z nich korzystają szablony e-mail w Supabase.
  Future<void> saveEmailLanguage(String languageCode);

  /// Usuwa konto na zawsze (domy z innymi domownikami przechodzą na
  /// administratora). Konto z hasłem wymaga [password] — błędne rzuca
  /// [WrongPasswordException].
  Future<void> deleteAccount(String? password);

  /// Zapisuje zaakceptowaną wersję regulaminu.
  Future<void> acceptTerms(String version);
  void dispose() {}
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final repo = auth.isDemo ? DemoAccountRepository(auth) : SupabaseAccountRepository(sb.Supabase.instance.client, auth);
  ref.onDispose(repo.dispose);
  return repo;
});

/// Profil bieżącego użytkownika (na żywo).
final profileProvider = StreamProvider<UserProfile?>((ref) {
  ref.watch(authUserIdProvider);
  return ref.watch(accountRepositoryProvider).watchProfile();
});

String _mime(String ext) => switch (ext.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

class SupabaseAccountRepository extends AccountRepository {
  SupabaseAccountRepository(this._db, this._auth)
      : _hub = HubClient(baseUrl: AppConfig.hubUrl, accessToken: () => _db.auth.currentSession?.accessToken);
  final sb.SupabaseClient _db;
  final AuthRepository _auth;
  final HubClient _hub;

  /// Konta, dla których już próbowaliśmy pobrać zdjęcie z platformy.
  static final _avatarTried = <String>{};

  /// Nowe konto z Google/Facebooka bez własnego zdjęcia: Hub kopiuje
  /// zdjęcie z platformy do Storage. Profil odświeży się sam (Realtime).
  void _importProviderAvatar(UserProfile? profile, sb.User user) {
    if (profile == null || profile.avatarUrl != null || AppConfig.hubUrl.isEmpty) return;
    bool hasPhoto(Map<String, dynamic>? m) => m?['avatar_url'] is String || m?['picture'] is String;
    final any = hasPhoto(user.userMetadata) || (user.identities ?? []).any((i) => hasPhoto(i.identityData));
    if (!any || !_avatarTried.add(user.id)) return;
    _hub.post('/v1/me/avatar/import', const {}).catchError((Object e) {
      debugPrint('avatar import: $e');
      return <String, dynamic>{};
    });
  }

  sb.User get _user => _db.auth.currentUser!;
  static const _bucket = 'avatars';

  @override
  Stream<UserProfile?> watchProfile() async* {
    final user = _db.auth.currentUser;
    if (user == null) {
      yield null;
      return;
    }
    UserProfile? parse(Map<String, dynamic>? row) =>
        row == null ? null : UserProfile.fromJson(row, fallbackEmail: user.email);

    // Najpierw zwykły odczyt — profil jest widoczny od razu, nawet gdy
    // połączenie na żywo (Realtime) jeszcze się nie zestawiło albo zawiodło.
    try {
      final first = parse(await _db.from('profiles').select().eq('id', user.id).maybeSingle());
      _importProviderAvatar(first, user);
      yield first;
    } catch (e) {
      debugPrint('profile: odczyt nie powiódł się: $e');
    }
    // Potem zmiany na żywo (nick, zdjęcie z innego urządzenia). Błąd Realtime
    // nie kasuje już wczytanego profilu.
    try {
      await for (final rows
          in _db.from('profiles').stream(primaryKey: ['id']).eq('id', user.id)) {
        yield parse(rows.isEmpty ? null : rows.first);
      }
    } catch (e) {
      debugPrint('profile: Realtime niedostępny: $e');
    }
  }

  @override
  Future<void> updateNickname(String nickname) =>
      _db.from('profiles').update({'display_name': nickname.trim()}).eq('id', _user.id);

  Future<List<String>> _ownFiles() async =>
      [for (final f in await _db.storage.from(_bucket).list(path: _user.id)) '${_user.id}/${f.name}'];

  @override
  Future<void> uploadAvatar(Uint8List bytes, String extension) async {
    if (bytes.length > AccountRepository.maxPhotoBytes) throw const PhotoTooLargeException();
    final ext = extension.toLowerCase() == 'jpeg' ? 'jpg' : extension.toLowerCase();
    final old = await _ownFiles();
    // Nowa nazwa przy każdej zmianie – przeglądarki nie pokażą starego zdjęcia z pamięci.
    final path = '${_user.id}/avatar-${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _db.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: sb.FileOptions(contentType: _mime(ext), upsert: false),
        );
    final url = _db.storage.from(_bucket).getPublicUrl(path);
    await _db.from('profiles').update({'avatar_url': url}).eq('id', _user.id);
    if (old.isNotEmpty) await _db.storage.from(_bucket).remove(old);
  }

  @override
  Future<void> removeAvatar() async {
    final old = await _ownFiles();
    await _db.from('profiles').update({'avatar_url': null}).eq('id', _user.id);
    if (old.isNotEmpty) await _db.storage.from(_bucket).remove(old);
  }

  @override
  Future<void> changePassword(String current, String next) async {
    // Zabezpieczenie: bez znajomości obecnego hasła nie da się go zmienić
    // (np. gdy ktoś przejmie odblokowany telefon).
    //
    // Hasło sprawdzamy osobnym, jednorazowym klientem: logowanie w głównym
    // kliencie podmieniłoby bieżącą sesję na nową — na koncie z 2FA bez
    // potwierdzenia kodem, czyli użytkownik zostałby wyrzucony do ekranu kodu.
    final probe = sb.GoTrueClient(
      url: '${AppConfig.supabaseUrl}/auth/v1',
      headers: {
        'apikey': AppConfig.supabaseKey,
        'Authorization': 'Bearer ${AppConfig.supabaseKey}',
      },
      autoRefreshToken: false,
    );
    try {
      await probe.signInWithPassword(email: _user.email!, password: current);
    } on sb.AuthException {
      throw const WrongPasswordException();
    } finally {
      // Sesja próbna od razu unieważniona na serwerze.
      try {
        await probe.signOut(scope: sb.SignOutScope.local);
      } catch (_) {}
      probe.dispose();
    }
    await _db.auth.updateUser(sb.UserAttributes(password: next));
  }

  @override
  bool get hasPassword => _auth.hasPassword;

  @override
  Future<void> sendPasswordCode() => _db.auth.reauthenticate();

  @override
  Future<void> setPassword(String next, String emailCode) async {
    try {
      await _db.auth.updateUser(sb.UserAttributes(password: next, nonce: emailCode.trim()));
    } on sb.AuthException catch (e) {
      final code = e.code ?? '';
      if (code.contains('reauthentication') || code.contains('nonce') || code.contains('otp')) {
        throw const WrongCodeException();
      }
      rethrow;
    }
  }

  @override
  Future<void> changeEmail(String email) => _db.auth.updateUser(
        sb.UserAttributes(email: email.trim()),
        emailRedirectTo: kIsWeb ? Uri.base.origin : null,
      );

  @override
  Future<void> savePreferences(Map<String, Object?> preferences) =>
      _db.from('profiles').update({'preferences': preferences}).eq('id', _user.id);

  @override
  Future<void> deleteAccount(String? password) async {
    try {
      await _hub.post('/v1/me/delete', {'password': ?password});
    } on HubException catch (e) {
      if (e.code == 'wrong_password' || e.code == 'password_required') throw const WrongPasswordException();
      rethrow;
    }
    // Konto już nie istnieje — sesję czyścimy tylko lokalnie.
    await _db.auth.signOut(scope: sb.SignOutScope.local).catchError((_) {});
  }

  @override
  Future<void> acceptTerms(String version) =>
      _db.from('profiles').update({'terms_accepted': version}).eq('id', _user.id);

  @override
  Future<void> saveEmailLanguage(String languageCode) async {
    if (_db.auth.currentUser?.userMetadata?['locale'] == languageCode) return;
    await _db.auth.updateUser(sb.UserAttributes(data: {'locale': languageCode}));
  }
}

/// Tryb offline: profil w pamięci, zdjęcie jako data: URI.
class DemoAccountRepository extends AccountRepository {
  DemoAccountRepository(this._auth);
  final AuthRepository _auth;
  final _ctrl = StreamController<UserProfile?>.broadcast();
  UserProfile? _profile;

  UserProfile? get _current {
    final u = _auth.currentUser;
    if (u == null) return null;
    return _profile ??= UserProfile(id: u.id, email: u.email);
  }

  void _set(UserProfile p) {
    _profile = p;
    _ctrl.add(p);
  }

  UserProfile _copy({String? displayName, String? avatarUrl, bool clearAvatar = false, Map<String, Object?>? prefs}) {
    final p = _current!;
    return UserProfile(
      id: p.id,
      email: p.email,
      displayName: displayName ?? p.displayName,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? p.avatarUrl),
      preferences: prefs ?? p.preferences,
    );
  }

  @override
  Stream<UserProfile?> watchProfile() async* {
    yield _current;
    yield* _ctrl.stream;
  }

  @override
  Future<void> updateNickname(String nickname) async => _set(_copy(displayName: nickname.trim()));

  @override
  Future<void> uploadAvatar(Uint8List bytes, String extension) async {
    if (bytes.length > AccountRepository.maxPhotoBytes) throw const PhotoTooLargeException();
    _set(_copy(avatarUrl: 'data:${_mime(extension)};base64,${base64Encode(bytes)}'));
  }

  @override
  Future<void> removeAvatar() async => _set(_copy(clearAvatar: true));

  @override
  Future<void> changePassword(String current, String next) async {}

  @override
  bool get hasPassword => true;

  @override
  Future<void> sendPasswordCode() async {}

  @override
  Future<void> setPassword(String next, String emailCode) async {}

  @override
  Future<void> changeEmail(String email) async {}

  @override
  Future<void> savePreferences(Map<String, Object?> preferences) async => _set(_copy(prefs: preferences));

  @override
  Future<void> saveEmailLanguage(String languageCode) async {}

  @override
  Future<void> deleteAccount(String? password) => _auth.signOut();

  @override
  Future<void> acceptTerms(String version) async {}

  @override
  void dispose() => _ctrl.close();
}
