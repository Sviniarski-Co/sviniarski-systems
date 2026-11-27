import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/home_repository.dart';
import '../../data/hub_client.dart';
import '../../domain/charts.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import 'device_controls.dart';

/// Wszystkie wykresy urządzenia — dane z serwisu analityki (FastAPI) przez Hub.
class DeviceCharts extends ConsumerStatefulWidget {
  const DeviceCharts({super.key, required this.device, required this.card});
  final Device device;

  /// Karta sekcji z ekranu szczegółów (tytuł + treść).
  final Widget Function(String? title, Widget child) card;

  @override
  ConsumerState<DeviceCharts> createState() => _DeviceChartsState();
}

class _DeviceChartsState extends ConsumerState<DeviceCharts> {
  String _range = '24h';
  String _phaseMetric = 'power';

  /// Wybrany dzień (wyszukiwanie po dacie); null = do teraz.
  DateTime? _day;
  late Future<ChartsData> _future = _load();

  /// Zakres kończy się o północy po wybranym dniu (np. 24 h = cały ten dzień).
  Future<ChartsData> _load() => ref.read(homeRepositoryProvider).fetchCharts(
        widget.device.id,
        _range,
        end: _day == null ? null : DateTime(_day!.year, _day!.month, _day!.day + 1),
      );

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked == null) return;
    final today = DateUtils.isSameDay(picked, now);
    setState(() {
      _day = today ? null : picked;
      _future = _load();
    });
  }

  void _clearDay() => setState(() {
        _day = null;
        _future = _load();
      });

  void _setRange(String r) => setState(() {
        _range = r;
        _future = _load();
      });

  String get _mainKey => switch (widget.device.type) {
        DeviceType.energyMeter => 'power',
        DeviceType.thermometer => 'temperature',
        DeviceType.humidity => 'humidity',
        _ => 'value',
      };

  String _unit(String key) => switch (key) {
        'power' => 'W',
        'temperature' => '°C',
        'humidity' => '%',
        'voltage' => 'V',
        'current' => 'A',
        _ => widget.device.unit ?? '',
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final card = widget.card;

    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (r, label) in [('24h', l.range24h), ('7d', l.range7d), ('30d', l.range30d)])
          ChoiceChip(label: Text(label), selected: _range == r, onSelected: (_) => _setRange(r)),
        if (_day == null)
          ActionChip(avatar: const Icon(Icons.event, size: 18), label: Text(l.chartPickDate), onPressed: _pickDay)
        else
          InputChip(
            avatar: const Icon(Icons.event, size: 18),
            label: Text(l.chartUntil(DateFormat('d.MM.yyyy').format(_day!))),
            onPressed: _pickDay,
            onDeleted: _clearDay,
            deleteButtonTooltipMessage: l.chartBackToNow,
          ),
      ],
    );

    return FutureBuilder<ChartsData>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return card(l.historyTitle, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            chips,
            const SizedBox(height: 220, child: Center(child: CircularProgressIndicator())),
          ]));
        }
        if (snap.hasError) {
          final unavailable = snap.error is HubException &&
              {'analytics_unavailable', 'analytics_not_configured'}.contains((snap.error as HubException).code);
          return card(l.historyTitle, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            chips,
            const SizedBox(height: 16),
            Text(unavailable ? l.analyticsUnavailable : l.genericError, style: TextStyle(color: scheme.error)),
          ]));
        }
        final data = snap.data!;
        final main = data.series[_mainKey] ?? const <SeriesPoint>[];
        final unit = _unit(_mainKey);
        final st = data.stats[_mainKey];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.forecast != null && _day == null) card(l.forecastTitle, _ForecastView(f: data.forecast!, currency: data.currency)),
            card(
              l.historyTitle,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  chips,
                  const SizedBox(height: 16),
                  if (main.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(l.noHistory, textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
                    )
                  else ...[
                    Wrap(spacing: 16, runSpacing: 12, children: [
                      if (data.used != null)
                        _Stat(l.usedInRange, widget.device.type == DeviceType.energyMeter
                            ? fmtEnergy(data.used!)
                            : '${fmtNum(data.used!, digits: 2)} ${widget.device.unit ?? ''}'),
                      if (st?['avg'] != null) _Stat(l.averageLabel, '${fmtNum(st!['avg']!)} $unit'),
                      if (st?['min'] != null) _Stat(l.minLabel, '${fmtNum(st!['min']!)} $unit'),
                      if (st?['max'] != null) _Stat(l.maxLabel, '${fmtNum(st!['max']!)} $unit'),
                    ]),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 280,
                      child: TimeLineChart(
                        lines: [(main, scheme.primary, null)],
                        unit: unit,
                        range: _range,
                        anomalies: data.anomalies,
                      ),
                    ),
                    if (widget.device.type == DeviceType.thermometer && (data.series['humidity']?.isNotEmpty ?? false)) ...[
                      const SizedBox(height: 24),
                      Text(l.humidityChart, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 200,
                        child: TimeLineChart(lines: [(data.series['humidity']!, scheme.tertiary, null)], unit: '%', range: _range),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            if (data.anomalies.isNotEmpty || widget.device.type == DeviceType.energyMeter)
              card(l.anomaliesTitle, _AnomaliesList(items: data.anomalies)),
            if (data.phases.isNotEmpty)
              card(
                l.phasesChart,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(spacing: 8, children: [
                      for (final (m, label) in [('power', l.powerLabel), ('voltage', l.voltageLabel), ('current', l.currentLabel)])
                        ChoiceChip(label: Text(label), selected: _phaseMetric == m, onSelected: (_) => setState(() => _phaseMetric = m)),
                    ]),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 260,
                      child: TimeLineChart(
                        lines: [
                          for (final (i, color) in [(1, const Color(0xFFC17A4B)), (2, const Color(0xFF3D7DD8)), (3, const Color(0xFF2E9E5B))])
                            if (data.phases['$_phaseMetric$i']?.isNotEmpty ?? false)
                              (data.phases['$_phaseMetric$i']!, color, l.phaseLabel(i)),
                        ],
                        unit: _unit(_phaseMetric),
                        range: _range,
                        area: false,
                      ),
                    ),
                  ],
                ),
              ),
            if (data.daily.length >= 2)
              card(
                widget.device.type == DeviceType.energyMeter ? l.dailyUsage : l.dailyCounter,
                SizedBox(
                  height: 200,
                  child: _DailyBars(
                    days: data.daily,
                    unit: widget.device.type == DeviceType.energyMeter ? 'kWh' : (widget.device.unit ?? ''),
                    currency: data.currency,
                  ),
                ),
              ),
            if (data.dailyRange.isNotEmpty)
              card(l.dailyTemperature, SizedBox(height: 200, child: _DailyRangeBars(days: data.dailyRange, unit: unit))),
            if (data.profile != null)
              card(l.profileTitle, SizedBox(height: 230, child: _ProfileBars(profile: data.profile!))),
          ],
        );
      },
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
    return SizedBox(
      width: 160,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

class _ForecastView extends StatelessWidget {
  const _ForecastView({required this.f, required this.currency});
  final ForecastData f;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    String money(double? v) => v == null ? '' : ' · ${fmtNum(v, digits: 2)} ${currency ?? ''}';

    Widget period(String title, ForecastPeriod p) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: text.titleSmall),
              const SizedBox(height: 6),
              Text(p.forecast == null ? '—' : fmtEnergy(p.forecast!), style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              Text('${l.forecastLabel}${money(p.cost)}', style: text.bodySmall),
              const SizedBox(height: 6),
              if (p.soFar != null) Text('${l.soFarLabel}: ${fmtEnergy(p.soFar!)}', style: text.bodyMedium),
            ]),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [period(l.todayLabel, f.today), const SizedBox(width: 12), period(l.monthLabel, f.month)]),
        if (f.confidence != 'high' || f.partialHistory) ...[
          const SizedBox(height: 10),
          Text(
            [
              if (f.confidence == 'low') l.confidenceLow else if (f.confidence == 'medium') l.confidenceMedium,
              if (f.partialHistory) l.partialHistoryNote,
            ].join(' '),
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _AnomaliesList extends StatelessWidget {
  const _AnomaliesList({required this.items});
  final List<Anomaly> items;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Text(l.noAnomalies, style: TextStyle(color: scheme.onSurfaceVariant));
    }
    final fmt = DateFormat('d.MM HH:mm');
    return Column(
      children: [
        for (final a in items.reversed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.warning_amber_rounded, color: scheme.error),
            title: Text('${fmt.format(a.start)} – ${DateFormat.Hm().format(a.end)}'),
            subtitle: Text(l.anomalyDetail(
              a.peak == null ? '—' : fmtPower(a.peak!),
              a.expected == null ? '—' : fmtPower(a.expected!),
            )),
          ),
      ],
    );
  }
}

/// Wykres liniowy w czasie: jedna lub kilka serii, opcjonalnie z anomaliami.
/// Można go przybliżać (przyciski, Ctrl + kółko myszy), przesuwać i wrócić do całości.
class TimeLineChart extends StatefulWidget {
  const TimeLineChart({
    super.key,
    required this.lines,
    required this.unit,
    required this.range,
    this.anomalies = const [],
    this.area = true,
  });

  /// (punkty, kolor, etykieta legendy)
  final List<(List<SeriesPoint>, Color, String?)> lines;
  final String unit;
  final String range;
  final List<Anomaly> anomalies;
  final bool area;

  @override
  State<TimeLineChart> createState() => _TimeLineChartState();
}

class _TimeLineChartState extends State<TimeLineChart> {
  /// Widoczne okno w godzinach od początku danych; null = całość.
  double? _lo;
  double? _hi;

  @override
  void didUpdateWidget(TimeLineChart old) {
    super.didUpdateWidget(old);
    // Nowe dane (inny zakres / dzień) → widok od nowa.
    if (!identical(old.lines.firstOrNull?.$1, widget.lines.firstOrNull?.$1) || old.range != widget.range) {
      _lo = null;
      _hi = null;
    }
  }

  static double _minWidth(double maxX) => math.max(0.5, maxX / 48);

  void _setWindow(double lo, double hi, double maxX) {
    final width = (hi - lo).clamp(_minWidth(maxX), maxX);
    final start = lo.clamp(0.0, maxX - width);
    final full = width >= maxX - 1e-9;
    setState(() {
      _lo = full ? null : start;
      _hi = full ? null : start + width;
    });
  }

  void _zoom(double factor, double maxX, {double? at}) {
    final lo = _lo ?? 0, hi = _hi ?? maxX;
    final center = at ?? (lo + hi) / 2;
    final ratio = hi - lo == 0 ? 0.5 : (center - lo) / (hi - lo);
    final width = (hi - lo) * factor;
    final start = center - width * ratio;
    _setWindow(start, start + width, maxX);
  }

  void _pan(double direction, double maxX) {
    final lo = _lo ?? 0, hi = _hi ?? maxX;
    final shift = (hi - lo) * 0.5 * direction;
    _setWindow(lo + shift, hi + shift, maxX);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final lines = widget.lines;
    final unit = widget.unit;
    final range = widget.range;
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final all = [for (final l in lines) ...l.$1];
    if (all.isEmpty) return const SizedBox.shrink();
    final t0 = all.map((p) => p.t.millisecondsSinceEpoch).reduce(math.min).toDouble();
    double x(DateTime t) => (t.millisecondsSinceEpoch - t0) / 3_600_000;
    final maxX = math.max(1.0, all.map((p) => x(p.t)).reduce(math.max));
    final zoomed = _lo != null && _hi != null;
    final lo = zoomed ? _lo! : 0.0;
    final hi = zoomed ? math.min(_hi!, maxX) : maxX;
    final width = hi - lo;
    final interval = math.max(width <= 6 ? 0.5 : 1.0, (width / 5).roundToDouble());
    final fmt = range == '24h' ? DateFormat.Hm() : (width <= 30 ? DateFormat('d.MM HH:mm') : DateFormat('d.MM'));
    String axis(double v) => unit == 'W' && v.abs() >= 1000 ? '${fmtNum(v / 1000)}k' : (v.abs() < 10 ? fmtNum(v) : v.round().toString());
    // Odstęp między przedziałami (w godzinach). Dłuższa przerwa = brak danych
    // (np. Hub nie działał): linia się urywa, zamiast rysować fałszywą krzywą.
    final step = switch (range) { '7d' => 2.0, '30d' => 6.0, _ => 0.25 };
    List<FlSpot> spotsOf(List<SeriesPoint> pts) {
      final out = <FlSpot>[];
      double? prev;
      for (final p in pts) {
        if (p.avg == null) continue;
        final px = x(p.t);
        if (prev != null && px - prev > step * 1.5) out.add(FlSpot.nullSpot);
        out.add(FlSpot(px, p.avg!));
        prev = px;
      }
      return out;
    }

    // Po przybliżeniu oś Y dopasowana do widocznych punktów.
    double? minY, maxY;
    if (zoomed) {
      final visible = [
        for (final p in all)
          if (p.avg != null && x(p.t) >= lo - step && x(p.t) <= hi + step) p.avg!,
      ];
      if (visible.isNotEmpty) {
        final a = visible.reduce(math.min), b = visible.reduce(math.max);
        final pad = math.max((b - a) * 0.08, b.abs() * 0.02 + 0.1);
        minY = a >= 0 ? math.max(0, a - pad) : a - pad;
        maxY = b + pad;
      }
    }

    // Pojedynczy punkt między przerwami nie ma linii — pokazujemy go kropką.
    bool isolated(FlSpot spot, LineChartBarData bar) {
      final i = bar.spots.indexOf(spot);
      bool gap(int j) => j < 0 || j >= bar.spots.length || bar.spots[j].isNull();
      return gap(i - 1) && gap(i + 1);
    }

    Widget button(IconData icon, String tooltip, VoidCallback? onPressed) => IconButton(
          icon: Icon(icon, size: 20),
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          onPressed: onPressed,
        );

    final canZoomIn = width > _minWidth(maxX) + 1e-9;
    final toolbar = Row(
      children: [
        Expanded(
          child: Wrap(spacing: 14, children: [
            for (final l in lines.where((l) => l.$3 != null))
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 12, height: 3, color: l.$2),
                const SizedBox(width: 6),
                Text(l.$3!, style: small),
              ]),
          ]),
        ),
        button(Icons.chevron_left, loc.chartPanLeft, zoomed && lo > 1e-9 ? () => _pan(-1, maxX) : null),
        button(Icons.chevron_right, loc.chartPanRight, zoomed && hi < maxX - 1e-9 ? () => _pan(1, maxX) : null),
        button(Icons.zoom_out, loc.chartZoomOut, zoomed ? () => _zoom(2, maxX) : null),
        button(Icons.zoom_in, loc.chartZoomIn, canZoomIn ? () => _zoom(0.5, maxX) : null),
        button(Icons.fit_screen_outlined, loc.chartZoomReset, zoomed ? () => _setWindow(0, maxX, maxX) : null),
      ],
    );

    return Column(
      children: [
        toolbar,
        const SizedBox(height: 4),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => Listener(
              // Ctrl (⌘) + kółko myszy: przybliżanie w miejscu kursora.
              onPointerSignal: (event) {
                if (event is! PointerScrollEvent) return;
                final keys = HardwareKeyboard.instance;
                if (!keys.isControlPressed && !keys.isMetaPressed) return;
                GestureBinding.instance.pointerSignalResolver.register(event, (e) {
                  const left = 46.0; // miejsce na opisy osi Y
                  final frac = ((event.localPosition.dx - left) / math.max(1, box.maxWidth - left)).clamp(0.0, 1.0);
                  _zoom((e as PointerScrollEvent).scrollDelta.dy > 0 ? 1.4 : 1 / 1.4, maxX, at: lo + width * frac);
                });
              },
              child: LineChart(
                LineChartData(
                  minX: lo,
                  maxX: hi,
                  minY: minY,
                  maxY: maxY,
                  clipData: const FlClipData.all(),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  rangeAnnotations: RangeAnnotations(verticalRangeAnnotations: [
                    for (final a in widget.anomalies)
                      if (x(a.end) >= lo && x(a.start) <= hi)
                        VerticalRangeAnnotation(
                          x1: math.max(lo, x(a.start) - 0.1),
                          x2: math.min(hi, x(a.end) + 0.1),
                          color: scheme.error.withValues(alpha: 0.18),
                        ),
                  ]),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 46,
                        getTitlesWidget: (v, meta) {
                          // Brzegi osi poza siatką nachodzą na sąsiednią etykietę.
                          if (_offGrid(v, meta)) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(axis(v), style: small, textAlign: TextAlign.right),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: interval,
                        reservedSize: 28,
                        getTitlesWidget: (v, meta) {
                          if (_offGrid(v, meta)) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(fmt.format(DateTime.fromMillisecondsSinceEpoch((t0 + v * 3_600_000).round())), style: small),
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
                    for (final (pts, color, _) in lines)
                      LineChartBarData(
                        spots: spotsOf(pts),
                        isCurved: true,
                        preventCurveOverShooting: true,
                        color: color,
                        barWidth: 2.5,
                        dotData: FlDotData(checkToShowDot: isolated),
                        belowBarData: BarAreaData(show: widget.area, color: color.withValues(alpha: 0.14)),
                      ),
                  ],
                ),
                duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 250),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Etykieta na brzegu osi (min/max), która nie leży na siatce co `interval`.
bool _offGrid(double v, TitleMeta meta) {
  if (v != meta.min && v != meta.max) return false;
  final i = meta.appliedInterval;
  final r = (v / i) - (v / i).roundToDouble();
  return r.abs() > 0.01;
}

AxisTitles _bottomLabels(List<String> labels, TextStyle? style, {int every = 1}) => AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 24,
        getTitlesWidget: (v, meta) {
          final i = v.toInt();
          if (i < 0 || i >= labels.length || i % every != 0) return const SizedBox.shrink();
          return Padding(padding: const EdgeInsets.only(top: 6), child: Text(labels[i], style: style));
        },
      ),
    );

AxisTitles _leftLabels(TextStyle? style) => AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 40,
        getTitlesWidget: (v, meta) => Text(v.abs() >= 1000 ? '${fmtNum(v / 1000)}k' : v.round().toString(), style: style),
      ),
    );

class _DailyBars extends StatelessWidget {
  const _DailyBars({required this.days, required this.unit, required this.currency});
  final List<DailyValue> days;
  final String unit;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final labels = [for (final d in days) DateFormat('d.MM').format(d.date)];
    return BarChart(
      BarChartData(
        gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: _leftLabels(small),
          bottomTitles: _bottomLabels(labels, small, every: math.max(1, (days.length / 8).ceil())),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, _) {
              final d = days[group.x];
              final cost = d.cost == null ? '' : '\n${fmtNum(d.cost!, digits: 2)} ${currency ?? ''}';
              return BarTooltipItem(
                '${labels[group.x]}\n${fmtNum(rod.toY, digits: 2)} $unit$cost',
                TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: days[i].value ?? 0,
                // Dzisiejszy dzień trwa — jaśniejszy słupek.
                color: days[i].partial ? scheme.primary.withValues(alpha: 0.45) : scheme.primary,
                width: days.length > 15 ? 8 : 16,
                borderRadius: BorderRadius.circular(4),
              ),
            ]),
        ],
      ),
    );
  }
}

class _DailyRangeBars extends StatelessWidget {
  const _DailyRangeBars({required this.days, required this.unit});
  final List<DailyRange> days;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final labels = [for (final d in days) DateFormat('d.MM').format(d.date)];
    final lo = days.map((d) => d.min ?? 0).reduce(math.min);
    final hi = days.map((d) => d.max ?? 0).reduce(math.max);
    return BarChart(
      BarChartData(
        minY: (lo - 2).floorToDouble(),
        maxY: (hi + 2).ceilToDouble(),
        gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: _leftLabels(small),
          bottomTitles: _bottomLabels(labels, small, every: math.max(1, (days.length / 8).ceil())),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, _) {
              final d = days[group.x];
              return BarTooltipItem(
                '${labels[group.x]}\n${fmtNum(d.min ?? 0)} … ${fmtNum(d.max ?? 0)} $unit',
                TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                fromY: days[i].min ?? 0,
                toY: days[i].max ?? 0,
                gradient: const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xFF3D7DD8), Color(0xFFC17A4B)],
                ),
                width: days.length > 15 ? 8 : 14,
                borderRadius: BorderRadius.circular(6),
              ),
            ]),
        ],
      ),
    );
  }
}

class _ProfileBars extends StatelessWidget {
  const _ProfileBars({required this.profile});
  final Map<String, List<double?>> profile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final weekday = profile['weekday'] ?? const [];
    final weekend = profile['weekend'] ?? const [];
    const weekendColor = Color(0xFF3D7DD8);

    return Column(
      children: [
        Wrap(spacing: 14, children: [
          for (final (label, color) in [(l.weekdays, scheme.primary), (l.weekend, weekendColor)])
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 6),
              Text(label, style: small),
            ]),
        ]),
        const SizedBox(height: 10),
        Expanded(
          child: BarChart(
            BarChartData(
              gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: _leftLabels(small),
                bottomTitles: _bottomLabels([for (var h = 0; h < 24; h++) '$h'], small, every: 3),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, rodIndex, rod, _) => BarTooltipItem(
                    '${group.x}:00–${group.x + 1}:00\n${rodIndex == 0 ? l.weekdays : l.weekend}: ${fmtPower(rod.toY)}',
                    TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              barGroups: [
                for (var h = 0; h < 24; h++)
                  BarChartGroupData(x: h, barsSpace: 1, barRods: [
                    BarChartRodData(toY: h < weekday.length ? (weekday[h] ?? 0) : 0, color: scheme.primary, width: 5),
                    BarChartRodData(toY: h < weekend.length ? (weekend[h] ?? 0) : 0, color: weekendColor, width: 5),
                  ]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
