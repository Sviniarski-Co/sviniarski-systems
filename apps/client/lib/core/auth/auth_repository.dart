import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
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

/// Platformy „Zaloguj przez…”. Jedno konto = jeden e-mail; każda platforma
/// z tym samym adresem prowadzi do tego samego konta.
enum SocialProvider {
  google('Google', 'assets/integrations/google.svg'),
  facebook('Facebook', 'assets/integrations/facebook.svg'),
  microsoft('Microsoft', 'assets/integrations/microsoft.svg');

  const SocialProvider(this.label, this.logo);
  final String label;
  final String logo;

  /// Nazwa platformy z identyfikatora Supabase (`azure` = Microsoft).
  static String labelOf(String provider) => switch (provider) {
        'google' => google.label,
        'facebook' => facebook.label,
        'azure' => microsoft.label,
        'email' => 'E-mail',
        '' => '',
        _ => provider[0].toUpperCase() + provider.substring(1),
      };
}

/// Krok po zalogowaniu, zanim aplikacja pokaże dom.
enum AccountStepKind {
  /// Sprawdzamy stan konta (ułamek sekundy).
  checking,

  /// Nowa platforma dołączona do konta z hasłem — potwierdź hasłem (raz).
  confirmLink,

  /// Konto założone przez platformę nie ma hasła — trzeba je ustawić.
  createPassword,
}

@immutable
class AccountStep {
  const AccountStep(this.kind, {this.provider});
  final AccountStepKind kind;

  /// Platforma czekająca na połączenie (np. `facebook`).
  final String? provider;
}

/// Hasło przy łączeniu kont jest błędne.
class WrongLinkPasswordException implements Exception {
  const WrongLinkPasswordException();
}

/// Za dużo błędnych prób — blokada na 15 minut.
class TooManyAttemptsException implements Exception {
  const TooManyAttemptsException();
}

/// Ustawienie hasła wymaga kodu z e-maila (sesja jest starsza niż doba).
class ReauthenticationNeededException implements Exception {
  const ReauthenticationNeededException();
}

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

  /// Logowanie przez Google / Facebooka / Microsoft (OAuth). Na webie strona
  /// przechodzi do platformy i wraca; w aplikacjach mobilnych powrót przez
  /// sviniarski://login-callback.
  Future<void> signInWith(SocialProvider provider);

  /// Błąd z powrotu od platformy (np. konto Facebook bez e-maila).
  String? get socialError;

  /// Platformy włączone w Supabase — przycisk pojawia się sam, gdy platforma
  /// zostanie skonfigurowana, bez nowej wersji aplikacji.
  Future<Set<SocialProvider>> enabledProviders();

  /// Co jeszcze trzeba zrobić po zalogowaniu (null = nic, wchodzimy do domu).
  AccountStep? get accountStep;

  /// E-mail bieżącej sesji — także przed pełnym zalogowaniem (ekrany kroków).
  String? get sessionEmail;

  /// Czy konto ma hasło.
  bool get hasPassword;

  /// Potwierdza połączenie nowej platformy hasłem konta.
  Future<void> confirmLink(String password);

  /// Ustawia hasło kontu założonemu przez platformę. Bez [emailCode] może
  /// rzucić [ReauthenticationNeededException] — wtedy [sendPasswordCode].
  Future<void> createPassword(String password, {String? emailCode});

  /// Wysyła 6-cyfrowy kod na e-mail konta.
  Future<void> sendPasswordCode();

  /// „Nie pamiętam hasła”: link do ustawienia nowego hasła na podany adres.
  /// Nie zdradza, czy konto istnieje.
  Future<void> sendPasswordReset(String email);

  /// Otwarto link z e-maila — trzeba ustawić nowe hasło.
  bool get passwordRecovery;

  /// Ustawia nowe hasło po kliknięciu linku z e-maila.
  Future<void> completePasswordRecovery(String password);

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
    _sub = _client.auth.onAuthStateChange.listen(
      (state) {
        if (state.event == sb.AuthChangeEvent.signedOut) {
          _status = null;
          _recovery = false;
        }
        if (state.event == sb.AuthChangeEvent.passwordRecovery) _recovery = true;
        _refreshStatus();
        notifyListeners();
      },
      // Np. powrót od platformy z błędem (konto bez e-maila, anulowanie).
      onError: (Object e) {
        _socialError = e is sb.AuthException ? e.message : e.toString();
        notifyListeners();
      },
    );
    _refreshStatus();
    _detectRecoveryLink();
  }

  final sb.SupabaseClient _client;
  late final StreamSubscription<sb.AuthState> _sub;

  /// Stan konta z bazy (account_status) dla użytkownika [_statusUser].
  Map<String, dynamic>? _status;
  String? _statusUser;
  bool _statusLoading = false;
  String? _socialError;

  @override
  String? get socialError => _socialError;

  @override
  Future<Set<SocialProvider>> enabledProviders() async {
    try {
      final res = await http
          .get(Uri.parse('${AppConfig.supabaseUrl}/auth/v1/settings'), headers: {'apikey': AppConfig.supabaseKey})
          .timeout(const Duration(seconds: 8));
      final external = (jsonDecode(res.body) as Map<String, dynamic>)['external'] as Map<String, dynamic>? ?? {};
      return {
        for (final p in SocialProvider.values)
          if (external[p == SocialProvider.microsoft ? 'azure' : p.name] == true) p,
      };
    } catch (e) {
      debugPrint('auth settings: $e');
      return {SocialProvider.google};
    }
  }

  @override
  String? get sessionEmail => _client.auth.currentUser?.email;

  @override
  bool get hasPassword => _status?['has_password'] != false;

  /// Wczytuje stan konta, gdy sesja jest i 2FA jest spełnione.
  Future<void> _refreshStatus({bool force = false}) async {
    final u = _client.auth.currentUser;
    if (u == null || needsSecondFactor) return;
    if (!force && (_statusLoading || (_status != null && _statusUser == u.id))) return;
    _statusLoading = true;
    try {
      final res = await _client.rpc('account_status');
      _status = Map<String, dynamic>.from(res as Map);
    } catch (e) {
      // Bez odpowiedzi nie blokujemy wejścia — i tak pilnuje tego baza (RLS).
      debugPrint('account_status: $e');
      _status = {'has_password': true, 'pending_link': null};
    } finally {
      _statusUser = u.id;
      _statusLoading = false;
      notifyListeners();
    }
  }

  @override
  AccountStep? get accountStep {
    final u = _client.auth.currentUser;
    if (u == null || needsSecondFactor) return null;
    if (_status == null || _statusUser != u.id) return const AccountStep(AccountStepKind.checking);
    final pending = _status!['pending_link'] as String?;
    if (pending != null) return AccountStep(AccountStepKind.confirmLink, provider: pending);
    if (_status!['has_password'] == false) return const AccountStep(AccountStepKind.createPassword);
    return null;
  }

  @override
  Future<void> confirmLink(String password) async {
    final bool ok;
    try {
      ok = await _client.rpc('confirm_identity_link', params: {'p_password': password}) == true;
    } on sb.PostgrestException catch (e) {
      if (e.message.contains('too_many_attempts')) throw const TooManyAttemptsException();
      throw AuthException(e.message);
    }
    if (!ok) throw const WrongLinkPasswordException();
    await _refreshStatus(force: true);
  }

  @override
  Future<void> createPassword(String password, {String? emailCode}) async {
    try {
      await _client.auth.updateUser(sb.UserAttributes(
        password: password,
        nonce: emailCode?.trim().isEmpty ?? true ? null : emailCode!.trim(),
      ));
    } on sb.AuthException catch (e) {
      final code = e.code ?? '';
      if (code.contains('reauthentication_needed')) throw const ReauthenticationNeededException();
      if (code.contains('reauthentication') || code.contains('nonce') || code.contains('otp')) {
        throw const InvalidCodeException();
      }
      throw AuthException(e.message, code: e.code);
    }
    await _refreshStatus(force: true);
  }

  @override
  Future<void> sendPasswordCode() => _client.auth.reauthenticate();

  // ───────── „Nie pamiętam hasła” ─────────

  /// Link z e-maila wraca z `?recovery=1&code=…`. Kod zapamiętujemy po
  /// ustawieniu hasła, żeby odświeżenie strony nie pytało drugi raz.
  bool _recovery = false;
  static const _recoveryKey = 'recoveryHandledCode';

  void _detectRecoveryLink() {
    if (!kIsWeb) return;
    final q = Uri.base.queryParameters;
    if (q['recovery'] != '1') return;
    SharedPreferences.getInstance().then((prefs) {
      if (prefs.getString(_recoveryKey) != (q['code'] ?? '')) {
        _recovery = true;
        notifyListeners();
      }
    });
  }

  @override
  bool get passwordRecovery => _recovery && _client.auth.currentUser != null;

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: kIsWeb ? '${Uri.base.origin}/?recovery=1' : '$_mobileRedirect?recovery=1',
      );
    } on sb.AuthException catch (e) {
      throw AuthException(e.message, code: e.code);
    }
  }

  @override
  Future<void> completePasswordRecovery(String password) async {
    try {
      await _client.auth.updateUser(sb.UserAttributes(password: password));
    } on sb.AuthException catch (e) {
      throw AuthException(e.message, code: e.code);
    }
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_recoveryKey, Uri.base.queryParameters['code'] ?? '');
    }
    _recovery = false;
    await _refreshStatus(force: true);
    notifyListeners();
  }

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
    // Do czasu podania kodu 2FA (i kroków konta: połączenie, hasło) aplikacja
    // traktuje użytkownika jako niezalogowanego — dane domu nie są pobierane.
    if (u == null || needsSecondFactor || accountStep != null) return null;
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
  Future<void> signInWith(SocialProvider provider) async {
    _socialError = null;
    try {
      await _client.auth.signInWithOAuth(
        switch (provider) {
          SocialProvider.google => sb.OAuthProvider.google,
          SocialProvider.facebook => sb.OAuthProvider.facebook,
          SocialProvider.microsoft => sb.OAuthProvider.azure,
        },
        redirectTo: kIsWeb ? Uri.base.origin : _mobileRedirect,
        // Bez e-maila nie da się dopasować konta — prosimy o niego wprost.
        scopes: switch (provider) {
          SocialProvider.facebook => 'email public_profile',
          SocialProvider.microsoft => 'email openid profile',
          SocialProvider.google => null,
        },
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
    // Po kodzie 2FA: czy jakaś platforma czeka na połączenie, czy jest hasło.
    await _refreshStatus(force: true);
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

  // Tryb demo nie ma serwera logowania: platformy i 2FA działają dopiero
  // po podłączeniu Supabase.
  @override
  bool get needsSecondFactor => false;

  @override
  bool get twoFactorEnabled => false;

  @override
  Future<void> signInWith(SocialProvider provider) async => throw AuthException('demo');

  @override
  String? get socialError => null;

  @override
  Future<Set<SocialProvider>> enabledProviders() async => {SocialProvider.google};

  @override
  AccountStep? get accountStep => null;

  @override
  String? get sessionEmail => _user?.email;

  @override
  bool get hasPassword => true;

  @override
  Future<void> confirmLink(String password) async {}

  @override
  Future<void> createPassword(String password, {String? emailCode}) async {}

  @override
  Future<void> sendPasswordCode() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  bool get passwordRecovery => false;

  @override
  Future<void> completePasswordRecovery(String password) async {}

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
