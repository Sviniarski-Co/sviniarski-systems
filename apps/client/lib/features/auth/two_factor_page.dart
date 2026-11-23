import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/accessibility_controls.dart';
import '../shell/brand_mark.dart';

/// Drugi krok logowania: kod z aplikacji uwierzytelniającej.
/// Hasło (albo Google) jest już sprawdzone; dopiero ten kod otwiera dostęp
/// do domu — baza danych i Hub też tego pilnują.
class TwoFactorPage extends ConsumerStatefulWidget {
  const TwoFactorPage({super.key});

  @override
  ConsumerState<TwoFactorPage> createState() => _TwoFactorPageState();
}

class _TwoFactorPageState extends ConsumerState<TwoFactorPage> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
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
      await ref.read(authRepositoryProvider).verifySecondFactor(code);
    } on InvalidCodeException {
      _code.clear();
      if (mounted) setState(() => _error = l.twoFactorInvalid);
    } catch (_) {
      if (mounted) setState(() => _error = l.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandMark(size: 56)),
                      const SizedBox(height: 40),
                      Icon(Icons.verified_user_outlined, size: 44, color: scheme.primary),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        child: Text(l.twoFactorTitle,
                            textAlign: TextAlign.center, style: text.headlineMedium),
                      ),
                      const SizedBox(height: 8),
                      Text(l.twoFactorPrompt,
                          textAlign: TextAlign.center,
                          style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 28),
                      TextField(
                        controller: _code,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        maxLength: 6,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: text.headlineSmall?.copyWith(letterSpacing: 10),
                        decoration: InputDecoration(
                          labelText: l.twoFactorCode,
                          counterText: '',
                          errorText: _error,
                        ),
                        onChanged: (v) {
                          // Sześć cyfr = od razu sprawdzamy, bez szukania przycisku.
                          if (v.length == 6 && !_busy) _verify();
                        },
                        onSubmitted: (_) => _verify(),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _verify,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5),
                              )
                            : Text(l.twoFactorVerify),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => ref.read(authRepositoryProvider).signOut(),
                        child: Text(l.twoFactorUseOtherAccount),
                      ),
                    ],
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
