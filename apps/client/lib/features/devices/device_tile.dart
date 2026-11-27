import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../shared/labels.dart';
import 'camera_view.dart';
import 'device_controls.dart';
import 'live_tile.dart';
import '../integrations/provider_logo.dart';

/// Kafelek urządzenia. Kontrolki zależą od typu, nie od marki –
/// przekaźnik Supli i Sonoff wyglądają i działają tak samo.
class DeviceTile extends ConsumerWidget {
  const DeviceTile({super.key, required this.device, this.fill = false});
  final Device device;

  /// Kafelek wypełnia zadane pole (układ na Pulpicie); nadmiar treści się przewija.
  final bool fill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bramy, rolety i światła: kafelek, który jest urządzeniem.
    if (liveTileSupported(device)) return LiveTile(device: device, fill: fill);
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    final d = device;
    final active = _isActive(d);

    Future<void> send(DeviceCommand c) async {
      // Brama/garaż z kamerą: od razu widać, co się dzieje.
      if (d.cameraId != null) ref.read(cameraPeekProvider.notifier).show(d.id);
      try {
        await ref.read(deviceControlProvider).send(d, c);
      } catch (_) {
        if (context.mounted) {
          showError(context, l.commandFailed);
        }
      }
    }

    final peekAt = d.cameraId == null ? null : ref.watch(cameraPeekProvider)[d.id];
    final role = ref.watch(currentRoleProvider);
    final canControl = role?.canControl ?? true;
    final canManage = role?.canManage ?? false;
    final accent = scheme.primary;
    final tileColor = active && !hc
        ? Color.alphaBlend(accent.withValues(alpha: 0.10), scheme.surfaceContainerLowest)
        : scheme.surfaceContainerLowest;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: active ? accent : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: hc ? Border.all(color: scheme.primary, width: 2) : null,
          ),
          child: Icon(
            active ? d.type.activeIcon : d.type.icon,
            color: active ? scheme.onPrimary : scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        // Nazwa i pochodzenie obok ikony — kafelek jest niższy i czytelniejszy.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.2)),
              const SizedBox(height: 4),
              if (!d.online)
                _Badge(label: l.deviceOffline, color: scheme.error)
              else
                Row(
                  children: [
                    ProviderLogo(provider: d.provider, size: 14),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(d.provider.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (d.cameraId != null)
          SizedBox(
            width: 32,
            height: 28,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: l.cameraShow,
              iconSize: 20,
              onPressed: () {
                final peek = ref.read(cameraPeekProvider.notifier);
                peekAt == null ? peek.show(d.id) : peek.hide(d.id);
              },
              icon: Icon(peekAt == null ? Icons.videocam_outlined : Icons.videocam_off_outlined),
            ),
          ),
        if (d.isFavorite)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2),
            child: Icon(Icons.star_rounded, size: 20, color: scheme.primary,
                semanticLabel: l.favoriteRemove),
          ),
        if (canManage) DeviceMenu(device: d),
      ],
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 12),
        if (peekAt != null) ...[
          CameraView(
            key: ValueKey(peekAt),
            cameraId: d.cameraId!,
            autoplay: true,
            refreshEvery: const Duration(milliseconds: 2500),
            stopAfter: const Duration(seconds: 30),
            onFinished: () => ref.read(cameraPeekProvider.notifier).hide(d.id),
          ),
          const SizedBox(height: 12),
        ],
        IgnorePointer(
          ignoring: !canControl,
          child: DeviceControls(device: d, send: send),
        ),
      ],
    );

    final switchable = d.type.isSwitchable && d.online && canControl;

    return Semantics(
      container: true,
      label: d.name,
      child: Card(
        color: tileColor,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // Przełączalne: dotknięcie przełącza. Pozostałe: otwiera szczegóły.
          onTap: switchable
              ? () => send(const DeviceCommand.toggle())
              : () => context.go('/devices/${d.id}'),
          onLongPress: () => context.go('/devices/${d.id}'),
          child: fill
              ? SizedBox.expand(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    physics: const ClampingScrollPhysics(),
                    child: body,
                  ),
                )
              : Padding(padding: const EdgeInsets.all(16), child: body),
        ),
      ),
    );
  }

  static bool _isActive(Device d) => switch (d.type) {
        DeviceType.light ||
        DeviceType.socket ||
        DeviceType.switchRelay ||
        DeviceType.dimmer ||
        DeviceType.rgbLight ||
        DeviceType.thermostat =>
          d.isOn,
        DeviceType.rollerShutter => (d.position ?? 0) > 0,
        DeviceType.gate || DeviceType.garageDoor || DeviceType.lock => d.closed == false,
        DeviceType.sensor => d.closed == false || d.detected == true,
        _ => d.online,
      };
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

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

/// Responsywna siatka kafelków bez pustych miejsc: kafelki układają się
/// w kolumnach jeden pod drugim (jak na tablicy), a nie w rzędach, gdzie
/// pod niskim kafelkiem zostawała dziura do wysokości najwyższego.
class DeviceGrid extends StatelessWidget {
  const DeviceGrid({super.key, required this.devices});
  final List<Device> devices;

  static const gap = 12.0;

  /// Przybliżona wysokość kafelka — wystarczy do wyrównania kolumn.
  static double estimatedHeight(Device d) => liveTileSupported(d) ? LiveTile.height : switch (d.type) {
        DeviceType.gate || DeviceType.garageDoor || DeviceType.rollerShutter => 215,
        DeviceType.dimmer || DeviceType.rgbLight => 150,
        DeviceType.energyMeter => 140,
        DeviceType.thermostat => 165,
        DeviceType.thermometer || DeviceType.humidity => 120,
        DeviceType.sensor => 95,
        DeviceType.camera => 250,
        _ => 110,
      };

  /// Rozkład na kolumny: kolejny kafelek trafia do najkrótszej kolumny,
  /// więc kolumny kończą się na podobnej wysokości.
  static List<List<Device>> layout(List<Device> devices, int columns) {
    final cols = List.generate(columns, (_) => <Device>[]);
    final heights = List.filled(columns, 0.0);
    for (final d in devices) {
      var best = 0;
      for (var i = 1; i < columns; i++) {
        if (heights[i] < heights[best] - 1) best = i;
      }
      cols[best].add(d);
      heights[best] += estimatedHeight(d) + gap;
    }
    return cols;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final columns = (c.maxWidth / 250).floor().clamp(1, 4);
      final cols = layout(devices, columns);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final d in cols[i])
                    Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: DeviceTile(key: ValueKey(d.id), device: d),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    });
  }
}
