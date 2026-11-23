import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../shared/labels.dart';
import 'device_controls.dart';
import '../integrations/provider_logo.dart';

/// Kafelek urządzenia. Kontrolki zależą od typu, nie od marki –
/// przekaźnik Supli i Sonoff wyglądają i działają tak samo.
class DeviceTile extends ConsumerWidget {
  const DeviceTile({super.key, required this.device});
  final Device device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()!.isHighContrast;
    final d = device;
    final active = _isActive(d);

    Future<void> send(DeviceCommand c) async {
      try {
        await ref.read(deviceControlProvider).send(d, c);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.commandFailed)));
        }
      }
    }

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
        const Spacer(),
        if (d.isFavorite)
          Padding(
            padding: const EdgeInsets.only(right: 4, top: 2),
            child: Icon(Icons.star_rounded, size: 20, color: scheme.primary,
                semanticLabel: l.favoriteRemove),
          ),
        if (!d.online)
          _Badge(label: l.deviceOffline, color: scheme.error)
        else
          Tooltip(
            message: d.provider.displayName,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ProviderLogo(provider: d.provider, size: 22),
            ),
          ),
        if (canManage) _DeviceMenu(device: d),
      ],
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 14),
        Text(d.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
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
          child: Padding(padding: const EdgeInsets.all(16), child: body),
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
class _DeviceMenu extends ConsumerWidget {
  const _DeviceMenu({required this.device});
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

/// Responsywna siatka kafelków.
class DeviceGrid extends StatelessWidget {
  const DeviceGrid({super.key, required this.devices});
  final List<Device> devices;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 14.0;
      final columns = (c.maxWidth / 260).floor().clamp(1, 4);
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final d in devices)
            SizedBox(width: w, child: DeviceTile(key: ValueKey(d.id), device: d)),
        ],
      );
    });
  }
}
