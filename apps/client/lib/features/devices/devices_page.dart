import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../data/home_context.dart';
import '../../domain/integration.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/page_scaffold.dart';
import '../shell/section_tabs.dart';
import 'device_tile.dart';
import '../integrations/provider_logo.dart';

class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> {
  IntegrationProvider? _filter;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final devices = ref.watch(homeDevicesProvider);
    final rooms = ref.watch(roomsProvider);

    return PageScaffold(
      tabs: const SectionTabs.devices(),
      title: l.navDevices,
      children: [
        devices.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('$e'),
          data: (list) {
            if (list.isEmpty) return const DevicesEmptyState();
            final providers = {for (final d in list) d.provider};
            final shown =
                _filter == null ? list : list.where((d) => d.provider == _filter).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (providers.length > 1) ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(l.filterAll),
                        selected: _filter == null,
                        onSelected: (_) => setState(() => _filter = null),
                      ),
                      for (final p in providers)
                        ChoiceChip(
                          avatar: ProviderLogo(provider: p, size: 20),
                          label: Text(p.displayName),
                          selected: _filter == p,
                          onSelected: (_) => setState(() => _filter = p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                if (rooms.isEmpty)
                  DeviceGrid(devices: shown)
                else
                  for (final (title, group) in [
                    for (final r in rooms) (r.name, shown.where((d) => d.roomId == r.id).toList()),
                    (l.noRoom, shown.where((d) => !rooms.any((r) => r.id == d.roomId)).toList()),
                  ])
                    if (group.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 12),
                        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
                      ),
                      DeviceGrid(devices: group),
                      const SizedBox(height: 20),
                    ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class DevicesEmptyState extends StatelessWidget {
  const DevicesEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          children: [
            Icon(Icons.devices_other, size: 48, color: scheme.primary),
            const SizedBox(height: 16),
            Text(l.devicesEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(l.devicesEmptyBody,
                style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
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
    );
  }
}
