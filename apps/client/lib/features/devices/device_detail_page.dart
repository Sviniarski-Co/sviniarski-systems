import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../data/home_repository.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/page_scaffold.dart';
import 'device_controls.dart';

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
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.commandFailed)));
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
        if (d.type.hasHistory) card(l.historyTitle, _HistorySection(device: d)),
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

enum _Range {
  day(Duration(hours: 24), 15),
  week(Duration(days: 7), 120),
  month(Duration(days: 30), 360);

  const _Range(this.span, this.bucketMinutes);
  final Duration span;
  final int bucketMinutes;
}

class _HistorySection extends ConsumerStatefulWidget {
  const _HistorySection({required this.device});
  final Device device;

  @override
  ConsumerState<_HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends ConsumerState<_HistorySection> {
  _Range _range = _Range.day;
  late Future<(List<HistoryPoint>, List<HistoryPoint>)> _future = _load();

  Future<(List<HistoryPoint>, List<HistoryPoint>)> _load() async {
    final repo = ref.read(homeRepositoryProvider);
    final to = DateTime.now();
    final from = to.subtract(_range.span);
    final points = await repo.fetchHistory(widget.device.id, from: from, to: to, bucketMinutes: _range.bucketMinutes);
    // Zużycie dzienne: różnica licznika energii dzień do dnia.
    var daily = const <HistoryPoint>[];
    if (widget.device.type == DeviceType.energyMeter && _range != _Range.day) {
      final start = DateTime(from.year, from.month, from.day).subtract(const Duration(days: 1));
      daily = (await repo.fetchHistory(widget.device.id, from: start, to: to, bucketMinutes: 1440))
          .where((p) => p.key == 'energy')
          .toList();
    }
    return (points, daily);
  }

  void _setRange(_Range r) => setState(() {
        _range = r;
        _future = _load();
      });

  String get _mainKey => switch (widget.device.type) {
        DeviceType.energyMeter => 'power',
        DeviceType.thermometer => widget.device.temperature != null ? 'temperature' : 'humidity',
        DeviceType.humidity => 'humidity',
        _ => 'value',
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final (r, label) in [(_Range.day, l.range24h), (_Range.week, l.range7d), (_Range.month, l.range30d)])
              ChoiceChip(label: Text(label), selected: _range == r, onSelected: (_) => _setRange(r)),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
            }
            if (snap.hasError) {
              return Text(l.genericError, style: TextStyle(color: scheme.error));
            }
            final (points, daily) = snap.data!;
            final main = points.where((p) => p.key == _mainKey).toList();
            if (main.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(l.noHistory, textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
              );
            }
            final unit = switch (_mainKey) {
              'power' => 'W',
              'temperature' => '°C',
              'humidity' => '%',
              _ => widget.device.unit ?? '',
            };
            final avg = main.map((p) => p.avg).reduce((a, b) => a + b) / main.length;
            final max = main.map((p) => p.max).reduce(math.max);
            final min = main.map((p) => p.min).reduce(math.min);
            final energyPts = points.where((p) => p.key == 'energy').toList();
            final used = energyPts.length >= 2 ? energyPts.last.last - energyPts.first.last : null;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    if (used != null) _Stat(l.usedInRange, fmtEnergy(used)),
                    _Stat(l.averageLabel, '${fmtNum(avg)} $unit'),
                    _Stat(l.minLabel, '${fmtNum(min)} $unit'),
                    _Stat(l.maxLabel, '${fmtNum(max)} $unit'),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(height: 240, child: _LineChart(points: main, unit: unit, range: _range)),
                if (daily.length >= 2) ...[
                  const SizedBox(height: 28),
                  Text(l.dailyUsage, style: text.titleMedium),
                  const SizedBox(height: 12),
                  SizedBox(height: 200, child: _DailyBars(energy: daily)),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LineChart extends StatelessWidget {
  const _LineChart({required this.points, required this.unit, required this.range});
  final List<HistoryPoint> points;
  final String unit;
  final _Range range;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final t0 = points.first.time.millisecondsSinceEpoch.toDouble();
    double x(DateTime t) => (t.millisecondsSinceEpoch - t0) / 3_600_000; // godziny
    final fmt = range == _Range.day ? DateFormat.Hm() : DateFormat('d.MM');
    final spanHours = x(points.last.time);
    final interval = math.max(1.0, (spanHours / 5).roundToDouble());

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: spanHours <= 0 ? 1 : spanHours,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 52,
              getTitlesWidget: (v, meta) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(unit == 'W' && v.abs() >= 1000 ? '${fmtNum(v / 1000)}k' : v.round().toString(),
                    style: small, textAlign: TextAlign.right),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: interval,
              reservedSize: 28,
              getTitlesWidget: (v, meta) {
                // Ostatnia etykieta osi nachodzi na poprzednią – pomijamy ją.
                if (v == meta.max && v % interval > interval * 0.01) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    fmt.format(DateTime.fromMillisecondsSinceEpoch((t0 + v * 3_600_000).round())),
                    style: small,
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${fmtNum(s.y)} $unit\n${DateFormat('d.MM HH:mm').format(DateTime.fromMillisecondsSinceEpoch((t0 + s.x * 3_600_000).round()))}',
                  TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (final p in points) FlSpot(x(p.time), p.avg)],
            isCurved: true,
            preventCurveOverShooting: true,
            color: scheme.primary,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: scheme.primary.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
      duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 250),
    );
  }
}

class _DailyBars extends StatelessWidget {
  const _DailyBars({required this.energy});

  /// Stan licznika energii na koniec każdego dnia.
  final List<HistoryPoint> energy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final days = <(DateTime, double)>[
      for (var i = 1; i < energy.length; i++) (energy[i].time, math.max(0, energy[i].last - energy[i - 1].last)),
    ];
    final step = math.max(1, (days.length / 8).ceil());

    return BarChart(
      BarChartData(
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (v, meta) => Text(v.round().toString(), style: small),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= days.length || i % step != 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(DateFormat('d.MM').format(days[i].$1), style: small),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, _) => BarTooltipItem(
              '${DateFormat('d.MM').format(days[group.x].$1)}\n${fmtEnergy(rod.toY)}',
              TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: days[i].$2,
                color: scheme.primary,
                width: days.length > 15 ? 8 : 16,
                borderRadius: BorderRadius.circular(4),
              ),
            ]),
        ],
      ),
    );
  }
}
