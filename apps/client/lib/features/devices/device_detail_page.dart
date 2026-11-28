import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/device.dart';
import '../../domain/travel_estimate.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/page_scaffold.dart';
import 'camera_view.dart';
import '../../data/motion_state.dart';
import 'device_charts.dart';
import 'device_controls.dart';
import '../shared/labels.dart';

/// Pełny widok urządzenia: sterowanie, wszystkie odczyty i historia.
class DeviceDetailPage extends ConsumerWidget {
  const DeviceDetailPage({super.key, required this.deviceId});
  final String deviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final devices = ref.watch(homeDevicesProvider).value ?? const <Device>[];
    final d = devices.where((x) => x.id == deviceId).firstOrNull;
    final rooms = {for (final r in ref.watch(roomsProvider)) r.id: r.name};
    final canControl = ref.watch(currentRoleProvider)?.canControl ?? true;
    final canManage = ref.watch(currentRoleProvider)?.canManage ?? false;
    final cameras = devices.where((x) => x.type == DeviceType.camera).toList();
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final back = IconButton(
      tooltip: l.navDevices,
      onPressed: () => context.canPop() ? context.pop() : context.go('/devices'),
      icon: const Icon(Icons.arrow_back),
    );

    if (d == null) {
      return PageScaffold(title: l.navDevices, leading: back, children: [
        const Center(child: CircularProgressIndicator()),
      ]);
    }

    Future<void> send(DeviceCommand c) async {
      try {
        await ref.read(deviceControlProvider).send(d, c);
      } catch (_) {
        if (context.mounted) {
          showError(context, l.commandFailed);
        }
      }
    }

    Widget card(String? title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Semantics(header: true, child: Text(title, style: text.titleLarge)),
                    const SizedBox(height: 14),
                  ],
                  child,
                ],
              ),
            ),
          ),
        );

    final subtitle = [
      if (d.roomId != null && rooms[d.roomId] != null) rooms[d.roomId]!,
      d.provider.displayName,
      d.online ? l.deviceOnline : l.deviceOffline,
    ].join(' · ');

    return PageScaffold(
      title: d.name,
      subtitle: subtitle,
      leading: back,
      children: [
        card(
          null,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(d.type.activeIcon, color: scheme.primary, size: 30),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: IgnorePointer(
                  ignoring: !canControl,
                  child: DeviceControls(device: d, send: send, large: true),
                ),
              ),
            ],
          ),
        ),
        if (d.type == DeviceType.energyMeter) ...[
          card(l.readingsTitle, _MeterSummary(device: d)),
          if (d.phases.isNotEmpty) card(l.phasesTitle, _PhasesTable(device: d)),
        ],
        if (d.type == DeviceType.counter) card(l.readingsTitle, _CounterSummary(device: d)),
        if (d.type == DeviceType.other && d.raw.isNotEmpty) card(l.rawState, _RawState(raw: d.raw)),
        if (hasMotion(d.type) && canControl) card(l.travelTitle, _TravelSetting(device: d)),
        if (d.type.hasHistory) DeviceCharts(device: d, card: card),
        // Kamera podglądu: po poleceniu na kafelku widać obraz (np. brama na wjeździe).
        if (d.type != DeviceType.camera && cameras.isNotEmpty && canManage)
          card(
            l.previewCamera,
            DropdownButtonFormField<String?>(
              initialValue: cameras.any((c) => c.id == d.cameraId) ? d.cameraId : null,
              isExpanded: true,
              decoration: InputDecoration(helperText: l.previewCameraHint),
              items: [
                DropdownMenuItem<String?>(value: null, child: Text(l.previewCameraNone)),
                for (final c in cameras) DropdownMenuItem<String?>(value: c.id, child: Text(c.name)),
              ],
              onChanged: (id) => guarded(context, () => ref.read(homeRepositoryProvider).setDeviceCamera(d.id, id)),
            ),
          ),
        if (d.type != DeviceType.camera && d.cameraId != null && cameras.any((c) => c.id == d.cameraId))
          card(l.cameraImage, CameraView(cameraId: d.cameraId!, autoplay: true, controls: true, refreshEvery: const Duration(seconds: 2))),
      ],
    );
  }
}

/// Czas pełnego otwarcia — z niego kafelek liczy pozycję w trakcie ruchu.
class _TravelSetting extends ConsumerStatefulWidget {
  const _TravelSetting({required this.device});
  final Device device;

  @override
  ConsumerState<_TravelSetting> createState() => _TravelSettingState();
}

class _TravelSettingState extends ConsumerState<_TravelSetting> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = widget.device;
    final times = ref.watch(travelTimesProvider)[d.id] ?? travelTimesFor(d);
    final saved = times.opening.inSeconds;
    final value = _drag ?? saved.toDouble();
    final muted = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final source = switch (times.source) {
      TravelSource.manual => l.travelManual,
      TravelSource.system => l.travelSystem(times.opening.inSeconds, times.closing.inSeconds),
      TravelSource.learned => l.travelAuto(times.closing.inSeconds, times.samples),
      TravelSource.fallback => l.travelDefault(saved),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.travelHint, style: muted),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: Text(source, style: muted)),
            if (times.source == TravelSource.manual)
              TextButton(
                onPressed: () => ref.read(tileTravelProvider.notifier).clear(d.id),
                child: Text(l.travelUseAuto),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value.clamp(3, 120),
                min: 3,
                max: 120,
                divisions: 117,
                label: l.travelSeconds(value.round()),
                semanticFormatterCallback: (v) => l.travelSeconds(v.round()),
                onChanged: (v) => setState(() => _drag = v),
                onChangeEnd: (v) {
                  setState(() => _drag = null);
                  ref.read(tileTravelProvider.notifier).set(d.id, v.round());
                },
              ),
            ),
            SizedBox(width: 56, child: Text(l.travelSeconds(value.round()), textAlign: TextAlign.end)),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(label, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _MeterSummary extends StatelessWidget {
  const _MeterSummary({required this.device});
  final Device device;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = device;
    final cur = d.currency ?? '';
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        if (d.power != null) _Stat(l.powerLabel, fmtPower(d.power!)),
        if (d.energy != null) _Stat(l.energyTotal, fmtEnergy(d.energy!)),
        if ((d.energyReverse ?? 0) > 0) _Stat(l.energyReturned, fmtEnergy(d.energyReverse!)),
        if (d.cost != null) _Stat(l.costLabel, '${fmtNum(d.cost!, digits: 2)} $cur'),
        if (d.pricePerUnit != null) _Stat(l.pricePerUnit, '${fmtNum(d.pricePerUnit!, digits: 2)} $cur/kWh'),
      ],
    );
  }
}

class _PhasesTable extends StatelessWidget {
  const _PhasesTable({required this.device});
  final Device device;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final phases = device.phases;
    String v(double? x, String unit, {int digits = 1}) => x == null ? '—' : '${fmtNum(x, digits: digits)} $unit';
    final rows = <(String, String Function(MeterPhase))>[
      (l.voltageLabel, (p) => v(p.voltage, 'V')),
      (l.currentLabel, (p) => v(p.current, 'A', digits: 2)),
      (l.powerLabel, (p) => p.power == null ? '—' : fmtPower(p.power!)),
      (l.reactivePower, (p) => v(p.powerReactive, 'var', digits: 0)),
      (l.apparentPower, (p) => v(p.powerApparent, 'VA', digits: 0)),
      (l.powerFactor, (p) => v(p.powerFactor, '', digits: 2)),
      (l.phaseAngle, (p) => v(p.phaseAngle, '°')),
      (l.frequencyLabel, (p) => v(p.frequency, 'Hz', digits: 2)),
      (l.energyTotal, (p) => p.energy == null ? '—' : fmtEnergy(p.energy!)),
      (l.energyReturned, (p) => p.energyReverse == null ? '—' : fmtEnergy(p.energyReverse!)),
      (l.energyReactive, (p) => v(p.energyReactive, 'kvarh', digits: 2)),
    ];
    // Pokazujemy tylko wiersze, dla których licznik podaje dane.
    final visible = rows.where((r) => phases.any((p) => r.$2(p) != '—')).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 28,
        columns: [
          const DataColumn(label: Text('')),
          for (final p in phases) DataColumn(label: Text(l.phaseLabel(p.number)), numeric: true),
        ],
        rows: [
          for (final r in visible)
            DataRow(cells: [
              DataCell(Text(r.$1)),
              for (final p in phases) DataCell(Text(r.$2(p))),
            ]),
        ],
      ),
    );
  }
}

class _CounterSummary extends StatelessWidget {
  const _CounterSummary({required this.device});
  final Device device;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = device;
    final cur = d.currency ?? '';
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        if (d.value != null) _Stat(l.meterReading, '${fmtNum(d.value!, digits: 3)} ${d.unit ?? ''}'),
        if (d.counterValue != null) _Stat(l.impulses, d.counterValue!.round().toString()),
        if (d.state['impulsesPerUnit'] is num) _Stat(l.impulsesPerUnit, '${d.state['impulsesPerUnit']}'),
        if (d.cost != null) _Stat(l.costLabel, '${fmtNum(d.cost!, digits: 2)} $cur'),
        if (d.pricePerUnit != null) _Stat(l.pricePerUnit, '${fmtNum(d.pricePerUnit!, digits: 2)} $cur'),
      ],
    );
  }
}

class _RawState extends StatelessWidget {
  const _RawState({required this.raw});
  final Map<String, Object?> raw;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in raw.entries)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(e.key),
            trailing: Text('${e.value}'),
          ),
      ],
    );
  }
}
