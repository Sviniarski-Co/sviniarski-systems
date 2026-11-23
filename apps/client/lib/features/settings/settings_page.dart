import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_repository.dart';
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
    final auth = ref.watch(authRepositoryProvider);
    final user = auth.currentUser;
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
        section(
          l.settingsAccount,
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                child: Text(user?.greetingName.characters.first.toUpperCase() ?? '?'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.greetingName ?? '', style: text.titleMedium),
                    Text(user?.email ?? '', style: text.bodyMedium),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: auth.signOut,
                icon: const Icon(Icons.logout),
                label: Text(l.signOut),
              ),
            ],
          ),
        ),
        section(l.settingsHome, const MembersSection()),
        section(l.settingsAppearance, const AccessibilityPanel()),
        section(
          l.settingsAbout,
          Row(
            children: [
              const BrandMark(size: 44, showMotto: true),
              const Spacer(),
              Text(l.settingsVersion(AppConfig.version)),
            ],
          ),
        ),
      ],
    );
  }
}
