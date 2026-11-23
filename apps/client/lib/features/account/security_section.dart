import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/auth/auth_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';

/// Ustawienia → Bezpieczeństwo: logowanie dwuetapowe (TOTP).
class SecuritySection extends ConsumerStatefulWidget {
  const SecuritySection({super.key});

  @override
  ConsumerState<SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState extends ConsumerState<SecuritySection> {

  Future<void> _enable() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _SetupDialog(),
    );
    if (ok == true && mounted) showSuccess(context, l.twoFactorEnabledMsg, icon: Icons.verified_user);
  }

  Future<void> _disable() async {
    final l = AppLocalizations.of(context);
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => const _DisableDialog(),
    );
    if (done == true && mounted) showSnack(context, l.twoFactorDisabledMsg, icon: Icons.shield_outlined);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = ref.watch(authRepositoryProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // AuthRepository to ChangeNotifier — odświeżamy się po każdej zmianie sesji.
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final on = auth.twoFactorEnabled;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(on ? Icons.verified_user : Icons.shield_outlined,
                color: on ? scheme.primary : scheme.onSurfaceVariant),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.twoFactorTitle, style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    auth.isDemo ? l.twoFactorDemo : (on ? l.twoFactorOn : l.twoFactorOff),
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (!auth.isDemo)
              on
                  ? OutlinedButton(
                      onPressed: _disable,
                      child: Text(l.twoFactorDisable))
                  : FilledButton(
                      onPressed: _enable,
                      child: Text(l.twoFactorEnable)),
          ],
        );
      },
    );
  }
}

/// Wyłączenie 2FA wymaga aktualnego kodu z aplikacji — samo bycie
/// zalogowanym (np. cudzy dostęp do odblokowanego telefonu) nie wystarczy.
class _DisableDialog extends ConsumerStatefulWidget {
  const _DisableDialog();

  @override
  ConsumerState<_DisableDialog> createState() => _DisableDialogState();
}

class _DisableDialogState extends ConsumerState<_DisableDialog> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final code = _code.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = l.twoFactorCodeFormat);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).disableTwoFactor(code);
      if (mounted) Navigator.pop(context, true);
    } on InvalidCodeException {
      _code.clear();
      if (mounted) setState(() => _error = l.twoFactorInvalid);
    } catch (_) {
      if (mounted) setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.twoFactorTitle),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.twoFactorDisableConfirm),
            const SizedBox(height: 8),
            Text(l.twoFactorDisableNeedsCode),
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: Theme.of(context).textTheme.titleLarge?.copyWith(letterSpacing: 8),
              decoration: InputDecoration(
                labelText: l.twoFactorCode,
                counterText: '',
                errorText: _error,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(l.cancel)),
        FilledButton(
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: Text(l.twoFactorDisable),
        ),
      ],
    );
  }
}

/// Supabase zwraca kod QR jako SVG (czasem jako data URI).
String _svgFrom(String qr) {
  if (!qr.startsWith('data:')) return qr;
  return Uri.decodeComponent(qr.substring(qr.indexOf(',') + 1));
}

/// Klucz w grupach po 4 znaki — łatwiej przepisać.
String _grouped(String secret) => [
      for (var i = 0; i < secret.length; i += 4)
        secret.substring(i, i + 4 > secret.length ? secret.length : i + 4),
    ].join(' ');

class _SetupDialog extends ConsumerStatefulWidget {
  const _SetupDialog();

  @override
  ConsumerState<_SetupDialog> createState() => _SetupDialogState();
}

class _SetupDialogState extends ConsumerState<_SetupDialog> {
  final _code = TextEditingController();
  TotpSetup? _setup;
  bool _busy = false;
  String? _error;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final s = await ref.read(authRepositoryProvider).startTwoFactorSetup();
      if (mounted) setState(() => _setup = s);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _cancel() async {
    final s = _setup;
    Navigator.pop(context, false);
    if (s != null) await ref.read(authRepositoryProvider).cancelTwoFactorSetup(s.factorId);
  }

  Future<void> _confirm() async {
    final l = AppLocalizations.of(context);
    final s = _setup;
    if (s == null) return;
    final code = _code.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = l.twoFactorCodeFormat);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).confirmTwoFactorSetup(s.factorId, code);
      if (mounted) Navigator.pop(context, true);
    } on InvalidCodeException {
      _code.clear();
      if (mounted) setState(() => _error = l.twoFactorInvalid);
    } catch (_) {
      if (mounted) setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final s = _setup;
    final mobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    Widget step(int n, String label) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: scheme.primary,
                child: Text('$n',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: scheme.onPrimary)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(label)),
            ],
          ),
        );

    final Widget body;
    if (_failed) {
      body = Text(l.genericError);
    } else if (s == null) {
      body = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          step(1, l.twoFactorStep1),
          step(2, l.twoFactorStep2),
          Center(
            child: Container(
              // Kod QR zawsze na białym tle — inaczej aparaty go nie odczytają.
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Semantics(
                image: true,
                label: 'QR',
                child: SvgPicture.string(_svgFrom(s.qrSvg), width: 188, height: 188),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(l.twoFactorSecret, style: text.labelLarge),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  _grouped(s.secret),
                  style: text.titleMedium?.copyWith(fontFamily: 'monospace', letterSpacing: 1),
                ),
              ),
              IconButton(
                tooltip: l.twoFactorCopy,
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: s.secret));
                  if (context.mounted) showSuccess(context, l.twoFactorCopied, icon: Icons.copy);
                },
              ),
            ],
          ),
          if (mobile)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.open_in_new),
                label: Text(l.twoFactorOpenApp),
                onPressed: () => launchUrl(Uri.parse(s.uri),
                    mode: LaunchMode.externalApplication),
              ),
            ),
          const SizedBox(height: 12),
          step(3, l.twoFactorStep3),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: text.titleLarge?.copyWith(letterSpacing: 8),
            decoration: InputDecoration(
              labelText: l.twoFactorCode,
              counterText: '',
              errorText: _error,
            ),
            onSubmitted: (_) => _confirm(),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text(l.twoFactorTitle),
      content: SizedBox(width: 400, child: SingleChildScrollView(child: body)),
      actions: [
        TextButton(onPressed: _busy ? null : _cancel, child: Text(l.cancel)),
        if (s != null)
          FilledButton(
            onPressed: _busy ? null : _confirm,
            child: Text(l.twoFactorVerify),
          ),
      ],
    );
  }
}
