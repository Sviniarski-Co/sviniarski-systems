import 'package:flutter/foundation.dart';

/// Dane do wykresów z serwisu analityki (FastAPI) — jedno wywołanie na ekran.

double? _d(Object? v) => (v as num?)?.toDouble();

@immutable
class SeriesPoint {
  const SeriesPoint({required this.t, this.avg, this.min, this.max, this.last});
  final DateTime t;
  final double? avg;
  final double? min;
  final double? max;
  final double? last;

  factory SeriesPoint.fromJson(Map<String, dynamic> j) => SeriesPoint(
        t: DateTime.parse(j['t'] as String).toLocal(),
        avg: _d(j['avg']),
        min: _d(j['min']),
        max: _d(j['max']),
        last: _d(j['last']),
      );
}

@immutable
class DailyValue {
  const DailyValue({required this.date, this.value, this.cost, this.partial = false});
  final DateTime date;
  final double? value;
  final double? cost;

  /// Dzisiejszy dzień — jeszcze trwa.
  final bool partial;

  factory DailyValue.fromJson(Map<String, dynamic> j) => DailyValue(
        date: DateTime.parse(j['date'] as String),
        value: _d(j['value']),
        cost: _d(j['cost']),
        partial: j['partial'] == true,
      );
}

@immutable
class DailyRange {
  const DailyRange({required this.date, this.min, this.avg, this.max});
  final DateTime date;
  final double? min;
  final double? avg;
  final double? max;

  factory DailyRange.fromJson(Map<String, dynamic> j) => DailyRange(
        date: DateTime.parse(j['date'] as String),
        min: _d(j['min']),
        avg: _d(j['avg']),
        max: _d(j['max']),
      );
}

@immutable
class ForecastPeriod {
  const ForecastPeriod({this.soFar, this.forecast, this.cost});
  final double? soFar;
  final double? forecast;
  final double? cost;

  factory ForecastPeriod.fromJson(Map<String, dynamic>? j) =>
      ForecastPeriod(soFar: _d(j?['so_far']), forecast: _d(j?['forecast']), cost: _d(j?['cost']));
}

@immutable
class ForecastData {
  const ForecastData({
    required this.today,
    required this.month,
    this.partialHistory = false,
    this.confidence = 'low',
    this.historyDays,
  });
  final ForecastPeriod today;
  final ForecastPeriod month;
  final bool partialHistory;

  /// 'low' (< 7 dni historii), 'medium' (< 21), 'high'.
  final String confidence;
  final double? historyDays;

  factory ForecastData.fromJson(Map<String, dynamic> j) => ForecastData(
        today: ForecastPeriod.fromJson(j['today'] as Map<String, dynamic>?),
        month: ForecastPeriod.fromJson(j['month'] as Map<String, dynamic>?),
        partialHistory: (j['month'] as Map?)?['partial_history'] == true,
        confidence: j['confidence'] as String? ?? 'low',
        historyDays: _d(j['history_days']),
      );
}

@immutable
class Anomaly {
  const Anomaly({required this.start, required this.end, this.peak, this.expected});
  final DateTime start;
  final DateTime end;
  final double? peak;
  final double? expected;

  factory Anomaly.fromJson(Map<String, dynamic> j) => Anomaly(
        start: DateTime.parse(j['start'] as String).toLocal(),
        end: DateTime.parse(j['end'] as String).toLocal(),
        peak: _d(j['peak']),
        expected: _d(j['expected']),
      );
}

@immutable
class ChartsData {
  const ChartsData({
    required this.range,
    this.series = const {},
    this.phases = const {},
    this.stats = const {},
    this.used,
    this.daily = const [],
    this.dailyRange = const [],
    this.profile,
    this.forecast,
    this.anomalies = const [],
    this.currency,
  });

  final String range;
  final Map<String, List<SeriesPoint>> series;
  final Map<String, List<SeriesPoint>> phases;
  final Map<String, Map<String, double?>> stats;

  /// Zużycie w okresie (energia / licznik).
  final double? used;
  final List<DailyValue> daily;
  final List<DailyRange> dailyRange;

  /// Średnia moc w każdej godzinie doby: 'weekday' / 'weekend' → 24 wartości.
  final Map<String, List<double?>>? profile;
  final ForecastData? forecast;
  final List<Anomaly> anomalies;
  final String? currency;

  static Map<String, List<SeriesPoint>> _series(Object? v) => {
        for (final e in (v as Map? ?? const {}).entries)
          e.key as String: [
            for (final p in e.value as List) SeriesPoint.fromJson(Map<String, dynamic>.from(p as Map)),
          ],
      };

  factory ChartsData.fromJson(Map<String, dynamic> j) => ChartsData(
        range: j['range'] as String? ?? '24h',
        series: _series(j['series']),
        phases: _series(j['phases']),
        stats: {
          for (final e in (j['stats'] as Map? ?? const {}).entries)
            e.key as String: {
              for (final s in (e.value as Map).entries) s.key as String: _d(s.value),
            },
        },
        used: _d(j['used']),
        daily: [for (final d in (j['daily'] as List? ?? const [])) DailyValue.fromJson(Map<String, dynamic>.from(d as Map))],
        dailyRange: [
          for (final d in (j['daily_range'] as List? ?? const [])) DailyRange.fromJson(Map<String, dynamic>.from(d as Map)),
        ],
        profile: j['profile'] == null
            ? null
            : {
                for (final e in (j['profile'] as Map).entries)
                  e.key as String: [for (final v in e.value as List) _d(v)],
              },
        forecast: j['forecast'] == null ? null : ForecastData.fromJson(Map<String, dynamic>.from(j['forecast'] as Map)),
        anomalies: [
          for (final a in (j['anomalies'] as List? ?? const [])) Anomaly.fromJson(Map<String, dynamic>.from(a as Map)),
        ],
        currency: j['currency'] as String?,
      );
}
