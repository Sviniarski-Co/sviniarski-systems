import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/home_context.dart';
import '../../domain/device.dart';
import '../../l10n/gen/app_localizations.dart';
import '../devices/device_tile.dart';
import 'dashboard_layout.dart';

/// Pulpit jako „płótno”: kafelki w siatce z przyciąganiem. W trybie edycji
/// przeciągasz kafelek w dowolne miejsce i zmieniasz jego rozmiar (róg).
/// Na wąskim ekranie kafelki układają się w kolumnach w zapisanej kolejności.
class DashboardCanvas extends ConsumerStatefulWidget {
  const DashboardCanvas({super.key, required this.devices, this.header});
  final List<Device> devices;

  /// Nagłówek sekcji — przycisk „Edytuj układ” stoi obok niego.
  final Widget? header;

  /// Poniżej tej szerokości — zwykła siatka (telefon).
  static const minCanvasWidth = 640.0;

  @override
  ConsumerState<DashboardCanvas> createState() => _DashboardCanvasState();
}

class _DashboardCanvasState extends ConsumerState<DashboardCanvas> {
  bool _editing = false;

  // Przeciąganie / zmiana rozmiaru: kafelek, punkt startu i przesunięcie w pikselach.
  String? _activeId;
  bool _resizing = false;
  Offset _delta = Offset.zero;

  String get _homeId => ref.read(currentHomeProvider)?.id ?? '';

  Map<String, TileRect> _layout() {
    final saved = ref.watch(dashboardLayoutProvider)[ref.watch(currentHomeProvider)?.id ?? ''] ?? const {};
    return DashboardGrid.arrange(widget.devices, saved);
  }

  void _save(Map<String, TileRect> layout) => ref.read(dashboardLayoutProvider.notifier).save(_homeId, layout);

  /// Pozycja kafelka po przeciągnięciu/zmianie rozmiaru, przyciągnięta do siatki.
  TileRect _snapped(TileRect r, double colPitch, double rowPitch) {
    final dx = (_delta.dx / colPitch).round();
    final dy = (_delta.dy / rowPitch).round();
    return DashboardGrid.clamp(_resizing ? r.copyWith(w: r.w + dx, h: r.h + dy) : r.copyWith(x: r.x + dx, y: r.y + dy));
  }

  void _start(String id, {required bool resize}) => setState(() {
        _activeId = id;
        _resizing = resize;
        _delta = Offset.zero;
      });

  void _end(Map<String, TileRect> layout, double colPitch, double rowPitch) {
    final id = _activeId;
    if (id != null && layout[id] != null) {
      _save(DashboardGrid.place(layout, id, _snapped(layout[id]!, colPitch, rowPitch)));
    }
    setState(() {
      _activeId = null;
      _delta = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final layout = _layout();

    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= DashboardCanvas.minCanvasWidth;
      final headerRow = Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            Expanded(child: widget.header ?? const SizedBox.shrink()),
            if (wide && _editing) ...[
              TextButton.icon(
                onPressed: () => ref.read(dashboardLayoutProvider.notifier).reset(_homeId),
                icon: const Icon(Icons.restart_alt),
                label: Text(l.layoutReset),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => setState(() => _editing = false),
                icon: const Icon(Icons.check),
                label: Text(l.layoutDone),
              ),
            ] else if (wide)
              OutlinedButton.icon(
                onPressed: () => setState(() => _editing = true),
                icon: const Icon(Icons.dashboard_customize_outlined),
                label: Text(l.layoutEdit),
              ),
          ],
        ),
      );

      if (!wide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [headerRow, DeviceGrid(devices: DashboardGrid.ordered(widget.devices, layout))],
        );
      }

      const cols = DashboardGrid.columns, gap = DashboardGrid.gap, rowH = DashboardGrid.rowHeight;
      final colW = (box.maxWidth - gap * (cols - 1)) / cols;
      final colPitch = colW + gap, rowPitch = rowH + gap;
      Rect px(TileRect r) => Rect.fromLTWH(r.x * colPitch, r.y * rowPitch, r.w * colPitch - gap, r.h * rowPitch - gap);

      final active = _activeId == null ? null : layout[_activeId];
      final ghost = active == null ? null : _snapped(active, colPitch, rowPitch);
      // Podgląd: gdzie wylądują pozostałe kafelki po upuszczeniu.
      final preview = ghost == null ? layout : DashboardGrid.place(layout, _activeId!, ghost);
      final rows = preview.values.fold<int>(0, (m, r) => math.max(m, r.bottom)) + (_editing ? 3 : 0);
      final animate = !MediaQuery.of(context).disableAnimations;

      Widget tile(Device d) {
        final r = layout[d.id]!;
        final isActive = d.id == _activeId;
        // Aktywny kafelek podąża za kursorem; pozostałe pokazują miejsce po upuszczeniu.
        var rect = isActive ? px(r) : px(preview[d.id]!);
        if (isActive) {
          rect = _resizing
              ? Rect.fromLTWH(rect.left, rect.top, math.max(colW, rect.width + _delta.dx), math.max(rowH, rect.height + _delta.dy))
              : rect.shift(_delta);
        }
        final content = DeviceTile(key: ValueKey(d.id), device: d, fill: true);
        final child = !_editing
            ? content
            : Stack(
                fit: StackFit.expand,
                children: [
                  // W trybie edycji kafelek się nie przełącza — tylko przesuwa.
                  IgnorePointer(child: content),
                  MouseRegion(
                    cursor: isActive && !_resizing ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (_) => _start(d.id, resize: false),
                      onPanUpdate: (e) => setState(() => _delta += e.delta),
                      onPanEnd: (_) => _end(layout, colPitch, rowPitch),
                      onPanCancel: () => _end(layout, colPitch, rowPitch),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.primary.withValues(alpha: isActive ? 0.9 : 0.45), width: 2),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeDownRight,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => _start(d.id, resize: true),
                        onPanUpdate: (e) => setState(() => _delta += e.delta),
                        onPanEnd: (_) => _end(layout, colPitch, rowPitch),
                        onPanCancel: () => _end(layout, colPitch, rowPitch),
                        child: Semantics(
                          label: l.layoutResize,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(10),
                                bottomRight: Radius.circular(14),
                              ),
                            ),
                            child: Icon(Icons.open_in_full, size: 16, color: scheme.onPrimary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
        return AnimatedPositioned(
          key: ValueKey('pos-${d.id}'),
          duration: isActive || !animate ? Duration.zero : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          left: rect.left,
          top: rect.top,
          width: rect.width,
          height: rect.height,
          child: child,
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          headerRow,
          if (_editing)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(l.layoutHint, style: TextStyle(color: scheme.onSurfaceVariant)),
            ),
          SizedBox(
            height: math.max(rowPitch, rows * rowPitch - gap),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (_editing)
                  Positioned.fill(child: CustomPaint(painter: _GridPainter(colPitch, rowPitch, colW, rowH, scheme.outlineVariant))),
                if (ghost != null)
                  Positioned.fromRect(
                    rect: px(ghost),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: scheme.primary.withValues(alpha: 0.6)),
                      ),
                    ),
                  ),
                // Aktywny kafelek na wierzchu.
                for (final d in widget.devices.where((d) => d.id != _activeId)) tile(d),
                for (final d in widget.devices.where((d) => d.id == _activeId)) tile(d),
              ],
            ),
          ),
        ],
      );
    });
  }
}

/// Delikatne pola siatki w trybie edycji.
class _GridPainter extends CustomPainter {
  _GridPainter(this.colPitch, this.rowPitch, this.colW, this.rowH, this.color);
  final double colPitch, rowPitch, colW, rowH;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.35);
    for (var y = 0.0; y + rowH <= size.height + 0.5; y += rowPitch) {
      for (var x = 0.0; x + colW <= size.width + 0.5; x += colPitch) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, colW, rowH), const Radius.circular(8)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.colPitch != colPitch || old.rowPitch != rowPitch || old.color != color || old.colW != colW;
}
