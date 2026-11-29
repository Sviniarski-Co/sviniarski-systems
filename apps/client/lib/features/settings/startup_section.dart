import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/startup_tab.dart';
import '../../l10n/gen/app_localizations.dart';

/// Karta startowa: ostatnio otwarta albo ulubiona (można wyłączyć —
/// wtedy aplikacja zawsze zaczyna od Pulpitu).
class StartupSection extends ConsumerWidget {
  const StartupSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(startupTabProvider);
    final c = ref.read(startupTabProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.bookmark_outline),
          title: Text(l.startupRemember),
          subtitle: Text(s.enabled ? l.startupRememberOn : l.startupRememberOff),
          value: s.enabled,
          onChanged: c.setEnabled,
        ),
        if (s.enabled) ...[
          const SizedBox(height: 8),
          RadioGroup<StartupMode>(
            groupValue: s.mode,
            onChanged: (m) {
              if (m != null) c.setMode(m);
            },
            child: Column(
              children: [
                RadioListTile<StartupMode>(
                  contentPadding: EdgeInsets.zero,
                  value: StartupMode.last,
                  title: Text(l.startupLast),
                  subtitle: Text(l.startupLastHint),
                ),
                RadioListTile<StartupMode>(
                  contentPadding: EdgeInsets.zero,
                  value: StartupMode.favorite,
                  title: Text(l.startupFavorite),
                  subtitle: Text(l.startupFavoriteHint),
                ),
              ],
            ),
          ),
          if (s.mode == StartupMode.favorite) ...[
            const SizedBox(height: 12),
            DropdownMenu<String>(
              key: const ValueKey('startup-favorite'),
              expandedInsets: EdgeInsets.zero,
              label: Text(l.startupFavoriteTab),
              leadingIcon: Icon(s.favorite.icon, color: scheme.primary),
              initialSelection: s.favorite.name,
              onSelected: (name) {
                final tab = startupTabs.where((t) => t.name == name).firstOrNull;
                if (tab != null) c.setFavorite(tab);
              },
              dropdownMenuEntries: [
                for (final t in startupTabs)
                  DropdownMenuEntry(
                    value: t.name,
                    label: t.label(l),
                    leadingIcon: Icon(t.icon),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
