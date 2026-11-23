import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/integration.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/page_scaffold.dart';

class IntegrationsPage extends StatelessWidget {
  const IntegrationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PageScaffold(
      title: l.integrationsTitle,
      subtitle: l.integrationsSubtitle,
      children: const [IntegrationGrid()],
    );
  }
}

class IntegrationGrid extends StatelessWidget {
  const IntegrationGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 720 ? 2 : 1;
        const gap = 16.0;
        final w = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final p in IntegrationProvider.values)
              SizedBox(
                width: w,
                child: IntegrationCard(
                  provider: p,
                  status: IntegrationStatus.notConnected,
                ),
              ),
          ],
        );
      },
    );
  }
}

class IntegrationCard extends StatelessWidget {
  const IntegrationCard({super.key, required this.provider, required this.status});

  final IntegrationProvider provider;
  final IntegrationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    final color = hc ? scheme.primary : provider.color;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: hc ? 0 : 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: hc ? Border.all(color: color, width: 2) : null,
                  ),
                  child: Icon(provider.icon, color: color, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(provider.displayName, style: text.titleLarge),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.circle,
                              size: 10, color: scheme.onSurfaceVariant),
                          const SizedBox(width: 6),
                          Text(l.statusNotConnected,
                              style: text.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(provider.description(l),
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l.connectComingSoon)),
                ),
                icon: const Icon(Icons.link),
                label: Text(l.connect),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
