import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/auth/auth_repository.dart';

/// Profil zalogowanego użytkownika — wspólny dla wszystkich jego urządzeń.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    this.displayName,
    this.avatarUrl,
    this.preferences = const {},
  });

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
      );
}

class WrongPasswordException implements Exception {
  const WrongPasswordException();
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

  /// Wysyła link potwierdzający na nowy adres; zmiana następuje po kliknięciu.
  Future<void> changeEmail(String email);
  Future<void> savePreferences(Map<String, Object?> preferences);
  void dispose() {}
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final repo = auth.isDemo ? DemoAccountRepository(auth) : SupabaseAccountRepository(sb.Supabase.instance.client);
  ref.onDispose(repo.dispose);
  return repo;
});

/// Profil bieżącego użytkownika (na żywo).
final profileProvider = StreamProvider<UserProfile?>((ref) {
  ref.watch(authRepositoryProvider.select((a) => a.currentUser?.id));
  return ref.watch(accountRepositoryProvider).watchProfile();
});

String _mime(String ext) => switch (ext.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

class SupabaseAccountRepository extends AccountRepository {
  SupabaseAccountRepository(this._db);
  final sb.SupabaseClient _db;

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
      yield parse(await _db.from('profiles').select().eq('id', user.id).maybeSingle());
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
    try {
      await _db.auth.signInWithPassword(email: _user.email!, password: current);
    } on sb.AuthException {
      throw const WrongPasswordException();
    }
    await _db.auth.updateUser(sb.UserAttributes(password: next));
  }

  @override
  Future<void> changeEmail(String email) => _db.auth.updateUser(
        sb.UserAttributes(email: email.trim()),
        emailRedirectTo: kIsWeb ? Uri.base.origin : null,
      );

  @override
  Future<void> savePreferences(Map<String, Object?> preferences) =>
      _db.from('profiles').update({'preferences': preferences}).eq('id', _user.id);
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
  Future<void> changeEmail(String email) async {}

  @override
  Future<void> savePreferences(Map<String, Object?> preferences) async => _set(_copy(prefs: preferences));

  @override
  void dispose() => _ctrl.close();
}
