import 'package:flutter/foundation.dart';

/// Przewidywany ruch bramy / garażu / rolety między odczytami czujnika.
///
/// Czujniki (np. Supla) mówią tylko „zamknięta / otwarta” i odświeżają się
/// co kilkanaście sekund, więc pozycję w trakcie ruchu liczymy z czasu
/// przejazdu ([travel]). Cykl jednego przycisku, jak przekaźnik „Krok”:
/// w górę → stop → w dół → stop.
class Motion {
  Motion({required this.travel, Duration? closing}) : closing = closing ?? travel;

  /// Czas pełnego otwarcia (zamknięta → otwarta).
  Duration travel;

  /// Czas pełnego zamknięcia (otwarta → zamknięta).
  Duration closing;

  /// Stan ruchu do odtworzenia, gdy polecenie nie doszło ([restore]).
  ({double open, int dir, int lastDir, DateTime? since, double? target, bool known}) snapshot() =>
      (open: _open, dir: _dir, lastDir: _lastDir, since: _since, target: _target, known: _known);

  void restore(({double open, int dir, int lastDir, DateTime? since, double? target, bool known}) s) {
    _open = s.open;
    _dir = s.dir;
    _lastDir = s.lastDir;
    _since = s.since;
    _target = s.target;
    _known = s.known;
  }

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

  /// Pozycja, na której ruch ma się zatrzymać (roleta ustawiona na %).
  double? get target => _target;

  /// Ruch, który pokazała inna aplikacja (to samo konto na innym urządzeniu
  /// albo inny domownik): od pozycji [from] w kierunku [dir] od chwili
  /// [since]. Dzięki temu wszystkie otwarte aplikacje pokazują ten sam
  /// procent otwarcia, a zatrzymanie zatrzymuje kafelek wszędzie.
  void follow({required int dir, required double from, double? target, required DateTime since, required DateTime now}) {
    _open = from.clamp(0.0, 1.0);
    _dir = dir.sign;
    if (_dir != 0) _lastDir = _dir;
    _target = target?.clamp(0.0, 1.0);
    _since = since.isAfter(now) ? now : since;
    _known = true;
    settle(now);
  }

  /// Otwarcie 0–1 w chwili [now].
  double openAt(DateTime now) {
    if (_dir == 0 || _since == null) return _open;
    final full = (_dir < 0 ? closing : travel).inMilliseconds;
    final ms = full <= 0 ? 1 : full;
    final lo = _dir < 0 && _target != null ? _target! : 0.0;
    final hi = _dir > 0 && _target != null ? _target! : 1.0;
    return (_open + _dir * now.difference(_since!).inMilliseconds / ms).clamp(lo, hi);
  }

  /// Dojechała do końca → stoi.
  void settle(DateTime now) {
    if (_dir == 0) return;
    final o = openAt(now);
    // Tylko koniec w kierunku jazdy: brama zamknięta, która dopiero rusza
    // w górę (0 %), jeszcze jedzie.
    if ((_dir < 0 && o <= 0) || (_dir > 0 && o >= 1) || (_target != null && (o - _target!).abs() < 1e-6)) {
      _open = o;
      _dir = 0;
      _since = now;
    }
  }

  /// Utrwala pozycję z chwili [now] jako nowy punkt startu ruchu.
  void rebase(DateTime now) {
    if (_dir == 0 || _since == null) return;
    _open = openAt(now);
    _since = now;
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

  Motion of(String deviceId, Duration travel, [Duration? closing]) {
    final m = _motions.putIfAbsent(deviceId, () => Motion(travel: travel, closing: closing));
    // Zmiana czasu w trakcie ruchu nie może przeskoczyć pozycji: najpierw
    // utrwalamy bieżącą pozycję, potem liczymy dalej z nowym czasem.
    if (m.travel != travel || m.closing != (closing ?? travel)) {
      m.rebase(DateTime.now());
      m.travel = travel;
      m.closing = closing ?? travel;
    }
    return m;
  }

  void changed() => notifyListeners();
}
