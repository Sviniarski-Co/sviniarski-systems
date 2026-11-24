import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/auth/auth_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/accessibility_controls.dart';
import '../shell/brand_mark.dart';

/// Wspólny układ ekranów po zalogowaniu (jak ekran kodu 2FA).
class _StepScaffold extends StatelessWidget {
  const _StepScaffold({required this.icon, required this.title, required this.prompt, required this.children});
  final Widget icon;
  final String title;
  final String prompt;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: BrandMark(size: 56)),
                        const SizedBox(height: 40),
                        Center(child: icon),
                        const SizedBox(height: 16),
                        Semantics(
                          header: true,
                          child: Text(title, textAlign: TextAlign.center, style: text.headlineMedium),
                        ),
                        const SizedBox(height: 8),
                        Text(prompt,
                            textAlign: TextAlign.center,
                            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                        const SizedBox(height: 28),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(top: 12, right: 12, child: AccessibilityMenuButton()),
          ],
        ),
      ),
    );
  }
}

Widget _busyLabel(bool busy, String label) => busy
    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
    : Text(label);

Widget _providerIcon(String? provider, ColorScheme scheme) {
  final logo = switch (provider) {
    'google' => SocialProvider.google.logo,
    'facebook' => SocialProvider.facebook.logo,
    'azure' => SocialProvider.microsoft.logo,
    _ => null,
  };
  return logo == null
      ? Icon(Icons.link, size: 44, color: scheme.primary)
      : SvgPicture.asset(logo, width: 44, height: 44);
}

/// „Nie pamiętasz hasła?”: wysyła link do ustawienia nowego hasła.
Future<void> showForgotPasswordDialog(BuildContext context, WidgetRef ref, {String? email}) async {
  final l = AppLocalizations.of(context);
  final controller = TextEditingController(text: email ?? '');
  final messenger = ScaffoldMessenger.of(context);
  final send = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.forgotPassword),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.resetPasswordDialogBody),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            autofocus: email == null,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: l.email, prefixIcon: const Icon(Icons.alternate_email)),
            onSubmitted: (_) => Navigator.pop(context, true),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.resetPasswordSend)),
      ],
    ),
  );
  final address = controller.text.trim();
  controller.dispose();
  if (send != true || !address.contains('@')) return;
  try {
    await ref.read(authRepositoryProvider).sendPasswordReset(address);
    messenger.showSnackBar(SnackBar(content: Text(l.resetLinkSent)));
  } on AuthException catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text(e.code == 'over_email_send_rate_limit' ? l.emailRateLimited : l.authErrorGeneric),
    ));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l.authErrorGeneric)));
  }
}

/// Link z e-maila „Nie pamiętam hasła”: nowe hasło.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});
  static const path = '/reset-password';

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).completePasswordRecovery(_next.text);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'same_password' ? l.resetSamePassword : (e.message.isEmpty ? l.authErrorGeneric : e.message));
      }
    } catch (_) {
      if (mounted) setState(() => _error = l.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = ref.watch(authRepositoryProvider);
    InputDecoration field(String label) => InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            tooltip: l.password,
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          ),
        );
    return _StepScaffold(
      icon: Icon(Icons.lock_reset, size: 44, color: Theme.of(context).colorScheme.primary),
      title: l.resetPasswordTitle,
      prompt: l.resetPasswordPrompt(auth.sessionEmail ?? ''),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _next,
                autofocus: true,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.newPassword],
                decoration: field(l.newPassword),
                validator: (v) => (v ?? '').length >= 8 ? null : l.passwordTooShort,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _repeat,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.newPassword],
                decoration: field(l.repeatPassword),
                validator: (v) => v == _next.text ? null : l.passwordsDontMatch,
                onFieldSubmitted: (_) => _save(),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: _busy ? null : _save, child: _busyLabel(_busy, l.resetPasswordSave)),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _busy ? null : () => ref.read(authRepositoryProvider).signOut(),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}

/// Krótkie sprawdzenie stanu konta zaraz po zalogowaniu.
class AccountStepPage extends StatelessWidget {
  const AccountStepPage({super.key});
  static const checkingPath = '/account-check';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Semantics(
          liveRegion: true,
          label: l.checkingAccount,
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}

/// Pierwsze logowanie nową platformą do istniejącego konta: hasło konta (raz).
class LinkAccountPage extends ConsumerStatefulWidget {
  const LinkAccountPage({super.key});
  static const path = '/link-account';

  @override
  ConsumerState<LinkAccountPage> createState() => _LinkAccountPageState();
}

class _LinkAccountPageState extends ConsumerState<LinkAccountPage> {
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final l = AppLocalizations.of(context);
    if (_password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).confirmLink(_password.text);
    } on WrongLinkPasswordException {
      _password.clear();
      if (mounted) setState(() => _error = l.linkWrongPassword);
    } on TooManyAttemptsException {
      if (mounted) setState(() => _error = l.linkTooManyAttempts);
    } catch (_) {
      if (mounted) setState(() => _error = l.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = ref.watch(authRepositoryProvider);
    final provider = auth.accountStep?.provider;
    final name = SocialProvider.labelOf(provider ?? '');
    return _StepScaffold(
      icon: _providerIcon(provider, Theme.of(context).colorScheme),
      title: l.linkTitle(name),
      prompt: l.linkPrompt(auth.sessionEmail ?? '', name),
      children: [
        // Ukryte pole z adresem: menedżer haseł podpowie hasło do tego konta.
        Offstage(
          child: TextField(
            controller: TextEditingController(text: auth.sessionEmail ?? ''),
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            readOnly: true,
          ),
        ),
        TextField(
          controller: _password,
          autofocus: true,
          obscureText: _obscure,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _confirm(),
          decoration: InputDecoration(
            labelText: l.password,
            prefixIcon: const Icon(Icons.lock_outline),
            errorText: _error,
            suffixIcon: IconButton(
              tooltip: l.password,
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: _busy ? null : _confirm, child: _busyLabel(_busy, l.linkConfirm)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _busy ? null : () => showForgotPasswordDialog(context, ref, email: auth.sessionEmail),
          child: Text(l.forgotPassword),
        ),
        TextButton(
          onPressed: _busy ? null : () => ref.read(authRepositoryProvider).signOut(),
          child: Text(l.twoFactorUseOtherAccount),
        ),
      ],
    );
  }
}

/// Nowe konto założone przez Google/Facebook/Microsoft: trzeba ustawić hasło.
class CreatePasswordPage extends ConsumerStatefulWidget {
  const CreatePasswordPage({super.key});
  static const path = '/create-password';

  @override
  ConsumerState<CreatePasswordPage> createState() => _CreatePasswordPageState();
}

class _CreatePasswordPageState extends ConsumerState<CreatePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  bool _obscure = true;

  /// Sesja starsza niż doba: Supabase wymaga kodu z e-maila.
  bool _needsCode = false;
  String? _error;

  @override
  void dispose() {
    _next.dispose();
    _repeat.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(authRepositoryProvider);
    try {
      await auth.createPassword(_next.text, emailCode: _needsCode ? _code.text : null);
    } on ReauthenticationNeededException {
      try {
        await auth.sendPasswordCode();
        if (mounted) setState(() => _needsCode = true);
      } catch (_) {
        if (mounted) setState(() => _error = l.authErrorGeneric);
      }
    } on InvalidCodeException {
      _code.clear();
      if (mounted) setState(() => _error = l.twoFactorInvalid);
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
    final auth = ref.watch(authRepositoryProvider);
    InputDecoration field(String label) => InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            tooltip: l.password,
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          ),
        );
    return _StepScaffold(
      icon: Icon(Icons.password, size: 44, color: Theme.of(context).colorScheme.primary),
      title: l.createPasswordTitle,
      prompt: _needsCode ? l.emailCodeSent : l.createPasswordPrompt(auth.sessionEmail ?? ''),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Offstage(
                child: TextField(
                  controller: TextEditingController(text: auth.sessionEmail ?? ''),
                  autofillHints: const [AutofillHints.username, AutofillHints.email],
                  readOnly: true,
                ),
              ),
              TextFormField(
                controller: _next,
                autofocus: true,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.newPassword],
                decoration: field(l.newPassword),
                validator: (v) => (v ?? '').length >= 8 ? null : l.passwordTooShort,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _repeat,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.newPassword],
                decoration: field(l.repeatPassword),
                validator: (v) => v == _next.text ? null : l.passwordsDontMatch,
                onFieldSubmitted: (_) => _save(),
              ),
              if (_needsCode) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 6,
                  decoration: InputDecoration(labelText: l.emailCode, counterText: ''),
                  validator: (v) => RegExp(r'^\d{6}$').hasMatch(v ?? '') ? null : l.twoFactorCodeFormat,
                ),
              ],
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: _busy ? null : _save, child: _busyLabel(_busy, l.createPasswordSave)),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _busy ? null : () => ref.read(authRepositoryProvider).signOut(),
          child: Text(l.twoFactorUseOtherAccount),
        ),
      ],
    );
  }
}
