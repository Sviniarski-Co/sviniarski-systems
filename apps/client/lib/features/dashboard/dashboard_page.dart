import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/router.dart';
import '../../data/account_repository.dart';
import '../../data/home_context.dart';
import '../../domain/device.dart';
import 'dashboard_canvas.dart';
import '../rooms/rooms_page.dart';
import '../scenes/scenes_page.dart';
import '../../domain/integration.dart';
import '../../l10n/gen/app_localizations.dart';
import '../integrations/integrations_page.dart';
import '../shell/page_scaffold.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(authRepositoryProvider).currentUser;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final devices = ref.watch(homeDevicesProvider).value ?? const <Device>[];
    final integrations = ref.watch(integrationsProvider);
    final rooms = ref.watch(roomsProvider);
    final scenes = ref.watch(scenesProvider);
    final connected = integrations.values.where((i) => i.isConnected).length;

    // Ulubione na pulpicie; gdy ich brak – pierwsze 8 urządzeń.
    final favorites = devices.where((d) => d.isFavorite).toList();
    final featured = favorites.isNotEmpty ? favorites : devices.take(8).toList();

    Widget sectionHeader(String title, {VoidCallback? onMore}) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              Expanded(
                child: Semantics(header: true, child: Text(title, style: text.headlineSmall)),
              ),
              if (onMore != null) TextButton(onPressed: onMore, child: Text(l.seeAll)),
            ],
          ),
        );

    return PageScaffold(
      children: [
        Semantics(
          header: true,
          child: Text(l.dashboardGreeting(ref.watch(profileProvider).value?.label ?? user?.greetingName ?? ''), style: text.headlineMedium),
        ),
        const SizedBox(height: 6),
        Text(l.dashboardSubtitle, style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 20),
        _Stats(items: [
          (Icons.devices_other, l.statDevices, '${devices.length}', AppDestination.devices.path),
          (Icons.meeting_room, l.statRooms, '${rooms.length}', AppDestination.rooms.path),
          (Icons.auto_awesome, l.scenesTitle, '${scenes.length}', AppDestination.scenes.path),
          (Icons.hub, l.statIntegrations, '$connected/${IntegrationProvider.values.length}', AppDestination.integrations.path),
        ]),
        const SizedBox(height: 32),
        if (scenes.isNotEmpty) ...[
          sectionHeader(l.scenesTitle, onMore: () => context.go(AppDestination.scenes.path)),
          SceneGrid(scenes: scenes.take(5).toList()),
          const SizedBox(height: 32),
        ],
        if (rooms.isNotEmpty) ...[
          sectionHeader(l.navRooms, onMore: () => context.go(AppDestination.rooms.path)),
          RoomGrid(rooms: rooms, devices: devices),
          const SizedBox(height: 32),
        ],
        if (featured.isNotEmpty) ...[
          // Własny układ kafelków (siatka z przyciąganiem), zapisany na koncie.
          DashboardCanvas(
            devices: featured,
            header: Row(
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(favorites.isNotEmpty ? l.favoritesTitle : l.yourDevices, style: text.headlineSmall),
                  ),
                ),
                TextButton(onPressed: () => context.go(AppDestination.devices.path), child: Text(l.seeAll)),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
        if (devices.isEmpty) ...[
          Semantics(
            header: true,
            child: Text(l.dashboardEmptyTitle, style: text.headlineSmall),
          ),
          const SizedBox(height: 6),
          Text(l.dashboardEmptyBody,
              style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 20),
          const IntegrationGrid(),
          const SizedBox(height: 24),
        ],
        _IdeaCard(title: l.dashboardIdeaTitle, body: l.dashboardIdeaBody),
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.items});
  final List<(IconData, String, String, String)> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return LayoutBuilder(builder: (context, c) {
      final columns = c.maxWidth >= 760 ? 4 : 2;
      const gap = 12.0;
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (icon, label, value, path) in items)
            SizedBox(
              width: w,
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.go(path),
                  child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Icon(icon, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(value, style: text.headlineSmall),
                            Text(label,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lightbulb_outline, color: scheme.primary, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  const SizedBox(height: 6),
                  Text(body,
                      style: text.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
