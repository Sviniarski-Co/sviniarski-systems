import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/device.dart';

/// Pozycja kafelka na Pulpicie w siatce [DashboardGrid.columns] kolumn
/// (x, w w kolumnach; y, h w wierszach).
@immutable
class TileRect {
  const TileRect(this.x, this.y, this.w, this.h);
  final int x, y, w, h;

  int get right => x + w;
  int get bottom => y + h;

  bool overlaps(TileRect o) => x < o.right && o.x < right && y < o.bottom && o.y < bottom;

  TileRect copyWith({int? x, int? y, int? w, int? h}) => TileRect(x ?? this.x, y ?? this.y, w ?? this.w, h ?? this.h);

  List<int> toJson() => [x, y, w, h];

  static TileRect? fromJson(Object? j) {
    if (j is! List || j.length != 4 || j.any((v) => v is! num)) return null;
    final v = [for (final n in j) (n as num).toInt()];
    if (v[0] < 0 || v[1] < 0 || v[2] < 1 || v[3] < 1) return null;
    return TileRect(v[0], v[1], v[2], v[3]);
  }

  @override
  bool operator ==(Object other) => other is TileRect && other.x == x && other.y == y && other.w == w && other.h == h;

  @override
  int get hashCode => Object.hash(x, y, w, h);

  @override
  String toString() => 'TileRect($x, $y, $w, $h)';
}

/// Siatka Pulpitu: zasady rozmieszczania kafelków (czyste funkcje — testowalne).
abstract final class DashboardGrid {
  static const columns = 12;
  static const rowHeight = 44.0;
  static const gap = 12.0;
  static const minW = 2;
  static const minH = 2;

  /// Domyślny rozmiar kafelka wg typu (tak, by mieścił swoje kontrolki).
  static TileRect defaultSize(Device d) {
    if (const {
      DeviceType.gate,
      DeviceType.garageDoor,
      DeviceType.rollerShutter,
      DeviceType.light,
      DeviceType.socket,
      DeviceType.switchRelay,
      DeviceType.dimmer,
      DeviceType.rgbLight,
    }.contains(d.type)) {
      return const TileRect(0, 0, 2, 3);
    }
    final px = switch (d.type) {
      DeviceType.gate || DeviceType.garageDoor || DeviceType.rollerShutter => 215.0,
      DeviceType.dimmer || DeviceType.rgbLight => 150.0,
      DeviceType.energyMeter => 140.0,
      DeviceType.thermostat => 165.0,
      DeviceType.thermometer || DeviceType.humidity => 120.0,
      DeviceType.sensor => 95.0,
      DeviceType.camera => 250.0,
      _ => 110.0,
    };
    final h = ((px + gap + 8) / (rowHeight + gap)).ceil();
    return TileRect(0, 0, d.type == DeviceType.camera ? 4 : 3, math.max(minH, h));
  }

  /// Pierwsze wolne miejsce (od góry, od lewej) dla kafelka [w]×[h].
  static TileRect firstFree(Iterable<TileRect> taken, int w, int h) {
    for (var y = 0;; y++) {
      for (var x = 0; x + w <= columns; x++) {
        final r = TileRect(x, y, w, h);
        if (!taken.any(r.overlaps)) return r;
      }
    }
  }

  /// Wstawia [rect] dla [id]; kafelki, na które najechał, zjeżdżają niżej
  /// (kaskadowo), więc nic na siebie nie nachodzi. Reszta zostaje na miejscu.
  static Map<String, TileRect> place(Map<String, TileRect> layout, String id, TileRect rect) {
    final out = Map<String, TileRect>.of(layout)..[id] = clamp(rect);
    final queue = [id];
    while (queue.isNotEmpty) {
      final moved = queue.removeAt(0);
      final r = out[moved]!;
      // Od najwyżej położonych — przesuwamy tuż pod przesunięty kafelek.
      final hits = out.entries.where((e) => e.key != moved && e.value.overlaps(r)).toList()
        ..sort((a, b) => a.value.y.compareTo(b.value.y));
      for (final e in hits) {
        out[e.key] = e.value.copyWith(y: r.bottom);
        queue.add(e.key);
      }
    }
    return out;
  }

  static TileRect clamp(TileRect r) {
    final w = r.w.clamp(minW, columns);
    return TileRect(r.x.clamp(0, columns - w), math.max(0, r.y), w, math.max(minH, r.h));
  }

  /// Pełny układ dla [devices]: zapisane pozycje + nowe urządzenia w wolnych miejscach.
  static Map<String, TileRect> arrange(List<Device> devices, Map<String, TileRect> saved) {
    var out = <String, TileRect>{};
    for (final d in devices) {
      final r = saved[d.id];
      if (r != null) out = place(out, d.id, r);
    }
    for (final d in devices) {
      if (out.containsKey(d.id)) continue;
      final size = defaultSize(d);
      out[d.id] = firstFree(out.values, size.w, size.h);
    }
    return out;
  }

  /// Kolejność do widoku listy (wąski ekran): wiersz po wierszu.
  static List<Device> ordered(List<Device> devices, Map<String, TileRect> layout) {
    final list = [...devices];
    list.sort((a, b) {
      final ra = layout[a.id], rb = layout[b.id];
      if (ra == null || rb == null) return 0;
      return ra.y != rb.y ? ra.y.compareTo(rb.y) : ra.x.compareTo(rb.x);
    });
    return list;
  }
}

/// Zapisane układy Pulpitu: dom → urządzenie → pozycja. Należą do konta
/// (zapis razem z ustawieniami wyglądu w profilu — preferences_sync.dart).
class DashboardLayoutController extends Notifier<Map<String, Map<String, TileRect>>> {
  @override
  Map<String, Map<String, TileRect>> build() => const {};

  void save(String homeId, Map<String, TileRect> layout) => state = {...state, homeId: Map.unmodifiable(layout)};

  void reset(String homeId) => state = {...state}..remove(homeId);

  Map<String, Object?> toJson() => {
        for (final h in state.entries) h.key: {for (final t in h.value.entries) t.key: t.value.toJson()},
      };

  void applyJson(Object? json) {
    if (json is! Map) {
      state = const {};
      return;
    }
    state = {
      for (final h in json.entries)
        if (h.key is String && h.value is Map)
          h.key as String: {
            for (final t in (h.value as Map).entries)
              if (t.key is String && TileRect.fromJson(t.value) != null) t.key as String: TileRect.fromJson(t.value)!,
          },
    };
  }
}

final dashboardLayoutProvider =
    NotifierProvider<DashboardLayoutController, Map<String, Map<String, TileRect>>>(DashboardLayoutController.new);
