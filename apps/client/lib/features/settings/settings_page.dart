import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/account_section.dart';
import '../account/security_section.dart';
import '../../core/config.dart';
import '../../l10n/gen/app_localizations.dart';
import '../legal/terms_page.dart';
import '../shell/accessibility_controls.dart';
import '../shell/brand_mark.dart';
import '../shell/page_scaffold.dart';
import 'members_section.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                      header: true,
                      child: Text(title, style: text.titleLarge)),
                  const SizedBox(height: 16),
                  child,
                ],
              ),
            ),
          ),
        );

    return PageScaffold(
      title: l.navSettings,
      children: [
        section(l.settingsAccount, const AccountSection()),
        section(l.securityTitle, const SecuritySection()),
        section(l.settingsHome, const MembersSection()),
        section(l.settingsAppearance, const AccessibilityPanel()),
        section(
          l.settingsAbout,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const BrandMark(size: 44),
                  const Spacer(),
                  Text(l.settingsVersion(AppConfig.version)),
                ],
              ),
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
                      applicationVersion: AppConfig.version,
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
