import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/home_context.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../devices/device_tile.dart';
import 'dashboard_layout.dart';

/// Ulubione na Pulpicie: kafelki o stałym rozmiarze w zapisanej kolejności.
/// W trybie układania przeciągasz kafelek na miejsce innego.
class DashboardCanvas extends ConsumerStatefulWidget {
  const DashboardCanvas({super.key, required this.devices, this.header});
  final List<Device> devices;

  /// Nagłówek sekcji — przycisk „Edytuj układ” stoi obok niego.
  final Widget? header;

  @override
  ConsumerState<DashboardCanvas> createState() => _DashboardCanvasState();
}

class _DashboardCanvasState extends ConsumerState<DashboardCanvas> {
  bool _editing = false;

  String get _homeId => ref.read(currentHomeProvider)?.id ?? '';

  List<Device> _ordered() {
    final saved = ref.watch(dashboardLayoutProvider)[ref.watch(currentHomeProvider)?.id ?? ''] ?? const {};
    return DashboardGrid.ordered(widget.devices, DashboardGrid.arrange(widget.devices, saved));
  }

  /// Zapis kolejności (w tym samym formacie co dawny układ siatki).
  void _move(List<Device> order, String id, String beforeId) {
    final ids = [for (final d in order) d.id]..remove(id);
    final at = ids.indexOf(beforeId);
    ids.insert(at < 0 ? ids.length : at, id);
    ref.read(dashboardLayoutProvider.notifier).save(_homeId, {
      for (var i = 0; i < ids.length; i++) ids[i]: TileRect(0, i * DashboardGrid.minH, DashboardGrid.minW, DashboardGrid.minH),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final order = _ordered();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              Expanded(child: widget.header ?? const SizedBox.shrink()),
              if (_editing) ...[
                TextButton.icon(
                  onPressed: () => ref.read(dashboardLayoutProvider.notifier).reset(_homeId),
                  icon: const Icon(Icons.restart_alt),
                  label: Text(l.layoutReset),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => setState(() => _editing = false),
                  icon: const Icon(Icons.check),
                  label: Text(l.layoutDone),
                ),
              ] else
                IconButton.outlined(
                  tooltip: l.layoutEdit,
                  onPressed: () => setState(() => _editing = true),
                  icon: const Icon(Icons.dashboard_customize_outlined),
                ),
            ],
          ),
        ),
        if (_editing)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l.layoutHint, style: TextStyle(color: scheme.onSurfaceVariant)),
          ),
        DeviceGrid(
          devices: order,
          reorder: _editing ? (id, before) => _move(order, id, before) : null,
        ),
      ],
    );
  }
}
