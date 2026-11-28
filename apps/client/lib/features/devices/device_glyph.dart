import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/device.dart';

/// Własne, rysowane w kodzie ikony urządzeń (bez cudzych grafik — licencja
/// należy do projektu). Każda ikona to mała scena, której stan płynnie się
/// zmienia: brama odsuwa się sprzed samochodu, drzwi garażu jadą w górę,
/// roleta odsłania okno, żarówka rozbłyskuje. Ta sama animacja działa w obie
/// strony — otwieranie i zamykanie to ten sam ruch, tylko odwrotnie.
///
/// [level]: 0–1 — otwarcie (brama, garaż, roleta, zamek, zawór) albo
/// „ile włączone” (światło, jasność, gniazdko). Dla pomiarów: wypełnienie.
class DeviceGlyph extends StatelessWidget {
  const DeviceGlyph({
    super.key,
    required this.type,
    required this.level,
    required this.ink,
    required this.accent,
    this.kind,
    this.lightColor,
    this.moving = false,
    this.alert = false,
  });

  final DeviceType type;
  final double level;

  /// Kolor linii i elementów w spoczynku.
  final Color ink;

  /// Kolor stanu (otwarte / włączone).
  final Color accent;

  /// Rodzaj czujnika (np. 'window', 'gate'), żeby czujnik wyglądał jak to, co pilnuje.
  final String? kind;

  /// Kolor światła RGB.
  final Color? lightColor;

  /// W ruchu — miga lampa ostrzegawcza bramy.
  final bool moving;

  /// Czujnik coś wykrył (np. zalanie).
  final bool alert;

  /// Typy, których scena zmienia się płynnie przy włączeniu / wyłączeniu
  /// (ruch bram i rolet liczy sam kafelek, więc ich nie animujemy dodatkowo).
  static bool tweened(DeviceType t) =>
      !(t == DeviceType.gate || t == DeviceType.garageDoor || t == DeviceType.rollerShutter);

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    Widget paint(double v) => CustomPaint(
          painter: GlyphPainter(
            type: type,
            level: v,
            ink: ink,
            accent: accent,
            kind: kind,
            lightColor: lightColor,
            moving: moving,
            alert: alert,
            blink: moving && !reduce ? (DateTime.now().millisecondsSinceEpoch ~/ 450).isEven : moving,
          ),
          size: Size.infinite,
        );
    if (!tweened(type) || reduce) return paint(level.clamp(0, 1));
    return TweenAnimationBuilder<double>(
      tween: Tween(end: level.clamp(0, 1)),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
      builder: (_, v, _) => paint(v),
    );
  }
}

/// Malarz scen — współrzędne w polu 100 × 100, skalowane do rozmiaru.
class GlyphPainter extends CustomPainter {
  GlyphPainter({
    required this.type,
    required this.level,
    required this.ink,
    required this.accent,
    this.kind,
    this.lightColor,
    this.moving = false,
    this.alert = false,
    this.blink = false,
  });

  final DeviceType type;
  final double level;
  final Color ink;
  final Color accent;
  final String? kind;
  final Color? lightColor;
  final bool moving;
  final bool alert;
  final bool blink;

  static const _amber = Color(0xFFF2A516);

  Paint _stroke(Color c, [double w = 3.2]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill(Color c) => Paint()..color = c;

  Color get _soft => ink.withValues(alpha: 0.18);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 100;
    canvas.save();
    canvas.translate((size.width - 100 * s) / 2, (size.height - 100 * s) / 2);
    canvas.scale(s);
    canvas.clipRect(const Rect.fromLTWH(0, 0, 100, 100));
    switch (type) {
      case DeviceType.gate:
        _gate(canvas);
      case DeviceType.garageDoor:
        _garage(canvas);
      case DeviceType.rollerShutter:
        _shutter(canvas);
      case DeviceType.light || DeviceType.dimmer || DeviceType.rgbLight:
        _bulb(canvas);
      case DeviceType.socket:
        _socket(canvas);
      case DeviceType.switchRelay:
        _switch(canvas);
      case DeviceType.lock:
        _lock(canvas);
      case DeviceType.valve:
        _valve(canvas);
      case DeviceType.thermostat:
        _thermostat(canvas);
      case DeviceType.thermometer:
        _thermometer(canvas);
      case DeviceType.humidity:
        _drop(canvas);
      case DeviceType.energyMeter:
        _bolt(canvas);
      case DeviceType.counter:
        _gauge(canvas);
      case DeviceType.camera:
        _camera(canvas);
      case DeviceType.sensor:
        _sensor(canvas);
      case DeviceType.other:
        _chip(canvas);
    }
    canvas.restore();
  }

  // ───────────── Samochód (za bramą i w garażu) ─────────────

  void _car(Canvas c, {double dx = 0, double dy = 0, double scale = 1, Color? body}) {
    c.save();
    c.translate(dx, dy);
    c.scale(scale);
    final b = body ?? ink;
    // Kabina z szybami.
    final cabin = Path()
      ..moveTo(32, 60)
      ..lineTo(38, 47)
      ..quadraticBezierTo(40, 44, 44, 44)
      ..lineTo(58, 44)
      ..quadraticBezierTo(61, 44, 63, 47)
      ..lineTo(70, 60)
      ..close();
    c.drawPath(cabin, _fill(b.withValues(alpha: 0.85)));
    final glass = _fill(Colors.white.withValues(alpha: 0.75));
    c.drawPath(
      Path()
        ..moveTo(37.5, 58)
        ..lineTo(41.5, 49)
        ..lineTo(49.5, 49)
        ..lineTo(49.5, 58)
        ..close(),
      glass,
    );
    c.drawPath(
      Path()
        ..moveTo(52.5, 58)
        ..lineTo(52.5, 49)
        ..lineTo(59.5, 49)
        ..lineTo(64.5, 58)
        ..close(),
      glass,
    );
    // Nadwozie.
    c.drawRRect(RRect.fromLTRBR(22, 58, 80, 75, const Radius.circular(6)), _fill(b));
    // Światła.
    c.drawRRect(RRect.fromLTRBR(74, 62, 79, 66, const Radius.circular(2)), _fill(_amber));
    c.drawRRect(RRect.fromLTRBR(23, 62, 27, 66, const Radius.circular(2)), _fill(const Color(0xFFE5484D)));
    // Koła.
    for (final x in [35.0, 67.0]) {
      c.drawCircle(Offset(x, 75), 7, _fill(const Color(0xFF2B2F36)));
      c.drawCircle(Offset(x, 75), 3, _fill(const Color(0xFFB8BEC8)));
    }
    c.restore();
  }

  // ───────────── Brama przesuwna ─────────────

  void _gate(Canvas c) {
    final open = level.clamp(0.0, 1.0);
    // Podłoże.
    c.drawLine(const Offset(4, 84), const Offset(96, 84), _stroke(_soft, 2.4));
    // Samochód za bramą.
    _car(c, dy: 1, body: Color.lerp(ink, accent, open)!);
    // Słupki.
    final post = _fill(ink);
    c.drawRRect(RRect.fromLTRBR(6, 30, 13, 86, const Radius.circular(2)), post);
    // Lampa ostrzegawcza na słupku — miga w trakcie ruchu.
    c.drawRRect(RRect.fromLTRBR(5, 24, 14, 30, const Radius.circular(3)),
        _fill(moving && blink ? _amber : ink.withValues(alpha: 0.55)));
    if (moving && blink) c.drawCircle(const Offset(9.5, 27), 9, _fill(_amber.withValues(alpha: 0.25)));
    // Skrzydło bramy odjeżdża w prawo za słupek.
    final off = open * 80;
    c.save();
    c.clipRect(const Rect.fromLTRB(13, 0, 100, 100));
    final left = 13 + off, right = 93 + off;
    final rail = _stroke(ink, 3.4);
    c.drawLine(Offset(left, 38), Offset(right, 38), rail);
    c.drawLine(Offset(left, 80), Offset(right, 80), rail);
    final bar = _stroke(ink, 2.6);
    for (var x = left + 4; x < right; x += 8) {
      c.drawLine(Offset(x, 35), Offset(x, 82), bar);
      // Grot na górze szczebla.
      c.drawPath(
        Path()
          ..moveTo(x - 2, 35)
          ..lineTo(x, 31)
          ..lineTo(x + 2, 35)
          ..close(),
        _fill(ink),
      );
    }
    // Rolki.
    c.drawCircle(Offset(left + 8, 83), 2.4, _fill(ink));
    c.drawCircle(Offset(right - 8, 83), 2.4, _fill(ink));
    c.restore();
  }

  // ───────────── Garaż ─────────────

  void _garage(Canvas c) {
    final open = level.clamp(0.0, 1.0);
    final roof = Path()
      ..moveTo(6, 38)
      ..lineTo(50, 12)
      ..lineTo(94, 38);
    c.drawPath(roof, _stroke(ink, 4));
    final wall = _stroke(ink, 3.4);
    c.drawLine(const Offset(14, 34), const Offset(14, 88), wall);
    c.drawLine(const Offset(86, 34), const Offset(86, 88), wall);
    c.drawLine(const Offset(6, 88), const Offset(94, 88), _stroke(_soft, 2.4));
    // Wnętrze i samochód.
    const hole = Rect.fromLTRB(22, 44, 78, 88);
    c.drawRect(hole, _fill(ink.withValues(alpha: 0.08)));
    c.save();
    c.clipRect(hole);
    _car(c, dx: 11, dy: 21, scale: 0.78, body: Color.lerp(ink, accent, open)!);
    c.restore();
    // Brama segmentowa jedzie w górę.
    final bottom = hole.top + (1 - open) * hole.height;
    if (bottom > hole.top + 0.5) {
      final door = Rect.fromLTRB(hole.left, hole.top, hole.right, bottom);
      c.drawRect(door, _fill(Color.lerp(ink, accent, 0.15)!.withValues(alpha: 0.92)));
      final line = _stroke(Colors.white.withValues(alpha: 0.55), 1.6);
      for (var y = bottom - 7; y > hole.top; y -= 7) {
        c.drawLine(Offset(hole.left + 2, y), Offset(hole.right - 2, y), line);
      }
      c.drawRRect(RRect.fromLTRBR(46, bottom - 5, 54, bottom - 3, const Radius.circular(1)),
          _fill(Colors.white.withValues(alpha: 0.8)));
    }
    c.drawRect(hole, _stroke(ink, 2.4));
    if (moving && blink) c.drawCircle(const Offset(50, 30), 4, _fill(_amber));
  }

  // ───────────── Roleta ─────────────

  void _shutter(Canvas c) {
    final open = level.clamp(0.0, 1.0);
    const frame = Rect.fromLTRB(18, 18, 82, 88);
    // Okno: niebo, słońce, szprosy.
    c.drawRect(frame, _fill(Color.lerp(const Color(0xFFBFE3FF), accent, 0.15)!));
    c.drawCircle(const Offset(64, 36), 8, _fill(_amber.withValues(alpha: 0.9)));
    final cross = _stroke(ink.withValues(alpha: 0.8), 2.4);
    c.drawLine(Offset(frame.center.dx, frame.top), Offset(frame.center.dx, frame.bottom), cross);
    c.drawLine(Offset(frame.left, frame.center.dy), Offset(frame.right, frame.center.dy), cross);
    // Pancerz rolety zjeżdża z kasety.
    final bottom = frame.top + (1 - open) * frame.height;
    if (bottom > frame.top + 0.5) {
      c.drawRect(Rect.fromLTRB(frame.left, frame.top, frame.right, bottom), _fill(Color.lerp(ink, Colors.white, 0.15)!));
      final line = _stroke(Colors.white.withValues(alpha: 0.5), 1.4);
      for (var y = bottom - 5; y > frame.top; y -= 5) {
        c.drawLine(Offset(frame.left, y), Offset(frame.right, y), line);
      }
      c.drawLine(Offset(frame.left, bottom), Offset(frame.right, bottom), _stroke(ink, 3));
    }
    c.drawRect(frame, _stroke(ink, 3));
    // Kaseta.
    c.drawRRect(RRect.fromLTRBR(12, 8, 88, 18, const Radius.circular(3)), _fill(ink));
    c.drawLine(const Offset(10, 92), const Offset(90, 92), _stroke(ink, 3.4));
  }

  // ───────────── Światło ─────────────

  void _bulb(Canvas c) {
    final on = level.clamp(0.0, 1.0);
    final glow = lightColor ?? accent;
    const center = Offset(50, 42);
    if (on > 0) {
      c.drawCircle(
        center,
        26 + 18 * on,
        Paint()
          ..shader = RadialGradient(
            colors: [glow.withValues(alpha: 0.45 * on), glow.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: 26 + 18 * on)),
      );
      final ray = _stroke(glow.withValues(alpha: 0.9), 3);
      for (var i = 0; i < 8; i++) {
        final a = -math.pi / 2 + (i - 3.5) * math.pi / 7.5;
        if (a > 0.3 && a < math.pi - 0.3) continue;
        final from = center + Offset(math.cos(a), math.sin(a)) * 27;
        final to = center + Offset(math.cos(a), math.sin(a)) * (27 + 10 * on);
        c.drawLine(from, to, ray);
      }
    }
    final bulb = Path()
      ..addArc(Rect.fromCircle(center: center, radius: 20), math.pi * 0.78, math.pi * 1.44)
      ..lineTo(57, 70)
      ..lineTo(43, 70)
      ..close();
    c.drawPath(bulb, _fill(Color.lerp(ink.withValues(alpha: 0.1), glow, on)!.withValues(alpha: 0.25 + 0.65 * on)));
    c.drawPath(bulb, _stroke(ink, 3));
    // Żarnik.
    c.drawPath(
      Path()
        ..moveTo(44, 56)
        ..lineTo(47, 46)
        ..lineTo(50, 52)
        ..lineTo(53, 46)
        ..lineTo(56, 56),
      _stroke(on > 0.2 ? Colors.white : ink.withValues(alpha: 0.7), 2),
    );
    // Trzonek.
    for (final y in [74.0, 80.0]) {
      c.drawLine(Offset(42, y), Offset(58, y), _stroke(ink, 3.4));
    }
    c.drawLine(const Offset(46, 86), const Offset(54, 86), _stroke(ink, 3.4));
  }

  // ───────────── Gniazdko i przekaźnik ─────────────

  void _socket(Canvas c) {
    final on = level.clamp(0.0, 1.0);
    c.drawRRect(RRect.fromLTRBR(16, 16, 84, 84, const Radius.circular(16)), _fill(ink.withValues(alpha: 0.08)));
    c.drawRRect(RRect.fromLTRBR(16, 16, 84, 84, const Radius.circular(16)), _stroke(ink, 3));
    c.drawCircle(const Offset(50, 50), 24, _fill(Color.lerp(ink.withValues(alpha: 0.1), accent, on * 0.35)!));
    c.drawCircle(const Offset(50, 50), 24, _stroke(ink, 2.6));
    final hole = _fill(Color.lerp(ink, accent, on)!);
    c.drawCircle(const Offset(40, 50), 4, hole);
    c.drawCircle(const Offset(60, 50), 4, hole);
    c.drawRRect(RRect.fromLTRBR(47, 26, 53, 32, const Radius.circular(1.5)), _fill(ink));
    // Dioda zasilania.
    c.drawCircle(const Offset(74, 24), 3.5, _fill(on > 0.5 ? const Color(0xFF2FBF71) : ink.withValues(alpha: 0.3)));
  }

  void _switch(Canvas c) {
    final on = level.clamp(0.0, 1.0);
    final track = RRect.fromLTRBR(14, 34, 86, 66, const Radius.circular(16));
    c.drawRRect(track, _fill(Color.lerp(ink.withValues(alpha: 0.15), accent, on)!));
    c.drawRRect(track, _stroke(ink, 2.6));
    final x = 30 + 40 * on;
    c.drawCircle(Offset(x, 50), 12, _fill(Colors.white));
    c.drawCircle(Offset(x, 50), 12, _stroke(ink.withValues(alpha: 0.6), 2));
  }

  // ───────────── Zamek ─────────────

  void _lock(Canvas c) {
    final open = level.clamp(0.0, 1.0);
    final lift = 12 * open;
    final shackle = Path()
      ..moveTo(36, 48 - lift)
      ..lineTo(36, 34 - lift)
      ..arcToPoint(Offset(64, 34 - lift), radius: const Radius.circular(14))
      ..lineTo(64, 48 - lift);
    c.drawPath(shackle, _stroke(ink, 6));
    final body = RRect.fromLTRBR(26, 46, 74, 86, const Radius.circular(8));
    c.drawRRect(body, _fill(Color.lerp(ink, accent, open)!));
    c.drawCircle(const Offset(50, 62), 5, _fill(Colors.white));
    c.drawRRect(RRect.fromLTRBR(48, 62, 52, 74, const Radius.circular(2)), _fill(Colors.white));
  }

  // ───────────── Zawór ─────────────

  void _valve(Canvas c) {
    final open = level.clamp(0.0, 1.0);
    c.drawRRect(RRect.fromLTRBR(6, 58, 94, 74, const Radius.circular(4)), _fill(ink.withValues(alpha: 0.25)));
    if (open > 0) {
      final water = _fill(const Color(0xFF3BA7F0).withValues(alpha: 0.85 * open));
      c.drawRRect(RRect.fromLTRBR(8, 61, 92, 71, const Radius.circular(3)), water);
    }
    c.drawRRect(RRect.fromLTRBR(38, 52, 62, 80, const Radius.circular(4)), _fill(ink));
    c.drawLine(const Offset(50, 52), const Offset(50, 36), _stroke(ink, 4));
    c.save();
    c.translate(50, 30);
    c.rotate(open * math.pi / 2);
    c.drawRRect(RRect.fromLTRBR(-20, -4, 20, 4, const Radius.circular(4)), _fill(Color.lerp(ink, accent, open)!));
    c.restore();
  }

  // ───────────── Termostat, termometr, wilgotność ─────────────

  void _thermostat(Canvas c) {
    final on = level.clamp(0.0, 1.0);
    const center = Offset(50, 52);
    c.drawCircle(center, 34, _fill(ink.withValues(alpha: 0.08)));
    c.drawArc(Rect.fromCircle(center: center, radius: 34), math.pi * 0.75, math.pi * 1.5, false, _stroke(_soft, 6));
    c.drawArc(Rect.fromCircle(center: center, radius: 34), math.pi * 0.75, math.pi * 1.5 * (0.15 + 0.6 * on), false,
        _stroke(Color.lerp(ink, const Color(0xFFF06A3B), on)!, 6));
    // Płomień.
    final flame = Path()
      ..moveTo(50, 36)
      ..quadraticBezierTo(62, 50, 58, 60)
      ..quadraticBezierTo(55, 68, 50, 68)
      ..quadraticBezierTo(42, 68, 42, 58)
      ..quadraticBezierTo(42, 50, 50, 36)
      ..close();
    c.drawPath(flame, _fill(Color.lerp(ink.withValues(alpha: 0.35), const Color(0xFFF06A3B), on)!));
  }

  void _thermometer(Canvas c) {
    final f = level.clamp(0.0, 1.0);
    final tube = RRect.fromLTRBR(42, 12, 58, 72, const Radius.circular(8));
    c.drawRRect(tube, _fill(ink.withValues(alpha: 0.08)));
    final hot = Color.lerp(const Color(0xFF3BA7F0), const Color(0xFFF06A3B), f)!;
    final top = 66 - 50 * f;
    c.drawRRect(RRect.fromLTRBR(46, top, 54, 74, const Radius.circular(4)), _fill(hot));
    c.drawCircle(const Offset(50, 78), 12, _fill(hot));
    c.drawRRect(tube, _stroke(ink, 3));
    c.drawCircle(const Offset(50, 78), 12, _stroke(ink, 3));
    for (var y = 22.0; y <= 62; y += 10) {
      c.drawLine(Offset(62, y), Offset(68, y), _stroke(ink.withValues(alpha: 0.6), 2));
    }
  }

  void _drop(Canvas c) {
    final f = level.clamp(0.0, 1.0);
    final drop = Path()
      ..moveTo(50, 12)
      ..cubicTo(64, 32, 76, 46, 76, 62)
      ..arcToPoint(const Offset(24, 62), radius: const Radius.circular(26))
      ..cubicTo(24, 46, 36, 32, 50, 12)
      ..close();
    c.drawPath(drop, _fill(ink.withValues(alpha: 0.08)));
    c.save();
    c.clipPath(drop);
    c.drawRect(Rect.fromLTRB(0, 88 - 76 * f, 100, 100), _fill(const Color(0xFF3BA7F0).withValues(alpha: 0.8)));
    c.restore();
    c.drawPath(drop, _stroke(ink, 3));
  }

  // ───────────── Energia i liczniki ─────────────

  void _bolt(Canvas c) {
    final f = level.clamp(0.0, 1.0);
    c.drawCircle(const Offset(50, 50), 38, _fill(accent.withValues(alpha: 0.08 + 0.18 * f)));
    final bolt = Path()
      ..moveTo(56, 12)
      ..lineTo(28, 56)
      ..lineTo(48, 56)
      ..lineTo(42, 88)
      ..lineTo(72, 42)
      ..lineTo(52, 42)
      ..close();
    c.drawPath(bolt, _fill(Color.lerp(ink, _amber, 0.35 + 0.65 * f)!));
    c.drawPath(bolt, _stroke(ink, 2.4));
  }

  void _gauge(Canvas c) {
    final f = level.clamp(0.0, 1.0);
    const center = Offset(50, 62);
    c.drawArc(Rect.fromCircle(center: center, radius: 36), math.pi, math.pi, false, _stroke(_soft, 7));
    c.drawArc(Rect.fromCircle(center: center, radius: 36), math.pi, math.pi * f, false, _stroke(accent, 7));
    final a = math.pi + math.pi * f;
    c.drawLine(center, center + Offset(math.cos(a), math.sin(a)) * 28, _stroke(ink, 3.6));
    c.drawCircle(center, 5, _fill(ink));
    c.drawRRect(RRect.fromLTRBR(30, 74, 70, 86, const Radius.circular(3)), _stroke(ink, 2.4));
  }

  // ───────────── Kamera ─────────────

  void _camera(Canvas c) {
    final live = level > 0.5;
    c.drawRRect(RRect.fromLTRBR(12, 32, 70, 72, const Radius.circular(9)), _fill(ink));
    c.drawPath(
      Path()
        ..moveTo(70, 46)
        ..lineTo(90, 36)
        ..lineTo(90, 68)
        ..lineTo(70, 58)
        ..close(),
      _fill(ink),
    );
    c.drawCircle(const Offset(41, 52), 12, _fill(Colors.white.withValues(alpha: 0.9)));
    c.drawCircle(const Offset(41, 52), 6, _fill(Color.lerp(ink, accent, 0.6)!));
    c.drawCircle(const Offset(22, 40), 3.5, _fill(live ? const Color(0xFFE5484D) : Colors.white.withValues(alpha: 0.35)));
  }

  // ───────────── Czujniki ─────────────

  void _sensor(Canvas c) {
    switch (kind) {
      case 'gate':
        _gate(c);
      case 'garage':
        _garage(c);
      case 'roller_shutter' || 'roof_window':
        _shutter(c);
      case 'window' || 'door' || 'gateway':
        _window(c, door: kind != 'window');
      case 'no_liquid':
        _flood(c);
      default:
        _waves(c);
    }
  }

  void _window(Canvas c, {required bool door}) {
    final open = level.clamp(0.0, 1.0);
    final frame = door ? const Rect.fromLTRB(28, 10, 72, 90) : const Rect.fromLTRB(18, 18, 82, 82);
    c.drawRect(frame, _fill(ink.withValues(alpha: 0.1)));
    c.drawRect(frame, _stroke(ink, 3));
    // Skrzydło obraca się na zawiasie (perspektywa: zwęża się).
    final w = frame.width * (1 - 0.65 * open);
    final skew = 8 * open;
    final sash = Path()
      ..moveTo(frame.left, frame.top)
      ..lineTo(frame.left + w, frame.top + skew)
      ..lineTo(frame.left + w, frame.bottom - skew)
      ..lineTo(frame.left, frame.bottom)
      ..close();
    c.drawPath(sash, _fill(Color.lerp(door ? ink : const Color(0xFFBFE3FF), accent, open * 0.4)!.withValues(alpha: 0.85)));
    c.drawPath(sash, _stroke(ink, 2.6));
    c.drawCircle(Offset(frame.left + w - 6, frame.center.dy), 2.6, _fill(Colors.white));
    // Kontaktron.
    c.drawRRect(RRect.fromLTRBR(frame.right - 6, frame.top + 6, frame.right + 4, frame.top + 18, const Radius.circular(2)),
        _fill(open > 0.5 ? accent : ink));
  }

  void _flood(Canvas c) {
    c.drawCircle(const Offset(50, 46), 22, _fill(ink));
    c.drawCircle(const Offset(50, 46), 8, _fill(alert ? const Color(0xFFE5484D) : const Color(0xFF2FBF71)));
    final wave = _stroke(alert ? const Color(0xFF3BA7F0) : _soft, 3);
    for (final y in [78.0, 88.0]) {
      final p = Path()..moveTo(10, y);
      for (var x = 10.0; x < 90; x += 10) {
        p.quadraticBezierTo(x + 5, y - 5, x + 10, y);
      }
      c.drawPath(p, wave);
    }
  }

  void _waves(Canvas c) {
    c.drawCircle(const Offset(50, 60), 8, _fill(ink));
    for (var i = 1; i <= 3; i++) {
      c.drawArc(Rect.fromCircle(center: const Offset(50, 60), radius: 8 + 10.0 * i), math.pi * 1.2, math.pi * 0.6, false,
          _stroke(i == 1 ? accent : ink.withValues(alpha: 0.9 - 0.25 * i), 3.2));
    }
  }

  void _chip(Canvas c) {
    c.drawRRect(RRect.fromLTRBR(26, 26, 74, 74, const Radius.circular(8)), _fill(ink));
    final pin = _stroke(ink, 3);
    for (var i = 0; i < 4; i++) {
      final p = 33 + i * 11.0;
      c.drawLine(Offset(p, 14), Offset(p, 26), pin);
      c.drawLine(Offset(p, 74), Offset(p, 86), pin);
      c.drawLine(Offset(14, p), Offset(26, p), pin);
      c.drawLine(Offset(74, p), Offset(86, p), pin);
    }
    c.drawCircle(const Offset(50, 50), 8, _fill(accent));
  }

  @override
  bool shouldRepaint(GlyphPainter o) =>
      o.type != type ||
      o.level != level ||
      o.ink != ink ||
      o.accent != accent ||
      o.kind != kind ||
      o.lightColor != lightColor ||
      o.moving != moving ||
      o.alert != alert ||
      o.blink != blink;
}
