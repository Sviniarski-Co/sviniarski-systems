import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/brand.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/accessibility_controls.dart';
import '../shell/brand_mark.dart';
import '../../domain/integration.dart';
import '../integrations/provider_logo.dart';
import '../legal/terms_page.dart';
import 'account_step_pages.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  String? _info;

  /// Konto czeka na potwierdzenie e-mailem — pokazujemy „Wyślij ponownie”.
  bool _canResend = false;

  /// Platformy włączone w Supabase; do czasu odpowiedzi pokazujemy Google.
  Set<SocialProvider> _shown = const {SocialProvider.google};

  @override
  void initState() {
    super.initState();
    ref.read(authRepositoryProvider).enabledProviders().then((p) {
      if (mounted) setState(() => _shown = p);
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
      _canResend = false;
    });
    final auth = ref.read(authRepositoryProvider);
    try {
      if (_signUp) {
        final r = await auth.signUp(
          _email.text.trim(),
          _password.text,
          locale: Localizations.localeOf(context).languageCode,
        );
        if (r == SignUpResult.confirmEmail && mounted) {
          setState(() {
            _info = l.checkEmailConfirm;
            _canResend = true;
          });
        }
      } else {
        await auth.signIn(_email.text.trim(), _password.text);
      }
    } on AuthException catch (e) {
      setState(() {
        if (e.code == 'email_not_confirmed') {
          _error = l.emailNotConfirmed;
          _canResend = true;
        } else {
          _error = e.message.isEmpty ? l.authErrorGeneric : e.message;
        }
      });
    } catch (_) {
      setState(() => _error = l.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    final email = _email.text.trim();
    if (email.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).resendConfirmation(email);
      if (mounted) setState(() => _info = l.confirmationResent);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'over_email_send_rate_limit'
            ? l.emailRateLimited
            : (e.message.isEmpty ? l.authErrorGeneric : e.message));
      }
    } catch (_) {
      if (mounted) setState(() => _error = l.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _social(SocialProvider provider) async {
    final l = AppLocalizations.of(context);
    final auth = ref.read(authRepositoryProvider);
    if (auth.isDemo) {
      setState(() => _error = l.googleUnavailableDemo);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Na webie strona przechodzi do platformy i po zgodzie wraca zalogowana.
      await auth.signInWith(provider);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message.isEmpty ? l.authErrorGeneric : e.message);
    } catch (_) {
      if (mounted) setState(() => _error = l.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final split = width >= 980;

    final form = _buildForm(context, l);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            if (split)
              Row(
                children: [
                  const Expanded(flex: 5, child: _HeroPanel()),
                  Expanded(flex: 4, child: Center(child: form)),
                ],
              )
            else
              Center(child: form),
            Positioned(
              top: 12,
              right: 12,
              child: const AccessibilityMenuButton(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, AppLocalizations l) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final auth = ref.watch(authRepositoryProvider);
    final split = MediaQuery.sizeOf(context).width >= 980;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!split) ...[
                  const Center(child: BrandMark(size: 56)),
                  const SizedBox(height: 40),
                ],
                Semantics(
                  header: true,
                  child: Text(_signUp ? l.signUp : l.loginTitle,
                      style: text.headlineLarge),
                ),
                const SizedBox(height: 8),
                Text(l.loginSubtitle,
                    style: text.bodyLarge
                        ?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 28),
                if (auth.isDemo) ...[
                  _Notice(icon: Icons.science_outlined, text: l.demoModeBanner),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l.email,
                    prefixIcon: const Icon(Icons.alternate_email),
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
                    return ok ? null : l.emailInvalid;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: [
                    _signUp ? AutofillHints.newPassword : AutofillHints.password
                  ],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l.password,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: l.password,
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (v) {
                    if (auth.isDemo) return null;
                    return (v ?? '').length >= 8 ? null : l.passwordTooShort;
                  },
                ),
                if (!_signUp && !auth.isDemo)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () => showForgotPasswordDialog(context, ref,
                              email: _email.text.trim().isEmpty ? null : _email.text.trim()),
                      child: Text(l.forgotPassword),
                    ),
                  ),
                if ((_error ?? _socialErrorText(auth.socialError, l)) case final err?) ...[
                  const SizedBox(height: 14),
                  _Notice(icon: Icons.error_outline, text: err, error: true),
                ],
                if (_info != null) ...[
                  const SizedBox(height: 14),
                  _Notice(icon: Icons.mark_email_read_outlined, text: _info!),
                ],
                if (_canResend && !auth.isDemo)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _busy ? null : _resend,
                      icon: const Icon(Icons.forward_to_inbox_outlined),
                      label: Text(l.resendConfirmation),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(_signUp ? l.signUp : l.signIn),
                ),
                if (_shown.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(l.orDivider,
                            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                for (final p in SocialProvider.values.where(_shown.contains)) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _social(p),
                    icon: SvgPicture.asset(p.logo, width: 20, height: 20),
                    label: Text(switch (p) {
                      SocialProvider.google => l.continueWithGoogle,
                      SocialProvider.facebook => l.continueWithFacebook,
                      SocialProvider.microsoft => l.continueWithMicrosoft,
                    }),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _signUp = !_signUp;
                            _error = null;
                            _info = null;
                          }),
                  child: Text(_signUp ? l.haveAccount : l.noAccount),
                ),
                const SizedBox(height: 4),
                const TermsAcceptNotice(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Błąd z powrotu od platformy, po ludzku.
String? _socialErrorText(String? raw, AppLocalizations l) {
  if (raw == null || raw.isEmpty) return null;
  final s = raw.toLowerCase();
  if (s.contains('email')) return l.socialNoEmail;
  if (s.contains('access_denied') || s.contains('cancel')) return null;
  return l.authErrorGeneric;
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, this.error = false});
  final IconData icon;
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = error ? scheme.error : scheme.primary;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}

/// Lewy panel ekranu logowania z marką.
class _HeroPanel extends StatelessWidget {
  const _HeroPanel();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<BrandTokens>()!;
    final text = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tokens.heroGradient,
        ),
        border: tokens.isHighContrast
            ? Border.all(color: Brand.hcYellow, width: 2)
            : null,
      ),
      child: Stack(
        children: [
          if (!tokens.isHighContrast)
            Positioned(
              right: -60,
              bottom: -60,
              child: Icon(Icons.settings,
                  size: 360, color: Colors.white.withValues(alpha: 0.04)),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandMark(size: 48, showText: false, onDarkBackground: true),
              const Spacer(),
              Text(
                'Sviniarski',
                style: text.displayMedium?.copyWith(color: tokens.onHero, height: 1.05),
              ),
              const SizedBox(height: 16),
              Container(
                width: 64,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.isHighContrast ? Brand.hcYellow : Brand.copper,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l.motto,
                style: text.titleLarge?.copyWith(
                  color: tokens.onHero.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w500,
                  letterSpacing: 8,
                ),
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 28,
                runSpacing: 20,
                children: [
                  for (final (name, provider) in const [
                    ('Supla', IntegrationProvider.supla),
                    ('eWeLink', IntegrationProvider.ewelink),
                    ('Imou', IntegrationProvider.imou),
                    ('Hikvision', IntegrationProvider.hikvision),
                    ('AI', null),
                  ])
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (provider != null)
                          ProviderLogo(provider: provider, size: 72)
                        else
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(
                                  color: tokens.onHero.withValues(alpha: 0.45),
                                  width: 1.5),
                            ),
                            child: Icon(Icons.auto_awesome,
                                size: 36, color: tokens.onHero),
                          ),
                        const SizedBox(height: 10),
                        Text(name,
                            style: text.titleMedium?.copyWith(
                                color: tokens.onHero, fontWeight: FontWeight.w600)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
