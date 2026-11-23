import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../l10n/gen/app_localizations.dart';
import 'page_scaffold.dart';

class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.destination});

  final AppDestination destination;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return PageScaffold(
      title: destination.label(l),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(destination.selectedIcon,
                      size: 40, color: scheme.primary),
                ),
                const SizedBox(height: 20),
                Text(l.comingSoonTitle,
                    style: text.titleLarge, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(l.comingSoonBody,
                    style: text.bodyLarge
                        ?.copyWith(color: scheme.onSurfaceVariant),
                    textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => context.go(AppDestination.integrations.path),
                  icon: const Icon(Icons.hub),
                  label: Text(l.navIntegrations),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
