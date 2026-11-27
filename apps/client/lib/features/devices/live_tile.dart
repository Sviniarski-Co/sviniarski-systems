import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/device_control.dart';
import '../../data/home_context.dart';
import '../../data/motion_state.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shared/labels.dart';
import 'camera_view.dart';
import 'device_controls.dart';
import 'device_tile.dart';

/// Typy z „żywym” kafelkiem — kafelek jest samym urządzeniem.
bool liveTileSupported(Device d) => switch (d.type) {
      DeviceType.gate ||
      DeviceType.garageDoor ||
      DeviceType.rollerShutter ||
      DeviceType.light ||
      DeviceType.socket ||
      DeviceType.switchRelay ||
      DeviceType.dimmer ||
      DeviceType.rgbLight =>
        true,
      _ => false,
    };

/// Kolor „zamknięte / bezpiecznie”.
const _safe = Color(0xFF2E8B57);

/// Kafelek, który jest urządzeniem: lamele garażu i rolety jadą w górę
/// i w dół, przęsła bramy się rozsuwają, światło wypełnia kafelek.
/// Dotknięcie = następny krok (w górę → stop → w dół → stop) albo
/// włącz / wyłącz; przeciągnięcie (myszą) w górę / w dół wybiera kierunek,
/// a w ściemniaczu w bok ustawia jasność. Przytrzymanie = szczegóły.
class LiveTile extends ConsumerStatefulWidget {
  const LiveTile({super.key, required this.device, this.fill = false});
  final Device device;
  final bool fill;

  static const height = 168.0;

  @override
  ConsumerState<LiveTile> createState() => _LiveTileState();
}

class _LiveTileState extends ConsumerState<LiveTile> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) {
    if (mounted) setState(() {});
  });
  double? _dragBrightness; // podgląd jasności w trakcie przeciągania
  double _dragDy = 0;
  bool _busy = false;

  Device get d => widget.device;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _send(DeviceCommand c) async {
    final l = AppLocalizations.of(context);
    // Brama/garaż z kamerą: od razu widać, co się dzieje.
    if (d.cameraId != null && (c.kind == 'open_close' || c.kind == 'open' || c.kind == 'close')) {
      ref.read(cameraPeekProvider.notifier).show(d.id);
    }
    try {
      await ref.read(deviceControlProvider).send(d, c);
    } catch (_) {
      if (mounted) showError(context, l.commandFailed);
    }
  }

  void _tap() {
    final now = DateTime.now();
    switch (d.type) {
      case DeviceType.gate || DeviceType.garageDoor:
        _send(const DeviceCommand.openClose());
      case DeviceType.rollerShutter:
        if (d.capabilities.contains('step')) {
          _send(const DeviceCommand.stepByStep());
        } else {
          final m = motionOf(ref.read(motionRegistryProvider), ref.read(tileTravelProvider), d);
          if (m.movingAt(now)) {
            _send(const DeviceCommand.stop());
          } else {
            _send(DeviceCommand.setPosition(m.openAt(now) > 0.5 ? 0 : 100));
          }
        }
      default:
        _send(const DeviceCommand.toggle());
    }
  }

  /// Wybór kierunku (przeciągnięcie, strzałki, czytnik ekranu).
  Future<void> _direction(int want) async {
    if (_busy) return;
    if (d.type == DeviceType.rollerShutter) {
      await _send(want > 0 ? const DeviceCommand.upOrStop() : const DeviceCommand.downOrStop());
      return;
    }
    // Brama ma jeden przycisk (impuls): naciskamy „Krok”, aż kierunek będzie właściwy.
    _busy = true;
    try {
      for (var i = 0; i < 3; i++) {
        final m = motionOf(ref.read(motionRegistryProvider), ref.read(tileTravelProvider), d);
        final now = DateTime.now();
        if (m.movingAt(now) && m.direction == want) break;
        if (!m.movingAt(now) && m.known && (want > 0 ? m.openAt(now) >= 0.999 : m.openAt(now) <= 0.001)) break;
        await _send(const DeviceCommand.openClose());
        if (i < 2) await Future<void>.delayed(const Duration(milliseconds: 900));
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final registry = ref.watch(motionRegistryProvider);
    ref.watch(tileTravelProvider);
    return ListenableBuilder(listenable: registry, builder: (context, _) => _build(context));
  }

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hc = Theme.of(context).extension<BrandTokens>()?.isHighContrast ?? false;
    final role = ref.watch(currentRoleProvider);
    final canControl = (role?.canControl ?? true) && d.online;
    final canManage = role?.canManage ?? false;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final now = DateTime.now();
    final motionType = hasMotion(d.type);

    // ── Stan ──
    double open = 0;
    var dir = 0;
    var known = true;
    int next = 0;
    if (motionType) {
      final m = motionOf(ref.read(motionRegistryProvider), ref.read(tileTravelProvider), d);
      if (d.type == DeviceType.rollerShutter) {
        m.observePosition(position: d.position, now: now);
      } else {
        m.observeGate(closed: d.hasSensor ? d.closed : null, partiallyClosed: d.partiallyClosed, now: now);
      }
      dir = m.movingAt(now) ? m.direction : 0;
      open = m.openAt(now);
      known = m.known;
      next = m.nextStep(now);
      if (dir != 0 && !_ticker.isActive) {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_ticker.isActive) _ticker.start();
        });
      } else if (dir == 0 && _ticker.isActive) {
        _ticker.stop();
      }
    }
    final on = d.isOn;
    final brightness = (_dragBrightness ?? (d.brightness ?? (on ? 100 : 0)).toDouble()).clamp(0.0, 100.0);
    final pct = (open * 100).round();

    final shutter = d.type == DeviceType.rollerShutter;
    final String status;
    final Color statusColor;
    if (motionType) {
      if (!known) {
        status = l.liveUnknown;
        statusColor = scheme.onSurfaceVariant;
      } else if (dir > 0) {
        status = shutter ? l.liveShutterUp : l.liveOpening;
        statusColor = scheme.primary;
      } else if (dir < 0) {
        status = shutter ? l.liveShutterDown : l.liveClosing;
        statusColor = scheme.primary;
      } else if (pct <= 0) {
        status = shutter ? l.liveShutterClosed : l.liveClosed;
        statusColor = _safe;
      } else if (pct >= 100) {
        status = shutter ? l.liveShutterOpen : l.liveOpen;
        statusColor = scheme.primary;
      } else {
        status = shutter ? l.liveShutterPartial(100 - pct) : l.liveStopped(pct);
        statusColor = scheme.primary;
      }
    } else if (d.type == DeviceType.dimmer && on) {
      status = '${l.deviceOn} · ${brightness.round()}%';
      statusColor = scheme.primary;
    } else {
      status = on ? l.deviceOn : l.deviceOff;
      statusColor = on ? scheme.primary : scheme.onSurfaceVariant;
    }
    final hint = !motionType || !canControl
        ? null
        : next > 0
            ? l.liveNextUp
            : next < 0
                ? l.liveNextDown
                : l.liveNextStop;

    // ── Wygląd ──
    final base = scheme.surfaceContainerLowest;
    final lit = d.type == DeviceType.rgbLight && d.color != null ? hexColor(d.color) : scheme.primary;
    final closedTint = Color.alphaBlend(_safe.withValues(alpha: hc ? 0.35 : 0.22), base);
    final openTint = Color.alphaBlend(scheme.primary.withValues(alpha: hc ? 0.4 : 0.24), base);
    final slatColor = (dir == 0 && pct <= 0) ? closedTint : openTint;

    Widget visual;
    switch (d.type) {
      case DeviceType.garageDoor || DeviceType.rollerShutter:
        visual = _Slats(closed: 1 - open, color: slatColor, thin: shutter, outline: hc ? scheme.outline : null);
      case DeviceType.gate:
        visual = _Fence(closed: 1 - open, color: slatColor, outline: hc ? scheme.outline : null);
      case DeviceType.dimmer:
        visual = Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: on || _dragBrightness != null ? math.max(0.04, brightness / 100) : 0,
            heightFactor: 1,
            child: ColoredBox(color: lit.withValues(alpha: hc ? 0.45 : 0.28)),
          ),
        );
      default:
        visual = AnimatedContainer(
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
          color: on ? lit.withValues(alpha: hc ? 0.45 : 0.28) : Colors.transparent,
        );
    }

    final peekAt = d.cameraId == null ? null : ref.watch(cameraPeekProvider)[d.id];
    final iconColor = statusColor == scheme.onSurfaceVariant ? scheme.onSurfaceVariant : statusColor;

    final content = Stack(
      fit: StackFit.expand,
      children: [
        // Obraz z kamery pod lamelami bramy.
        if (peekAt != null)
          ColoredBox(
            color: Colors.black,
            child: Center(
              child: CameraView(
                key: ValueKey(peekAt),
                cameraId: d.cameraId!,
                autoplay: true,
                refreshEvery: const Duration(milliseconds: 2500),
                stopAfter: const Duration(seconds: 30),
                onFinished: () => ref.read(cameraPeekProvider.notifier).hide(d.id),
              ),
            ),
          ),
        IgnorePointer(child: peekAt != null && motionType ? Opacity(opacity: 0.75, child: visual) : visual),
        // Góra: ikona typu, kamera, podpowiedź następnego kroku.
        Positioned(
          left: 12,
          top: 10,
          right: 12,
          child: Row(
            children: [
              Icon(on || (motionType && pct > 0) ? d.type.activeIcon : d.type.icon, size: 20, color: iconColor),
              if (d.cameraId != null)
                SizedBox(
                  width: 30,
                  height: 26,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    iconSize: 18,
                    tooltip: l.cameraShow,
                    onPressed: () {
                      final peek = ref.read(cameraPeekProvider.notifier);
                      peekAt == null ? peek.show(d.id) : peek.hide(d.id);
                    },
                    icon: Icon(peekAt == null ? Icons.videocam_outlined : Icons.videocam_off_outlined),
                  ),
                ),
              const Spacer(),
              if (!d.online)
                _Pill(label: l.deviceOffline, color: scheme.error)
              else if (hint != null)
                _Pill(label: hint, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
        // Dół: nazwa i stan.
        Positioned(
          left: 12,
          right: canManage ? 36 : 12,
          bottom: 10,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                d.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.15),
              ),
              const SizedBox(height: 2),
              Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelMedium?.copyWith(color: statusColor, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        if (canManage) Positioned(right: 4, bottom: 6, child: DeviceMenu(device: d)),
      ],
    );

    // ── Gesty ──
    Widget interactive = InkWell(
      onTap: canControl ? _tap : null,
      onLongPress: () => context.go('/devices/${d.id}'),
      child: content,
    );
    if (canControl && motionType) {
      // Przeciąganie w pionie tylko myszą / rysikiem — na dotyku przewija stronę.
      interactive = RawGestureDetector(
        gestures: {
          VerticalDragGestureRecognizer: GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
            () => VerticalDragGestureRecognizer(
              supportedDevices: {PointerDeviceKind.mouse, PointerDeviceKind.stylus, PointerDeviceKind.trackpad},
            ),
            (r) => r
              ..onStart = (_) {
                _dragDy = 0;
              }
              ..onUpdate = (e) {
                _dragDy += e.delta.dy;
              }
              ..onEnd = (_) {
                if (_dragDy.abs() > 20) _direction(_dragDy < 0 ? 1 : -1);
              },
          ),
        },
        child: interactive,
      );
    }
    if (canControl && d.type == DeviceType.dimmer) {
      // Ściemniacz: przeciągnięcie w bok ustawia jasność (także palcem).
      final inner = interactive;
      interactive = LayoutBuilder(
        builder: (context, box) => GestureDetector(
          onHorizontalDragStart: (e) => setState(() => _dragBrightness = e.localPosition.dx / box.maxWidth * 100),
          onHorizontalDragUpdate: (e) =>
              setState(() => _dragBrightness = (e.localPosition.dx / box.maxWidth * 100).clamp(1, 100)),
          onHorizontalDragEnd: (_) {
            final v = _dragBrightness?.round();
            setState(() => _dragBrightness = null);
            if (v != null) _send(DeviceCommand.setBrightness(v));
          },
          child: inner,
        ),
      );
    }

    final tile = Card(
      color: base,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: hc ? BorderSide(color: scheme.outline, width: 2) : BorderSide.none,
      ),
      child: CallbackShortcuts(
        bindings: {
          if (canControl && motionType) const SingleActivator(LogicalKeyboardKey.arrowUp): () => _direction(1),
          if (canControl && motionType) const SingleActivator(LogicalKeyboardKey.arrowDown): () => _direction(-1),
        },
        child: interactive,
      ),
    );

    return Semantics(
      container: true,
      button: true,
      label: d.name,
      value: status,
      hint: hint,
      customSemanticsActions: canControl && motionType
          ? {
              CustomSemanticsAction(label: l.actionOpen): () => _direction(1),
              CustomSemanticsAction(label: l.actionClose): () => _direction(-1),
            }
          : null,
      child: widget.fill ? SizedBox.expand(child: tile) : SizedBox(height: LiveTile.height, child: tile),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600)),
    );
  }
}

/// Lamele bramy garażowej / rolety opuszczone w [closed] (0–1).
class _Slats extends StatelessWidget {
  const _Slats({required this.closed, required this.color, this.thin = false, this.outline});
  final double closed;
  final Color color;
  final bool thin;
  final Color? outline;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _SlatsPainter(closed, color, thin, outline));
}

class _SlatsPainter extends CustomPainter {
  _SlatsPainter(this.closed, this.color, this.thin, this.outline);
  final double closed;
  final Color color;
  final bool thin;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height * closed.clamp(0.0, 1.0);
    if (h <= 0) return;
    final slat = thin ? 9.0 : 15.0;
    const gap = 3.0;
    final fill = Paint()..color = color;
    final edge = Paint()
      ..color = outline ?? Color.alphaBlend(Colors.black.withValues(alpha: 0.08), color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = outline == null ? 1 : 1.5;
    // Lamele przesuwają się razem z bramą (dolna krawędź w h).
    for (var bottom = h; bottom > -slat; bottom -= slat + gap) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTRB(6, math.max(0, bottom - slat), size.width - 6, bottom),
        const Radius.circular(4),
      );
      canvas.drawRRect(r, fill);
      canvas.drawRRect(r, edge);
    }
    // Dolna listwa bramy.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(4, h - 3, size.width - 4, h), const Radius.circular(2)),
      Paint()..color = Color.alphaBlend(Colors.black.withValues(alpha: 0.18), color),
    );
  }

  @override
  bool shouldRepaint(_SlatsPainter o) => o.closed != closed || o.color != color || o.thin != thin || o.outline != outline;
}

/// Brama przesuwna: przęsła wysuwają się od lewej na [closed] (0–1) szerokości.
class _Fence extends StatelessWidget {
  const _Fence({required this.closed, required this.color, this.outline});
  final double closed;
  final Color color;
  final Color? outline;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _FencePainter(closed, color, outline));
}

class _FencePainter extends CustomPainter {
  _FencePainter(this.closed, this.color, this.outline);
  final double closed;
  final Color color;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * closed.clamp(0.0, 1.0);
    if (w <= 0) return;
    const bar = 10.0, gap = 6.0;
    final fill = Paint()..color = color;
    final rail = Paint()..color = Color.alphaBlend(Colors.black.withValues(alpha: 0.12), color);
    // Szczeble jadą razem z bramą (prawa krawędź w w).
    for (var right = w; right > -bar; right -= bar + gap) {
      final r = RRect.fromRectAndRadius(Rect.fromLTRB(math.max(0, right - bar), 34, right, size.height - 8), const Radius.circular(3));
      canvas.drawRRect(r, fill);
      if (outline != null) {
        canvas.drawRRect(r, Paint()
          ..color = outline!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
      }
    }
    canvas.drawRect(Rect.fromLTRB(0, 44, w, 50), rail);
    canvas.drawRect(Rect.fromLTRB(0, size.height - 30, w, size.height - 24), rail);
  }

  @override
  bool shouldRepaint(_FencePainter o) => o.closed != closed || o.color != color || o.outline != outline;
}
