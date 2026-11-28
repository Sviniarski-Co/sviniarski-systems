import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/device_control.dart';
import '../../data/motion_state.dart';
import '../../data/home_context.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../shared/labels.dart';
import 'live_tile.dart';

/// Kafelek urządzenia. Jeden wygląd i jeden rozmiar dla każdego typu
/// i każdego systemu — przekaźnik Supli i Sonoff wyglądają i działają tak samo.
class DeviceTile extends StatelessWidget {
  const DeviceTile({super.key, required this.device});
  final Device device;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: LiveTile.width, height: LiveTile.height, child: LiveTile(device: device));
}

/// Menu kafelka: ulubione, pokój, nazwa (dla administratorów domu).
class DeviceMenu extends ConsumerWidget {
  const DeviceMenu({super.key, required this.device});
  final Device device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rooms = ref.watch(roomsProvider);
    final control = ref.read(deviceControlProvider);

    return SizedBox(
      width: 32,
      height: 28,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        tooltip: l.deviceOptions,
        icon: const Icon(Icons.more_vert, size: 20),
        onSelected: (v) async {
          switch (v) {
            case 'details':
              context.go('/devices/${device.id}');
            case 'fav':
              await guarded(context, () => control.setFavorite(device, !device.isFavorite));
            case 'rename':
              final name = await textDialog(context,
                  title: l.renameDevice, label: l.deviceName, initial: device.name);
              if (name != null && context.mounted) {
                await guarded(context, () => control.rename(device, name));
              }
            case 'room:':
              await guarded(context, () => control.moveToRoom(device, null));
            default:
              if (v.startsWith('room:')) {
                await guarded(context, () => control.moveToRoom(device, v.substring(5)));
              }
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'details',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insights_outlined),
              title: Text(l.details),
            ),
          ),
          PopupMenuItem(
            value: 'fav',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(device.isFavorite ? Icons.star_outline : Icons.star),
              title: Text(device.isFavorite ? l.favoriteRemove : l.favoriteAdd),
            ),
          ),
          PopupMenuItem(
            value: 'rename',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.edit_outlined),
              title: Text(l.renameDevice),
            ),
          ),
          if (rooms.isNotEmpty) ...[
            const PopupMenuDivider(),
            PopupMenuItem(enabled: false, child: Text(l.moveToRoom)),
            for (final r in rooms)
              CheckedPopupMenuItem(
                value: 'room:${r.id}',
                checked: device.roomId == r.id,
                child: Text(r.name),
              ),
            CheckedPopupMenuItem(
              value: 'room:',
              checked: device.roomId == null,
              child: Text(l.noRoom),
            ),
          ],
        ],
      ),
    );
  }
}

/// Siatka kafelków o stałym rozmiarze: zawijają się w rzędy, ile się
/// zmieści — tyle samo miejsca na telefonie i na komputerze. Czujniki
/// otwarcia połączone z bramą nie mają osobnego kafelka.
class DeviceGrid extends ConsumerWidget {
  const DeviceGrid({super.key, required this.devices, this.reorder});
  final List<Device> devices;

  /// Tryb układania (Pulpit): przeciągnij kafelek na miejsce innego.
  final void Function(String id, String beforeId)? reorder;

  static const gap = 12.0;

  /// Szerokość kafelka przy danej szerokości siatki. Stała, poza bardzo
  /// wąskimi telefonami (np. 360 px), gdzie zwęża się, by zmieściły się dwa.
  static double tileWidth(double maxWidth) {
    const w = LiveTile.width;
    if (maxWidth >= 2 * w + gap) return w;
    final two = (maxWidth - gap) / 2;
    return two >= 140 ? two : w.clamp(0, maxWidth).toDouble();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links = ref.watch(deviceLinksProvider);
    final tiles = links.tiles(devices);
    return LayoutBuilder(builder: (context, c) {
      final w = tileWidth(c.maxWidth);
      Widget tile(Device d) => SizedBox(
            key: ValueKey(d.id),
            width: w,
            height: LiveTile.height,
            child: LiveTile(device: d),
          );
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final d in tiles)
            if (reorder == null) tile(d) else _Reorderable(device: d, onDrop: reorder!, child: tile(d)),
        ],
      );
    });
  }
}

/// Kafelek, który w trybie układania da się przeciągnąć na miejsce innego.
class _Reorderable extends StatelessWidget {
  const _Reorderable({required this.device, required this.onDrop, required this.child});
  final Device device;
  final void Function(String id, String beforeId) onDrop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DragTarget<String>(
      onWillAcceptWithDetails: (e) => e.data != device.id,
      onAcceptWithDetails: (e) => onDrop(e.data, device.id),
      builder: (context, candidate, _) {
        final frame = DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.primary.withValues(alpha: candidate.isEmpty ? 0.45 : 0.95),
              width: candidate.isEmpty ? 2 : 3,
            ),
          ),
          child: IgnorePointer(child: child),
        );
        return Draggable<String>(
          data: device.id,
          feedback: Material(
            color: Colors.transparent,
            child: Opacity(opacity: 0.85, child: SizedBox(width: LiveTile.width, height: LiveTile.height, child: child)),
          ),
          childWhenDragging: Opacity(opacity: 0.3, child: frame),
          child: MouseRegion(cursor: SystemMouseCursors.grab, child: frame),
        );
      },
    );
  }
}
