import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../config.dart';
import '../settings/app_settings.dart';

@immutable
class AppUser {
  const AppUser({required this.id, required this.email, this.displayName});

  final String id;
  final String email;
  final String? displayName;

  /// Imię do powitania: nazwa z profilu albo część adresu przed „@”.
  String get greetingName {
    final n = displayName?.trim();
    if (n != null && n.isNotEmpty) return n;
    final local = email.split('@').first;
    if (local.isEmpty) return email;
    return local[0].toUpperCase() + local.substring(1);
  }
}

enum SignUpResult { signedIn, confirmEmail }

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Wspólny interfejs logowania. ChangeNotifier, aby router mógł reagować
/// na zalogowanie / wylogowanie.
abstract class AuthRepository extends ChangeNotifier {
  AppUser? get currentUser;
  bool get isDemo;

  Future<void> signIn(String email, String password);
  /// [locale] trafia do metadanych użytkownika – maile z Supabase
  /// przychodzą w tym języku.
  Future<SignUpResult> signUp(String email, String password, {String? locale});
  Future<void> signOut();
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repo = AppConfig.hasSupabase
      ? SupabaseAuthRepository(sb.Supabase.instance.client)
      : DemoAuthRepository(ref.read(sharedPrefsProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

/// Produkcja: Supabase Auth. Każde urządzenie ma własną sesję
/// (refresh token), więc można być zalogowanym na wielu naraz.
class SupabaseAuthRepository extends AuthRepository {
  SupabaseAuthRepository(this._client) {
    _sub = _client.auth.onAuthStateChange.listen((_) => notifyListeners());
  }

  final sb.SupabaseClient _client;
  late final StreamSubscription<sb.AuthState> _sub;

  @override
  bool get isDemo => false;

  @override
  AppUser? get currentUser {
    final u = _client.auth.currentUser;
    if (u == null) return null;
    return AppUser(
      id: u.id,
      email: u.email ?? '',
      displayName: u.userMetadata?['display_name'] as String?,
    );
  }

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on sb.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<SignUpResult> signUp(String email, String password, {String? locale}) async {
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'locale': ?locale},
        // Na webie link z maila wraca do tej samej aplikacji.
        emailRedirectTo: kIsWeb ? Uri.base.origin : null,
      );
      return res.session == null
          ? SignUpResult.confirmEmail
          : SignUpResult.signedIn;
    } on sb.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut(scope: sb.SignOutScope.local);

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Tryb demo: dopóki nie ma backendu, pozwala obejrzeć aplikację.
class DemoAuthRepository extends AuthRepository {
  DemoAuthRepository(this._prefs) {
    final email = _prefs.getString(_key);
    if (email != null) _user = AppUser(id: 'demo', email: email);
  }

  static const _key = 'demoUserEmail';
  final SharedPreferences _prefs;
  AppUser? _user;

  @override
  bool get isDemo => true;

  @override
  AppUser? get currentUser => _user;

  @override
  Future<void> signIn(String email, String password) async {
    _user = AppUser(id: 'demo', email: email);
    await _prefs.setString(_key, email);
    notifyListeners();
  }

  @override
  Future<SignUpResult> signUp(String email, String password, {String? locale}) async {
    await signIn(email, password);
    return SignUpResult.signedIn;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    await _prefs.remove(_key);
    notifyListeners();
  }
}
