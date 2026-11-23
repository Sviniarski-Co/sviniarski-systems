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
  AuthException(this.message, {this.code});
  final String message;

  /// Kod błędu Supabase, np. `email_not_confirmed`, `over_email_send_rate_limit`.
  final String? code;
  @override
  String toString() => message;
}

/// Kod z aplikacji uwierzytelniającej jest błędny albo wygasł.
class InvalidCodeException implements Exception {
  const InvalidCodeException();
}

/// Dane do dodania konta w aplikacji uwierzytelniającej (Google Authenticator,
/// Microsoft Authenticator, 1Password…). Nie logujemy ich nigdzie.
@immutable
class TotpSetup {
  const TotpSetup({
    required this.factorId,
    required this.qrSvg,
    required this.secret,
    required this.uri,
  });

  final String factorId;

  /// Kod QR jako SVG.
  final String qrSvg;

  /// Klucz do ręcznego wpisania, gdy nie da się zeskanować kodu.
  final String secret;
  final String uri;
}

/// Wspólny interfejs logowania. ChangeNotifier, aby router mógł reagować
/// na zalogowanie / wylogowanie.
abstract class AuthRepository extends ChangeNotifier {
  /// Zalogowany użytkownik — dopiero po pełnym zalogowaniu, czyli także po
  /// podaniu kodu 2FA, jeśli konto go wymaga.
  AppUser? get currentUser;
  bool get isDemo;

  /// Hasło (lub Google) się zgadza, ale konto ma włączone 2FA i czeka
  /// na kod z aplikacji uwierzytelniającej.
  bool get needsSecondFactor;

  /// Czy na koncie jest włączone logowanie dwuetapowe (TOTP).
  bool get twoFactorEnabled;

  Future<void> signIn(String email, String password);

  /// Wysyła ponownie e-mail z linkiem potwierdzającym założenie konta.
  Future<void> resendConfirmation(String email);

  /// Logowanie kontem Google (OAuth). Na webie strona przechodzi do Google
  /// i wraca; w aplikacjach mobilnych powrót przez sviniarski://login-callback.
  Future<void> signInWithGoogle();

  /// Drugi krok logowania: 6-cyfrowy kod z aplikacji uwierzytelniającej.
  Future<void> verifySecondFactor(String code);

  /// Rozpoczyna włączanie 2FA: zwraca kod QR i klucz.
  Future<TotpSetup> startTwoFactorSetup();

  /// Kończy włączanie 2FA — kod potwierdza, że aplikacja jest poprawnie dodana.
  Future<void> confirmTwoFactorSetup(String factorId, String code);

  /// Porzuca rozpoczęte (niepotwierdzone) włączanie.
  Future<void> cancelTwoFactorSetup(String factorId);

  /// Wyłącza 2FA — tylko po podaniu aktualnego kodu z aplikacji, żeby nikt
  /// z dostępem do odblokowanego urządzenia nie mógł go po cichu wyłączyć.
  Future<void> disableTwoFactor(String code);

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

/// Id zalogowanego użytkownika — odświeża się przy KAŻDYM zalogowaniu,
/// wylogowaniu i potwierdzeniu kodem 2FA. Providery z danymi konta
/// (profil, domy, asystent…) zależą od niego, więc po zmianie konta
/// wczytują się od nowa, bez przeładowania strony.
///
/// (Samo `authRepositoryProvider.select(...)` tego nie robi: repozytorium
/// jest ChangeNotifierem, a zwykły Provider nie słucha jego zmian.)
final authUserIdProvider = Provider<String?>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  void changed() => ref.invalidateSelf();
  auth.addListener(changed);
  ref.onDispose(() => auth.removeListener(changed));
  return auth.currentUser?.id;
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

  static const _mobileRedirect = 'sviniarski://login-callback';
  static const _issuer = 'Sviniarski Systems';

  @override
  bool get needsSecondFactor {
    final aal = _client.auth.mfa.getAuthenticatorAssuranceLevel();
    return aal.currentLevel == sb.AuthenticatorAssuranceLevels.aal1 &&
        aal.nextLevel == sb.AuthenticatorAssuranceLevels.aal2;
  }

  @override
  bool get twoFactorEnabled =>
      _verifiedTotp(_client.auth.currentUser).isNotEmpty;

  static List<sb.Factor> _verifiedTotp(sb.User? u) => [
        for (final f in u?.factors ?? const <sb.Factor>[])
          if (f.factorType == sb.FactorType.totp &&
              f.status == sb.FactorStatus.verified)
            f,
      ];

  @override
  AppUser? get currentUser {
    final u = _client.auth.currentUser;
    // Do czasu podania kodu 2FA aplikacja traktuje użytkownika jako
    // niezalogowanego — żadne dane domu nie są wtedy pobierane.
    if (u == null || needsSecondFactor) return null;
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
      throw AuthException(e.message, code: e.code);
    }
  }

  @override
  Future<void> resendConfirmation(String email) async {
    try {
      await _client.auth.resend(
        type: sb.OtpType.signup,
        email: email,
        emailRedirectTo: kIsWeb ? Uri.base.origin : null,
      );
    } on sb.AuthException catch (e) {
      throw AuthException(e.message, code: e.code);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _client.auth.signInWithOAuth(
        sb.OAuthProvider.google,
        redirectTo: kIsWeb ? Uri.base.origin : _mobileRedirect,
        authScreenLaunchMode:
            kIsWeb ? sb.LaunchMode.platformDefault : sb.LaunchMode.externalApplication,
      );
    } on sb.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  Never _rethrowCode(sb.AuthException e) {
    final code = e.code ?? '';
    if (code.contains('mfa_verification_failed') ||
        code.contains('invalid') ||
        e.statusCode == '422') {
      throw const InvalidCodeException();
    }
    throw AuthException(e.message);
  }

  @override
  Future<void> verifySecondFactor(String code) async {
    final factors = _verifiedTotp(_client.auth.currentUser);
    if (factors.isEmpty) throw AuthException('no_factor');
    try {
      await _client.auth.mfa
          .challengeAndVerify(factorId: factors.first.id, code: code.trim());
    } on sb.AuthException catch (e) {
      _rethrowCode(e);
    }
    notifyListeners();
  }

  @override
  Future<TotpSetup> startTwoFactorSetup() async {
    try {
      // Porzucone wcześniej próby blokowałyby nową (ta sama nazwa).
      final all = (await _client.auth.mfa.listFactors()).all;
      for (final f in all) {
        if (f.factorType == sb.FactorType.totp &&
            f.status == sb.FactorStatus.unverified) {
          await _client.auth.mfa.unenroll(f.id);
        }
      }
      final res = await _client.auth.mfa.enroll(
        factorType: sb.FactorType.totp,
        issuer: _issuer,
        friendlyName: _issuer,
      );
      final totp = res.totp!;
      return TotpSetup(
        factorId: res.id,
        qrSvg: totp.qrCode,
        secret: totp.secret,
        uri: totp.uri,
      );
    } on sb.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> confirmTwoFactorSetup(String factorId, String code) async {
    try {
      await _client.auth.mfa.challengeAndVerify(factorId: factorId, code: code.trim());
      await _client.auth.refreshSession();
    } on sb.AuthException catch (e) {
      _rethrowCode(e);
    }
    notifyListeners();
  }

  @override
  Future<void> cancelTwoFactorSetup(String factorId) async {
    try {
      await _client.auth.mfa.unenroll(factorId);
    } on sb.AuthException catch (_) {
      // Niepotwierdzony czynnik i tak wygasa — nie blokujemy użytkownika.
    }
  }

  @override
  Future<void> disableTwoFactor(String code) async {
    final factors = _verifiedTotp(_client.auth.currentUser);
    if (factors.isEmpty) return;
    // Najpierw kod: zły kod = nic się nie zmienia.
    try {
      await _client.auth.mfa
          .challengeAndVerify(factorId: factors.first.id, code: code.trim());
    } on sb.AuthException catch (e) {
      _rethrowCode(e);
    }
    try {
      for (final f in factors) {
        await _client.auth.mfa.unenroll(f.id);
      }
      await _client.auth.refreshSession();
    } on sb.AuthException catch (e) {
      throw AuthException(e.message);
    }
    notifyListeners();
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

  // Tryb demo nie ma serwera logowania: Google i 2FA działają dopiero
  // po podłączeniu Supabase.
  @override
  bool get needsSecondFactor => false;

  @override
  bool get twoFactorEnabled => false;

  @override
  Future<void> signInWithGoogle() async => throw AuthException('demo');

  @override
  Future<void> resendConfirmation(String email) async {}

  @override
  Future<void> verifySecondFactor(String code) async {}

  @override
  Future<TotpSetup> startTwoFactorSetup() async => throw AuthException('demo');

  @override
  Future<void> confirmTwoFactorSetup(String factorId, String code) async {}

  @override
  Future<void> cancelTwoFactorSetup(String factorId) async {}

  @override
  Future<void> disableTwoFactor(String code) async {}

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
