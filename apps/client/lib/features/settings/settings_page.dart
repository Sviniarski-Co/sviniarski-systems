import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/router.dart';
import '../account/account_page.dart';
import '../../l10n/gen/app_localizations.dart';
import '../legal/terms_page.dart';
import '../shell/accessibility_controls.dart';
import '../shell/brand_mark.dart';
import '../shell/page_scaffold.dart';
import '../shell/update_notice.dart';
import 'members_section.dart';
import 'startup_section.dart';

/// Ustawienia domu i aplikacji. Konto (zdjęcie, hasło, 2FA) jest pod
/// zdjęciem użytkownika, a wygląd, język i dostępność pod ikoną ludzika —
/// tutaj ich nie powielamy, są tylko skróty.

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    Widget section(String title, Widget child) => SettingsCard(title: title, child: child);

    return PageScaffold(
      title: l.navSettings,
      children: [
        const _Shortcuts(),
        section(l.startupTitle, const StartupSection()),
        section(l.settingsHome, const MembersSection()),
        section(
          l.settingsAbout,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const BrandMark(size: 44),
                  const Spacer(),
                  Text(l.settingsVersion(AppConfig.versionLabel)),
                ],
              ),
              const AppUpdateTile(),
              const SizedBox(height: 16),
              Text(l.trademarkNotice,
                  style: text.bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => TermsPage.open(context),
                    icon: const Icon(Icons.gavel_outlined),
                    label: Text(l.termsTitle),
                  ),
                  TextButton.icon(
                    onPressed: openPrivacyPolicy,
                    icon: const Icon(Icons.privacy_tip_outlined),
                    label: Text(l.privacyTitle),
                  ),
                  TextButton.icon(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: l.appTitle,
                      applicationVersion: AppConfig.versionLabel,
                      applicationLegalese: '© 2026 Sviniarski & Co.',
                    ),
                    icon: const Icon(Icons.description_outlined),
                    label: Text(l.openSourceLicenses),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Skróty do ustawień, które mają własne miejsce.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          OutlinedButton.icon(
            onPressed: () => context.go(AppDestination.account.path),
            icon: const Icon(Icons.person_outline),
            label: Text(l.openSettings),
          ),
          Builder(
            builder: (context) => OutlinedButton.icon(
              onPressed: () => AccessibilityMenuButton.open(context),
              icon: const Icon(Icons.accessibility_new),
              label: Text(l.settingsAppearance),
            ),
          ),
        ],
      ),
    );
  }
}
