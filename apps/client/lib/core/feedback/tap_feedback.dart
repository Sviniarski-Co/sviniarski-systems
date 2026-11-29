import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'web_vibrate.dart';

/// Potwierdzenie kliknięcia w całej aplikacji: krótka wibracja (telefon)
/// i lekki błysk dokładnie w miejscu, w które użytkownik kliknął.
///
/// Leży raz, nad całą aplikacją (w `MaterialApp.builder`), więc działa na
/// każdym przycisku, kafelku, przełączniku i pozycji listy — bez zmian
/// w poszczególnych ekranach. Reaguje tylko na elementy, które da się
/// kliknąć (wyłączony przycisk albo zwykły tekst nie błyska), i tylko na
/// stuknięcie — przewijanie i przeciąganie nie wywołują niczego.
class TapFeedback extends StatefulWidget {
  const TapFeedback({
    super.key,
    required this.child,
    this.reduceMotion = false,
    this.haptics = true,
  });

  final Widget child;

  /// Ograniczony ruch: błysk tylko gaśnie w miejscu, bez rozszerzania się.
  final bool reduceMotion;

  /// Wibracja przy kliknięciu (na urządzeniach, które ją mają).
  final bool haptics;

  @override
  State<TapFeedback> createState() => TapFeedbackState();
}

@visibleForTesting
class TapFeedbackState extends State<TapFeedback> with TickerProviderStateMixin {
  static const _flashDuration = Duration(milliseconds: 320);
  static const _flashDurationReduced = Duration(milliseconds: 200);

  final _pointers = <int, _PointerStart>{};
  final _flashes = <_Flash>[];

  /// Ile błysków jest teraz na ekranie (do testów).
  @visibleForTesting
  int get activeFlashes => _flashes.length;

  @override
  void dispose() {
    for (final f in _flashes) {
      f.controller.dispose();
    }
    super.dispose();
  }

  void _onDown(PointerDownEvent e) {
    // Mysz: tylko lewy przycisk. Dotyk i rysik: zawsze.
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryButton) return;
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, e.position, e.viewId);
    if (!isTappableHit(result)) return;
    _pointers[e.pointer] = _PointerStart(e.position, e.localPosition, e.kind);
  }

  void _onMove(PointerMoveEvent e) {
    final start = _pointers[e.pointer];
    if (start == null) return;
    // Palec przesunął się dalej niż przy zwykłym stuknięciu — to przewijanie.
    if ((e.position - start.global).distance > computeHitSlop(start.kind, null)) {
      _pointers.remove(e.pointer);
    }
  }

  void _onUp(PointerUpEvent e) {
    final start = _pointers.remove(e.pointer);
    if (start == null) return;
    _confirm(start.local);
  }

  void _onCancel(PointerCancelEvent e) => _pointers.remove(e.pointer);

  void _confirm(Offset at) {
    if (widget.haptics) {
      if (kIsWeb) {
        webVibrate(12);
      } else {
        HapticFeedback.lightImpact();
      }
    }
    final controller = AnimationController(
      vsync: this,
      duration: widget.reduceMotion ? _flashDurationReduced : _flashDuration,
    );
    final flash = _Flash(at, controller);
    controller.addListener(() => setState(() {}));
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _flashes.remove(flash));
        controller.dispose();
      }
    });
    setState(() => _flashes.add(flash));
    controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Jasny, lekko zabarwiony kolorem marki — widoczny na jasnym i ciemnym tle.
    final color = Color.lerp(scheme.primary, Colors.white, 0.35)!;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: Stack(
        children: [
          Positioned.fill(child: widget.child),
          if (_flashes.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _FlashPainter(
                      flashes: [for (final f in _flashes) (f.at, f.controller.value)],
                      color: color,
                      grow: !widget.reduceMotion,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Czy w miejscu kliknięcia leży coś klikalnego: przycisk, kafelek, pozycja
/// listy, przełącznik, link… Rozpoznaje to tak, jak czytnik ekranu: aktywny
/// element zgłasza akcję „stuknij” (`InkWell`, przyciski, `ListTile`,
/// `Switch`, `GestureDetector(onTap: …)`), a wyłączony — nie. Na webie
/// i komputerze dodatkowo liczy się kursor „rączki”.
@visibleForTesting
bool isTappableHit(HitTestResult result) {
  for (final entry in result.path) {
    final target = entry.target;
    if (target is RenderMouseRegion && target.cursor == SystemMouseCursors.click) {
      return true;
    }
    if (target is RenderSemanticsAnnotations || target is RenderSemanticsGestureHandler) {
      final config = SemanticsConfiguration();
      // Tylko odczyt opisu dostępności — tak samo robi drzewo semantyki.
      // ignore: invalid_use_of_protected_member
      (target as RenderObject).describeSemanticsConfiguration(config);
      if (config.getActionHandler(SemanticsAction.tap) != null) return true;
    }
  }
  return false;
}

class _PointerStart {
  const _PointerStart(this.global, this.local, this.kind);
  final Offset global;
  final Offset local;
  final PointerDeviceKind kind;
}

class _Flash {
  _Flash(this.at, this.controller);
  final Offset at;
  final AnimationController controller;
}

class _FlashPainter extends CustomPainter {
  _FlashPainter({required this.flashes, required this.color, required this.grow});

  final List<(Offset, double)> flashes;
  final Color color;
  final bool grow;

  static const _maxRadius = 30.0;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (at, t) in flashes) {
      final eased = Curves.easeOutCubic.transform(t);
      final radius = grow ? 10 + (_maxRadius - 10) * eased : _maxRadius * 0.8;
      final opacity = 0.45 * (1 - t);
      if (opacity <= 0) continue;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: opacity * 0.5),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: at, radius: radius));
      canvas.drawCircle(at, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_FlashPainter old) => true;
}
