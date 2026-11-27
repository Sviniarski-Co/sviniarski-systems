import 'package:flutter/foundation.dart';

/// Przewidywany ruch bramy / garażu / rolety między odczytami czujnika.
///
/// Czujniki (np. Supla) mówią tylko „zamknięta / otwarta” i odświeżają się
/// co kilkanaście sekund, więc pozycję w trakcie ruchu liczymy z czasu
/// przejazdu ([travel]). Cykl jednego przycisku, jak przekaźnik „Krok”:
/// w górę → stop → w dół → stop.
class Motion {
  Motion({required this.travel});

  /// Czas pełnego przejazdu (zamknięta → otwarta).
  Duration travel;

  double _open = 0; // 0 = zamknięta, 1 = otwarta
  int _dir = 0; // +1 otwiera, -1 zamyka, 0 stoi
  int _lastDir = 0;
  DateTime? _since;
  double? _target; // zatrzymanie na pozycji (roleta ustawiona na %)
  bool _known = false;
  Object? _lastSensor = _none;
  static const _none = Object();

  /// Czy pozycja jest znana (czujnik albo nasze polecenie).
  bool get known => _known;

  int get direction => _dir;

  /// Otwarcie 0–1 w chwili [now].
  double openAt(DateTime now) {
    if (_dir == 0 || _since == null) return _open;
    final ms = travel.inMilliseconds <= 0 ? 1 : travel.inMilliseconds;
    final lo = _dir < 0 && _target != null ? _target! : 0.0;
    final hi = _dir > 0 && _target != null ? _target! : 1.0;
    return (_open + _dir * now.difference(_since!).inMilliseconds / ms).clamp(lo, hi);
  }

  /// Dojechała do końca → stoi.
  void settle(DateTime now) {
    if (_dir == 0) return;
    final o = openAt(now);
    if (o <= 0 || o >= 1 || (_target != null && (o - _target!).abs() < 1e-6)) {
      _open = o;
      _dir = 0;
      _since = now;
    }
  }

  bool movingAt(DateTime now) {
    settle(now);
    return _dir != 0;
  }

  /// Kierunek po następnym naciśnięciu „Krok” (0 = stop).
  int nextStep(DateTime now) {
    settle(now);
    if (_dir != 0) return 0;
    if (!_known || _open <= 0.001) return 1;
    if (_open >= 0.999) return -1;
    return _lastDir == 0 ? 1 : -_lastDir;
  }

  /// Jedno naciśnięcie „Krok”.
  void step(DateTime now) => _go(nextStep(now), now);

  /// Jazda w zadanym kierunku (otwórz / zamknij) albo stop (0).
  void go(int dir, DateTime now) {
    settle(now);
    if (dir > 0 && _known && _open >= 0.999) return;
    if (dir < 0 && _known && _open <= 0.001) return;
    _go(dir, now);
  }

  /// Jazda do pozycji 0–1 (roleta ustawiona na %).
  void goTo(double target, DateTime now) {
    final cur = openAt(now);
    final t = target.clamp(0.0, 1.0);
    _go((t - cur).abs() < 0.005 ? 0 : (t > cur ? 1 : -1), now, target: t);
  }

  void _go(int dir, DateTime now, {double? target}) {
    _open = openAt(now);
    _target = target;
    _dir = dir;
    if (dir != 0) _lastDir = dir;
    _since = now;
    _known = true;
  }

  /// Odczyt czujnika bramy. Reagujemy na zmiany, bo odczyt bywa opóźniony
  /// względem naszego polecenia: pierwszy odczyt ustawia pozycję, zmiana na
  /// „zamknięta” kończy ruch, zmiana na „otwarta” bez naszego polecenia
  /// (pilot, przycisk) pokazuje otwieranie.
  void observeGate({required bool? closed, bool? partiallyClosed, required DateTime now}) {
    if (closed == null || identical(_lastSensor, closed) || _lastSensor == closed) return;
    final first = identical(_lastSensor, _none) || _lastSensor == null;
    _lastSensor = closed;
    if (first) {
      _open = closed ? 0 : (partiallyClosed == true ? 0.5 : 1);
      _dir = 0;
      _known = true;
      return;
    }
    if (closed) {
      _open = 0;
      _dir = 0;
      _since = now;
      _known = true;
    } else if (_dir == 0 && _open <= 0.001) {
      _go(1, now);
    }
  }

  /// Odczyt pozycji rolety (0–100 % otwarcia): nowa wartość = nowy punkt startu.
  void observePosition({required int? position, required DateTime now}) {
    if (position == null || _lastSensor == position) return;
    _lastSensor = position;
    _open = (position / 100).clamp(0.0, 1.0);
    _since = now;
    _known = true;
    if (_dir > 0 && _open >= 0.999 || _dir < 0 && _open <= 0.001) _dir = 0;
  }
}

/// Wspólne ruchy wszystkich kafelków i ekranów: polecenie wysłane ze
/// szczegółów animuje też kafelek na Pulpicie.
class MotionRegistry extends ChangeNotifier {
  final _motions = <String, Motion>{};

  Motion of(String deviceId, Duration travel) {
    final m = _motions.putIfAbsent(deviceId, () => Motion(travel: travel));
    m.travel = travel;
    return m;
  }

  void changed() => notifyListeners();
}
