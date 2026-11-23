import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/account_section.dart';
import '../account/security_section.dart';
import '../../core/config.dart';
import '../../l10n/gen/app_localizations.dart';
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
          Row(
            children: [
              const BrandMark(size: 44),
              const Spacer(),
              Text(l.settingsVersion(AppConfig.version)),
            ],
          ),
        ),
      ],
    );
  }
}
