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
import '../integrations/provider_logo.dart';
import '../shared/labels.dart';
import 'camera_view.dart';
import 'device_controls.dart';
import 'device_glyph.dart';
import 'device_history_sheet.dart';
import 'device_tile.dart';

/// Kolor „zamknięte / bezpiecznie”.
const _safe = Color(0xFF2E8B57);

/// Jeden kafelek dla każdego urządzenia, z każdego systemu (Supla, eWeLink,
/// kolejne): zawsze ten sam rozmiar, różni się tylko środkiem.
///
///  ┌───────────────────┐
///  │ ┌────┐ Nazwa      │  animowana scena (własne rysunki) + nazwa
///  │ │ ▣▣ │ Stan       │  stan: otwarte / zamyka się… / włączone
///  │ └────┘            │
///  │ ⓢ System      ⋮   │  ikona i nazwa systemu
///  │        45 %       │  procent otwarcia / jasność / pomiar
///  │    [ Zamknij ]    │  przycisk zmiany stanu
///  └───────────────────┘
///
/// Dotknięcie kafelka = historia działań i stanów czujnika.
/// Przytrzymanie = szczegóły urządzenia.
class LiveTile extends ConsumerStatefulWidget {
  const LiveTile({super.key, required this.device});
  final Device device;

  /// Stały rozmiar kafelka — taki sam na telefonie i na komputerze.
  static const width = 172.0;
  static const height = 204.0;

  @override
  ConsumerState<LiveTile> createState() => _LiveTileState();
}

class _LiveTileState extends ConsumerState<LiveTile> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) {
    if (mounted) setState(() {});
  });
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

  /// Główny przycisk: następny krok (w górę → stop → w dół → stop),
  /// włącz / wyłącz, otwórz…
  void _primary() {
    final now = DateTime.now();
    switch (d.type) {
      case DeviceType.gate || DeviceType.garageDoor:
        _send(const DeviceCommand.openClose());
      case DeviceType.rollerShutter:
        if (d.capabilities.contains('step')) {
          _send(const DeviceCommand.stepByStep());
        } else {
          final m = motionOf(ref.read(motionRegistryProvider), ref.read(travelTimesProvider), d);
          if (m.movingAt(now)) {
            _send(const DeviceCommand.stop());
          } else {
            _send(DeviceCommand.setPosition(m.openAt(now) > 0.5 ? 0 : 100));
          }
        }
      case DeviceType.lock:
        _send(const DeviceCommand.open());
      case DeviceType.valve:
        _send(d.closed == false ? const DeviceCommand.close() : const DeviceCommand.open());
      case DeviceType.camera:
        _togglePeek();
      default:
        _send(const DeviceCommand.toggle());
    }
  }

  void _togglePeek() {
    final peek = ref.read(cameraPeekProvider.notifier);
    ref.read(cameraPeekProvider)[d.id] == null ? peek.show(d.id) : peek.hide(d.id);
  }

  /// Wybór kierunku (strzałki, czytnik ekranu).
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
        final m = motionOf(ref.read(motionRegistryProvider), ref.read(travelTimesProvider), d);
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
    ref.watch(travelTimesProvider);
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
    final now = DateTime.now();
    final motionType = hasMotion(d.type);
    final peekAt = ref.watch(cameraPeekProvider)[d.id];

    // ── Ruch bramy / rolety ──
    double open = 0;
    var dir = 0;
    var known = true;
    var next = 0;
    if (motionType) {
      final m = motionOf(ref.read(motionRegistryProvider), ref.read(travelTimesProvider), d);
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

    final view = describeTile(l, d, open: open, dir: dir, known: known, next: next, peek: peekAt != null);
    final statusColor = switch (view.tone) {
      TileTone.muted => scheme.onSurfaceVariant,
      TileTone.safe => _safe,
      TileTone.active => scheme.primary,
      TileTone.alert => scheme.error,
    };
    final active = view.tone == TileTone.active || view.tone == TileTone.alert;
    final status = d.online ? view.status : l.deviceOffline;

    // ── Wygląd ──
    final base = scheme.surfaceContainerLowest;
    final squareColor = active
        ? Color.alphaBlend(statusColor.withValues(alpha: hc ? 0.3 : 0.14), base)
        : scheme.surfaceContainerHigh;
    final ink = hc ? scheme.onSurface : Color.alphaBlend(scheme.onSurface.withValues(alpha: 0.72), squareColor);

    Widget glyph = DecoratedBox(
      decoration: BoxDecoration(
        color: squareColor,
        borderRadius: BorderRadius.circular(16),
        border: hc ? Border.all(color: scheme.outline, width: 2) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: DeviceGlyph(
          type: d.type,
          level: view.level,
          ink: ink,
          accent: statusColor == scheme.onSurfaceVariant ? scheme.primary : statusColor,
          kind: d.kind,
          lightColor: d.type == DeviceType.rgbLight && d.isOn && d.color != null ? hexColor(d.color) : null,
          moving: dir != 0,
          alert: d.detected == true,
        ),
      ),
    );
    glyph = ExcludeSemantics(child: SizedBox.square(dimension: 58, child: glyph));

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        glyph,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                d.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
              ),
              const SizedBox(height: 3),
              Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelMedium?.copyWith(
                  color: d.online ? statusColor : scheme.error,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final system = Row(
      children: [
        ProviderLogo(provider: d.provider, size: 14),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            d.provider.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        if (d.isFavorite)
          Icon(Icons.star_rounded, size: 16, color: scheme.primary, semanticLabel: l.favoriteRemove),
        if (d.cameraId != null && d.type != DeviceType.camera)
          _MiniButton(
            tooltip: l.cameraShow,
            icon: peekAt == null ? Icons.videocam_outlined : Icons.videocam_off_outlined,
            onPressed: _togglePeek,
          ),
        if (canManage) DeviceMenu(device: d),
      ],
    );

    final value = view.value == null
        ? const SizedBox.shrink()
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      view.value!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (view.caption != null) ...[
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        view.caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ],
              ),
              if (view.bar != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: view.bar,
                      minHeight: 4,
                      color: statusColor == scheme.onSurfaceVariant ? scheme.primary : statusColor,
                      backgroundColor: scheme.surfaceContainerHigh,
                    ),
                  ),
                ),
            ],
          );

    final button = view.action == null
        ? null
        : SizedBox(
            height: 34,
            width: double.infinity,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                visualDensity: VisualDensity.compact,
                textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              onPressed: (canControl || d.type == DeviceType.camera) ? _primary : null,
              child: Text(view.action!, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          );

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 58, child: header),
          const SizedBox(height: 8),
          SizedBox(height: 28, child: system),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                value,
                if (button != null) ...[const SizedBox(height: 8), button],
              ],
            ),
          ),
        ],
      ),
    );

    final cameraId = d.type == DeviceType.camera ? d.id : d.cameraId;
    final tile = Card(
      margin: EdgeInsets.zero,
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
        child: Stack(
          fit: StackFit.expand,
          children: [
            InkWell(
              onTap: () => showDeviceHistory(context, d),
              onLongPress: () => context.go('/devices/${d.id}'),
              child: content,
            ),
            // Obraz z kamery zamiast górnej części kafelka; przycisk zostaje.
            if (peekAt != null && cameraId != null)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: button == null ? 0 : 54,
                child: ColoredBox(
                  color: Colors.black,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: CameraView(
                          key: ValueKey(peekAt),
                          cameraId: cameraId,
                          autoplay: true,
                          refreshEvery: const Duration(milliseconds: 2500),
                          stopAfter: const Duration(seconds: 30),
                          onFinished: () => ref.read(cameraPeekProvider.notifier).hide(d.id),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: _MiniButton(
                          tooltip: l.cameraShow,
                          icon: Icons.close,
                          color: Colors.white,
                          onPressed: _togglePeek,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      label: d.name,
      value: [status, if (view.value != null) view.value!].join(', '),
      customSemanticsActions: canControl && motionType
          ? {
              CustomSemanticsAction(label: l.actionOpen): () => _direction(1),
              CustomSemanticsAction(label: l.actionClose): () => _direction(-1),
            }
          : null,
      child: tile,
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({required this.tooltip, required this.icon, required this.onPressed, this.color});
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 30,
        height: 28,
        child: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 18,
          color: color,
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon),
        ),
      );
}

enum TileTone { muted, safe, active, alert }

/// Co pokazuje kafelek: stan, scena (0–1), wartość, przycisk.
class TileView {
  const TileView({
    required this.status,
    required this.tone,
    required this.level,
    this.value,
    this.caption,
    this.bar,
    this.action,
  });
  final String status;
  final TileTone tone;
  final double level;
  final String? value;
  final String? caption;
  final double? bar;
  final String? action;
}

/// Treść kafelka dla każdego typu (czysta funkcja — testowalna).
TileView describeTile(
  AppLocalizations l,
  Device d, {
  double open = 0,
  int dir = 0,
  bool known = true,
  int next = 0,
  bool peek = false,
}) {
  switch (d.type) {
    case DeviceType.gate || DeviceType.garageDoor || DeviceType.rollerShutter:
      final shutter = d.type == DeviceType.rollerShutter;
      final pct = (open * 100).round();
      final action = dir != 0 || next == 0
          ? l.actionStop
          : next > 0
              ? l.actionOpen
              : l.actionClose;
      if (!known) {
        return TileView(status: l.liveUnknown, tone: TileTone.muted, level: 0, value: '—', action: l.actionStep);
      }
      final (String status, TileTone tone) = dir > 0
          ? (shutter ? l.liveShutterUp : l.liveOpening, TileTone.active)
          : dir < 0
              ? (shutter ? l.liveShutterDown : l.liveClosing, TileTone.active)
              : pct <= 0
                  ? (shutter ? l.liveShutterClosed : l.liveClosed, TileTone.safe)
                  : pct >= 100
                      ? (shutter ? l.liveShutterOpen : l.liveOpen, TileTone.active)
                      : (l.liveStoppedShort, TileTone.active);
      return TileView(
        status: status,
        tone: tone,
        level: open,
        value: '$pct%',
        caption: l.tileOpenLabel,
        bar: open,
        action: action,
      );

    case DeviceType.light || DeviceType.socket || DeviceType.switchRelay:
      // Przełącznik z czujnikiem (np. sterownik grzejnika) pokazuje też temperaturę.
      return TileView(
        status: d.isOn ? l.deviceOn : l.deviceOff,
        tone: d.isOn ? TileTone.active : TileTone.muted,
        level: d.isOn ? 1 : 0,
        value: d.power != null
            ? fmtPower(d.power!)
            : d.temperature != null
                ? '${fmtNum(d.temperature!)} °C'
                : null,
        action: d.isOn ? l.cmdOff : l.cmdOn,
      );

    case DeviceType.dimmer || DeviceType.rgbLight:
      final b = d.type == DeviceType.rgbLight ? (d.colorBrightness ?? d.brightness ?? 100) : (d.brightness ?? 100);
      return TileView(
        status: d.isOn ? l.deviceOn : l.deviceOff,
        tone: d.isOn ? TileTone.active : TileTone.muted,
        level: d.isOn ? 0.35 + 0.65 * (b / 100).clamp(0.0, 1.0) : 0,
        value: d.isOn ? '$b%' : null,
        caption: d.isOn ? l.brightnessLabel.toLowerCase() : null,
        bar: d.isOn ? b / 100 : null,
        action: d.isOn ? l.cmdOff : l.cmdOn,
      );

    case DeviceType.thermostat:
      return TileView(
        status: d.isOn ? l.deviceOn : l.deviceOff,
        tone: d.isOn ? TileTone.active : TileTone.muted,
        level: d.isOn ? 1 : 0,
        value: d.temperature == null ? null : '${fmtNum(d.temperature!)} °C',
        action: d.isOn ? l.cmdOff : l.cmdOn,
      );

    case DeviceType.lock:
      return TileView(
        status: switch (d.closed) { true => l.liveClosed, false => l.liveOpen, null => l.deviceOnline },
        tone: d.closed == false ? TileTone.active : TileTone.safe,
        level: d.closed == false ? 1 : 0,
        action: l.actionOpen,
      );

    case DeviceType.valve:
      if (d.kind == 'percentage') {
        final v = (d.value ?? 0).clamp(0, 100).toDouble();
        return TileView(
          status: v > 0 ? l.liveOpen : l.liveClosed,
          tone: v > 0 ? TileTone.active : TileTone.safe,
          level: v / 100,
          value: d.value == null ? '—' : '${v.round()}%',
          bar: v / 100,
        );
      }
      return TileView(
        status: switch (d.closed) { true => l.liveClosed, false => l.liveOpen, null => l.deviceOnline },
        tone: d.closed == false ? TileTone.active : TileTone.safe,
        level: d.closed == false ? 1 : 0,
        action: d.closed == false ? l.actionClose : l.actionOpen,
      );

    case DeviceType.thermometer:
      final t = d.temperature;
      return TileView(
        status: d.humidity != null ? l.humidityLabel(d.humidity!.toStringAsFixed(0)) : l.deviceOnline,
        tone: TileTone.muted,
        level: t == null ? 0.5 : ((t + 20) / 60).clamp(0.0, 1.0),
        value: t == null ? '—' : '${fmtNum(t)} °C',
      );

    case DeviceType.humidity:
      final h = d.humidity;
      return TileView(
        status: l.deviceOnline,
        tone: TileTone.muted,
        level: (h ?? 50) / 100,
        value: h == null ? '—' : '${h.round()}%',
      );

    case DeviceType.energyMeter:
      final p = d.power;
      return TileView(
        status: d.energy != null ? fmtEnergy(d.energy!) : l.powerLabel,
        tone: (p ?? 0) > 0 ? TileTone.active : TileTone.muted,
        level: ((p ?? 0) / 3000).clamp(0.0, 1.0),
        value: p == null ? '—' : fmtPower(p),
        caption: null,
      );

    case DeviceType.counter:
      return TileView(
        status: d.cost != null ? '${l.costLabel}: ${fmtNum(d.cost!, digits: 2)} ${d.currency ?? ''}' : l.deviceOnline,
        tone: TileTone.muted,
        level: 0.6,
        value: d.value == null ? '—' : '${fmtNum(d.value!, digits: 2)} ${d.unit ?? ''}'.trim(),
      );

    case DeviceType.sensor:
      if (d.value != null) {
        return TileView(
          status: l.deviceOnline,
          tone: TileTone.muted,
          level: 0.5,
          value: '${fmtNum(d.value!)} ${d.unit ?? ''}'.trim(),
        );
      }
      if (d.detected != null) {
        return TileView(
          status: d.detected! ? l.detectedYes : l.detectedNo,
          tone: d.detected! ? TileTone.alert : TileTone.safe,
          level: d.detected! ? 1 : 0,
        );
      }
      return TileView(
        status: switch (d.closed) { true => l.stateClosed, false => l.stateOpen, null => '—' },
        tone: d.closed == false ? TileTone.active : (d.closed == true ? TileTone.safe : TileTone.muted),
        level: d.closed == false ? 1 : 0,
      );

    case DeviceType.camera:
      return TileView(
        status: d.online ? l.deviceOnline : l.deviceOffline,
        tone: peek ? TileTone.active : TileTone.muted,
        level: peek ? 1 : 0,
        action: l.tileCameraPreview,
      );

    case DeviceType.other:
      return TileView(
        status: d.raw.isEmpty ? l.deviceOnline : l.rawStateCount(d.raw.length),
        tone: TileTone.muted,
        level: 0,
      );
  }
}
