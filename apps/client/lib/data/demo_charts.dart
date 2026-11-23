import 'dart:math';

import '../domain/charts.dart';
import '../domain/device.dart';

/// Dane wykresów w trybie offline (bez Huba i serwisu analityki).
/// Ten sam kształt co odpowiedź FastAPI, generowany lokalnie.
ChartsData demoCharts(Device d, String range, DateTime now) {
  final rnd = Random(d.id.hashCode);
  final (span, bucket, days) = switch (range) {
    '7d' => (const Duration(days: 7), 120, 7),
    '30d' => (const Duration(days: 30), 360, 30),
    _ => (const Duration(hours: 24), 15, 7),
  };
  final start = now.subtract(span);
  double gauss(double x, double mu, double s) => exp(-((x - mu) * (x - mu)) / (2 * s * s));
  double meterPower(DateTime t) {
    final h = t.hour + t.minute / 60;
    return 350 + 1500 * gauss(h, 19.5, 2.4) + 800 * gauss(h, 7.5, 1.4) + rnd.nextInt(200);
  }

  List<SeriesPoint> points(double Function(DateTime) f, {double spread = 0.2}) => [
        for (var t = start; t.isBefore(now); t = t.add(Duration(minutes: bucket)))
          () {
            final v = f(t);
            return SeriesPoint(t: t, avg: v, min: v * (1 - spread), max: v * (1 + spread), last: v);
          }(),
      ];

  switch (d.type) {
    case DeviceType.energyMeter:
      final power = points(meterPower, spread: 0.3);
      var energy = d.energy ?? 15000;
      final daily = <DailyValue>[
        for (var i = days - 1; i >= 0; i--)
          () {
            final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
            final v = i == 0 ? (now.hour + now.minute / 60) * 0.8 : 17 + rnd.nextDouble() * 6;
            return DailyValue(date: day, value: v, cost: v * (d.pricePerUnit ?? 1), partial: i == 0);
          }(),
      ];
      final used = power.fold<double>(0, (a, p) => a + (p.avg ?? 0) * bucket / 60 / 1000);
      energy -= used;
      final profile = [for (var h = 0; h < 24; h++) 350 + 1500 * gauss(h + 0.5, 19.5, 2.4) + 800 * gauss(h + 0.5, 7.5, 1.4)];
      final spikeAt = now.subtract(const Duration(hours: 9));
      return ChartsData(
        range: range,
        series: {
          'power': power,
          'energy': [
            for (final p in power)
              () {
                energy += (p.avg ?? 0) * bucket / 60 / 1000;
                return SeriesPoint(t: p.t, avg: energy, min: energy, max: energy, last: energy);
              }(),
          ],
        },
        phases: {
          for (final (i, share) in [(1, 0.45), (2, 0.3), (3, 0.25)]) ...{
            'power$i': [for (final p in power) SeriesPoint(t: p.t, avg: (p.avg ?? 0) * share)],
            'voltage$i': [for (final p in power) SeriesPoint(t: p.t, avg: 230 + (rnd.nextDouble() - 0.5) * 4)],
            'current$i': [for (final p in power) SeriesPoint(t: p.t, avg: (p.avg ?? 0) * share / 230)],
          },
        },
        stats: {
          'power': {
            'avg': power.map((p) => p.avg!).reduce((a, b) => a + b) / power.length,
            'min': power.map((p) => p.min!).reduce(min),
            'max': power.map((p) => p.max!).reduce(max),
          },
        },
        used: used,
        daily: daily,
        profile: {'weekday': profile, 'weekend': [for (final v in profile) v * 1.15]},
        forecast: ForecastData(
          today: ForecastPeriod(soFar: daily.last.value, forecast: 19.4, cost: 19.4 * (d.pricePerUnit ?? 1)),
          month: ForecastPeriod(soFar: 410, forecast: 602, cost: 602 * (d.pricePerUnit ?? 1)),
          confidence: 'medium',
          historyDays: 14,
        ),
        anomalies: [
          Anomaly(start: spikeAt, end: spikeAt.add(const Duration(minutes: 35)), peak: 4120, expected: 520),
        ],
        currency: d.currency,
      );
    case DeviceType.thermometer:
    case DeviceType.humidity:
      double temp(DateTime t) => 4 + 5 * sin(((t.hour - 9) / 24) * 2 * pi) + rnd.nextDouble();
      return ChartsData(
        range: range,
        series: {
          'temperature': points(temp, spread: 0.05),
          'humidity': points((t) => 80 - 10 * sin(((t.hour - 9) / 24) * 2 * pi), spread: 0.02),
        },
        dailyRange: [
          for (var i = days - 1; i >= 0; i--)
            DailyRange(
              date: DateTime(now.year, now.month, now.day).subtract(Duration(days: i)),
              min: -1 + rnd.nextDouble() * 2,
              avg: 4 + rnd.nextDouble(),
              max: 9 + rnd.nextDouble() * 2,
            ),
        ],
      );
    default:
      return ChartsData(range: range);
  }
}
