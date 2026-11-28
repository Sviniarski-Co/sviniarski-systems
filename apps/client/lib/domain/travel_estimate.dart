import 'activity.dart';

/// Czasy pełnego otwarcia i zamknięcia urządzenia oraz ich źródło.
class TravelTimes {
  const TravelTimes(this.opening, this.closing, this.source, {this.samples = 0});
  final Duration opening;
  final Duration closing;
  final TravelSource source;

  /// Liczba zmierzonych przejazdów (dla [TravelSource.learned]).
  final int samples;
}

enum TravelSource {
  /// Ustawione ręcznie w szczegółach urządzenia.
  manual,

  /// Z konfiguracji systemu (np. czasy rolety w Supli).
  system,

  /// Zmierzone z historii: polecenie → czujnik zgłosił „zamknięte”.
  learned,

  /// Domyślne dla typu urządzenia.
  fallback,
}

/// Mierzy czas zamykania z historii: od polecenia wysłanego, gdy brama była
/// otwarta, do chwili, w której czujnik zgłosił „zamknięte”. Czujnik mówi
/// tylko „zamknięte / nie”, więc czas otwarcia przyjmujemy taki sam — napędy
/// bram i garaży jadą w obie strony z tą samą prędkością.
///
/// [events] — wpisy urządzenia i jego czujników (dowolna kolejność).
/// [pollLag] — średnie opóźnienie odczytu czujnika (Hub odpytuje co ~15 s,
/// więc „zamknięte” widzimy średnio pół okresu po fakcie).
/// Zwraca medianę ostatnich pomiarów albo null, gdy nie ma ich wcale.
({Duration closing, int samples})? learnClosingTime(
  Iterable<ActivityEvent> events, {
  required Set<String> commandDeviceIds,
  Duration pollLag = const Duration(milliseconds: 7500),
  int maxSamples = 9,
}) {
  final list = [...events]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  bool? closed;
  DateTime? openedAt; // chwila zgłoszenia „otwarte”
  DateTime? lastCommand; // ostatnie polecenie od chwili otwarcia
  DateTime? lastClosedReport; // ten sam stan z dwóch kanałów = jeden wpis
  final samples = <int>[];

  for (final e in list) {
    if (e.kind == 'command' && commandDeviceIds.contains(e.deviceId)) {
      if (closed == false) lastCommand = e.createdAt;
      continue;
    }
    if (e.kind != 'state_changed' || e.str('key') != 'closed') continue;
    final value = e.payload['value'] == true;
    if (value) {
      if (lastClosedReport != null && e.createdAt.difference(lastClosedReport).abs() < const Duration(seconds: 20)) {
        continue;
      }
      lastClosedReport = e.createdAt;
      if (closed == false && lastCommand != null && openedAt != null && lastCommand.isAfter(openedAt)) {
        final ms = e.createdAt.difference(lastCommand).inMilliseconds - pollLag.inMilliseconds;
        // Rozsądne granice: krótsze to raczej zatrzymanie, dłuższe — ktoś czekał.
        if (ms >= 3000 && ms <= 120000) samples.add(ms);
      }
      closed = true;
      lastCommand = null;
    } else {
      if (closed != false) openedAt = e.createdAt;
      closed = false;
    }
  }
  if (samples.isEmpty) return null;
  final recent = samples.length > maxSamples ? samples.sublist(samples.length - maxSamples) : samples;
  final sorted = [...recent]..sort();
  final mid = sorted.length ~/ 2;
  final median = sorted.length.isOdd ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) ~/ 2;
  return (closing: Duration(milliseconds: median), samples: recent.length);
}
