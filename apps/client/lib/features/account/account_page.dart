import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../shell/page_scaffold.dart';
import 'account_section.dart';
import 'security_section.dart';

/// Ustawienia użytkownika — otwierane kliknięciem w swoje zdjęcie/nick:
/// zdjęcie, nick, e-mail, hasło, 2FA, wylogowanie.
/// Wygląd, język i dostępność są pod ikoną ludzika, a ustawienia domu
/// i aplikacji w karcie „Ustawienia”.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PageScaffold(
      title: l.openSettings,
      children: [
        SettingsCard(title: l.settingsAccount, child: const AccountSection()),
        SettingsCard(title: l.securityTitle, child: const SecuritySection()),
      ],
    );
  }
}

/// Karta sekcji ustawień z nagłówkiem.
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: Theme.of(context).textTheme.titleLarge),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
