import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import 'camera_view.dart';

String fmtNum(double v, {int digits = 1}) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

String fmtPower(double w) => w.abs() >= 1000 ? '${fmtNum(w / 1000, digits: 2)} kW' : '${w.round()} W';

String fmtEnergy(double kwh) => '${fmtNum(kwh, digits: kwh >= 100 ? 1 : 2)} kWh';

Color hexColor(String? hex, [Color fallback = Colors.white]) {
  final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex ?? '');
  return m == null ? fallback : Color(int.parse('FF${m[1]}', radix: 16));
}

String colorHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Stan bramy/garażu/zamka z czujnika.
String gateStatus(AppLocalizations l, Device d) {
  if (!d.hasSensor || d.closed == null) return l.gateUnknown;
  if (d.closed == true) return l.gateClosed;
  if (d.partiallyClosed == true) return l.gatePartial;
  return l.gateOpen;
}

/// Kontrolki urządzenia – zależą od typu, nie od marki.
/// `large` = wersja na ekran szczegółów.
class DeviceControls extends StatelessWidget {
  const DeviceControls({
    super.key,
    required this.device,
    required this.send,
    this.large = false,
  });

  final Device device;
  final Future<void> Function(DeviceCommand) send;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final big = (large ? text.displaySmall : text.headlineMedium)?.copyWith(fontWeight: FontWeight.w700);
    final d = device;
    final enabled = d.online;

    Widget onOffRow(String label) => Row(
          children: [
            Expanded(child: Text(label, style: muted)),
            Switch(
              value: d.isOn,
              onChanged: enabled
                  ? (v) => send(v ? const DeviceCommand.turnOn() : const DeviceCommand.turnOff())
                  : null,
            ),
          ],
        );

    switch (d.type) {
      // Kafelek: ▶ na żądanie. Szczegóły: na żywo od razu (HD), przez 5 min.
      case DeviceType.camera:
        return large
            ? CameraView(
                cameraId: d.id,
                autoplay: true,
                controls: true,
                refreshEvery: const Duration(seconds: 2),
                stopAfter: const Duration(minutes: 5),
              )
            : CameraView(cameraId: d.id, refreshEvery: const Duration(seconds: 3));

      case DeviceType.light:
      case DeviceType.socket:
      case DeviceType.switchRelay:
      case DeviceType.thermostat:
        final t = d.temperature;
        final h = d.humidity;
        if (t == null && h == null) return onOffRow(d.isOn ? l.deviceOn : l.deviceOff);
        // Np. grzejnik z termometrem: temperatura nad przełącznikiem.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (t != null) Text('${fmtNum(t)} °C', style: big),
            if (h != null) Text(l.humidityLabel(h.toStringAsFixed(0)), style: t == null ? big : muted),
            onOffRow(d.isOn ? l.deviceOn : l.deviceOff),
          ],
        );

      case DeviceType.dimmer:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            onOffRow(d.isOn ? '${l.brightnessLabel} ${d.brightness ?? 100}%' : l.deviceOff),
            PercentSlider(
              label: l.brightnessLabel,
              value: d.isOn ? (d.brightness ?? 100) : 0,
              enabled: enabled,
              onCommit: (v) => send(DeviceCommand.setBrightness(v)),
            ),
          ],
        );

      case DeviceType.rgbLight:
        final color = hexColor(d.color, scheme.primary);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            onOffRow(d.isOn ? '${l.colorLabel} · ${d.colorBrightness ?? 100}%' : l.deviceOff),
            Row(
              children: [
                Semantics(
                  button: true,
                  label: l.chooseColor,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: enabled ? () => _pickColor(context, d, send) : null,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outline, width: 2),
                      ),
                    ),
                  ),
                ),
                if (d.capabilities.contains('brightness')) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: PercentSlider(
                      label: l.brightnessLabel,
                      value: d.brightness ?? 0,
                      enabled: enabled,
                      onCommit: (v) => send(DeviceCommand.setBrightness(v)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );

      case DeviceType.rollerShutter:
        final pos = d.position ?? 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.calibrating ? l.calibrating : l.positionOpen(pos), style: muted),
            PercentSlider(
              label: l.positionOpen(pos),
              value: pos,
              enabled: enabled,
              onCommit: (v) => send(DeviceCommand.setPosition(v)),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.outlined(
                  tooltip: l.actionClose,
                  onPressed: enabled ? () => send(const DeviceCommand.setPosition(0)) : null,
                  icon: const Icon(Icons.keyboard_arrow_down),
                ),
                IconButton.outlined(
                  tooltip: l.actionStop,
                  onPressed: enabled ? () => send(const DeviceCommand.stop()) : null,
                  icon: const Icon(Icons.stop),
                ),
                if (d.capabilities.contains('step'))
                  IconButton.filledTonal(
                    tooltip: '${l.actionStep} – ${l.actionStepHint}',
                    onPressed: enabled ? () => send(const DeviceCommand.stepByStep()) : null,
                    icon: const Icon(Icons.swap_vert),
                  ),
                IconButton.outlined(
                  tooltip: l.actionOpen,
                  onPressed: enabled ? () => send(const DeviceCommand.setPosition(100)) : null,
                  icon: const Icon(Icons.keyboard_arrow_up),
                ),
              ],
            ),
          ],
        );

      case DeviceType.gate:
      case DeviceType.garageDoor:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatusChip(
              label: gateStatus(l, d),
              closed: d.hasSensor ? d.closed : null,
            ),
            const SizedBox(height: 10),
            // Krok = impuls jak przycisk dzwonkowy: otwórz → stop → zamknij → stop.
            FilledButton.tonalIcon(
              onPressed: enabled ? () => _sendWithFeedback(context, send, const DeviceCommand.openClose()) : null,
              icon: const Icon(Icons.swap_vert),
              label: Text(l.actionStep),
            ),
            if (d.hasSensor) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: enabled && d.closed != false
                          ? () => _sendWithFeedback(context, send, const DeviceCommand.open())
                          : null,
                      child: Text(l.actionOpen),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: enabled && d.closed != true
                          ? () => _sendWithFeedback(context, send, const DeviceCommand.close())
                          : null,
                      child: Text(l.actionClose),
                    ),
                  ),
                ],
              ),
            ],
            if (large) ...[
              const SizedBox(height: 8),
              Text(l.actionStepHint, style: muted, textAlign: TextAlign.center),
            ],
          ],
        );

      case DeviceType.lock:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (d.hasSensor) _StatusChip(label: gateStatus(l, d), closed: d.closed),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: enabled ? () => _sendWithFeedback(context, send, const DeviceCommand.open()) : null,
              icon: const Icon(Icons.lock_open),
              label: Text(l.actionOpen),
            ),
          ],
        );

      case DeviceType.valve:
        if (d.kind == 'percentage') {
          return Text(d.value == null ? '—' : '${d.value!.round()}%', style: big);
        }
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: enabled ? () => send(const DeviceCommand.open()) : null,
                child: Text(l.actionOpen),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: enabled ? () => send(const DeviceCommand.close()) : null,
                child: Text(l.actionClose),
              ),
            ),
          ],
        );

      case DeviceType.thermometer:
      case DeviceType.humidity:
        final t = d.temperature;
        final h = d.humidity;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (t != null) Text('${fmtNum(t)} °C', style: big),
            if (h != null) Text(l.humidityLabel(h.toStringAsFixed(0)), style: t == null ? big : muted),
          ],
        );

      case DeviceType.energyMeter:
        final p = d.power;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p == null ? '—' : fmtPower(p), style: big),
            Text(l.powerLabel, style: muted),
            if (d.energy != null) Text('${l.energyTotal}: ${fmtEnergy(d.energy!)}', style: muted),
          ],
        );

      case DeviceType.counter:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.value == null ? '—' : '${fmtNum(d.value!, digits: 2)} ${d.unit ?? ''}', style: big),
            if (d.cost != null) Text('${l.costLabel}: ${fmtNum(d.cost!, digits: 2)} ${d.currency ?? ''}', style: muted),
          ],
        );

      case DeviceType.sensor:
        if (d.value != null) {
          return Text('${fmtNum(d.value!)} ${d.unit ?? ''}', style: big);
        }
        if (d.detected != null) {
          return _StatusChip(label: d.detected! ? l.detectedYes : l.detectedNo, closed: !d.detected!);
        }
        return _StatusChip(
          label: switch (d.closed) {
            true => l.stateClosed,
            false => l.stateOpen,
            null => '—',
          },
          closed: d.closed,
        );

      case DeviceType.other:
        final raw = d.raw;
        return Text(raw.isEmpty ? '—' : l.rawStateCount(raw.length), style: muted);
    }
  }

  static Future<void> _sendWithFeedback(
    BuildContext context,
    Future<void> Function(DeviceCommand) send,
    DeviceCommand c,
  ) async {
    // Bez komunikatu „Wysłano polecenie”: efekt widać na kafelku, a błąd
    // i tak pokazuje się osobno.
    await send(c);
  }

  static Future<void> _pickColor(
    BuildContext context,
    Device d,
    Future<void> Function(DeviceCommand) send,
  ) async {
    final result = await showDialog<(Color, int)>(
      context: context,
      builder: (_) => ColorPickerDialog(
        initial: hexColor(d.color),
        brightness: d.colorBrightness ?? 100,
      ),
    );
    if (result != null) await send(DeviceCommand.setColor(colorHex(result.$1), result.$2));
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.closed});
  final String label;

  /// true = zamknięte (zielony), false = otwarte (bursztyn), null = nieznane.
  final bool? closed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (closed) {
      true => const Color(0xFF2E9E5B),
      false => const Color(0xFFD08A1E),
      null => scheme.onSurfaceVariant,
    };
    return Row(
      children: [
        Icon(
          closed == null ? Icons.help_outline : (closed! ? Icons.lock_outline : Icons.lock_open),
          size: 18,
          color: color,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

/// Wybór koloru: paleta + odcień + jasność koloru.
class ColorPickerDialog extends StatefulWidget {
  const ColorPickerDialog({super.key, required this.initial, required this.brightness});
  final Color initial;
  final int brightness;

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late double _hue = HSVColor.fromColor(widget.initial).hue;
  late double _sat = HSVColor.fromColor(widget.initial).saturation;
  late double _bright = widget.brightness.toDouble();

  static const _presets = [
    Color(0xFFFFFFFF), Color(0xFFFFE0B2), Color(0xFFFF8800), Color(0xFFFF0000),
    Color(0xFFFF00AA), Color(0xFF8800FF), Color(0xFF0044FF), Color(0xFF00C8FF),
    Color(0xFF00FF88), Color(0xFF22CC00), Color(0xFFFFEE00), Color(0xFFC17A4B),
  ];

  Color get _color => HSVColor.fromAHSV(1, _hue, _sat, 1).toColor();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.chooseColor),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 56,
              decoration: BoxDecoration(
                color: _color.withValues(alpha: 0.3 + 0.7 * _bright / 100),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in _presets)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() {
                      final hsv = HSVColor.fromColor(c);
                      _hue = hsv.hue;
                      _sat = hsv.saturation;
                    }),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black26),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(l.colorLabel),
            Slider(
              value: _hue,
              max: 360,
              activeColor: _color,
              onChanged: (v) => setState(() {
                _hue = v;
                if (_sat < 0.2) _sat = 1;
              }),
            ),
            Text(l.brightnessLabel),
            Slider(
              value: _bright,
              max: 100,
              divisions: 20,
              label: '${_bright.round()}%',
              onChanged: (v) => setState(() => _bright = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, (_color, _bright.round())),
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Suwak, który wysyła polecenie dopiero po puszczeniu (nie zalewa API).
class PercentSlider extends StatefulWidget {
  const PercentSlider({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onCommit,
  });

  final String label;
  final int value;
  final bool enabled;
  final ValueChanged<int> onCommit;

  @override
  State<PercentSlider> createState() => _PercentSliderState();
}

class _PercentSliderState extends State<PercentSlider> {
  double? _dragging;

  /// Kilka szybkich kliknięć w suwak = jedno polecenie z ostatnią wartością.
  Timer? _debounce;
  double? _pending;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = (_dragging ?? widget.value.toDouble()).clamp(0, 100).toDouble();
    return Semantics(
      label: widget.label,
      child: Slider(
        value: v,
        max: 100,
        divisions: 20,
        label: '${v.round()}%',
        onChanged: widget.enabled ? (x) => setState(() => _dragging = x) : null,
        onChangeEnd: widget.enabled
            ? (x) {
                setState(() => _pending = x);
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 600), () {
                  final value = _pending;
                  if (!mounted || value == null) return;
                  setState(() {
                    _dragging = null;
                    _pending = null;
                  });
                  widget.onCommit(value.round());
                });
              }
            : null,
      ),
    );
  }
}
