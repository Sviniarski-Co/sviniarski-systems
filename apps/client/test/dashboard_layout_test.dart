import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/domain/device.dart';
import 'package:sviniarski_systems/domain/integration.dart';
import 'package:sviniarski_systems/features/dashboard/dashboard_layout.dart';

Device dev(String id, DeviceType type) =>
    Device(id: id, provider: IntegrationProvider.supla, externalId: id, name: id, type: type);

void main() {
  test('nowe urządzenia trafiają w wolne miejsca, bez nachodzenia', () {
    // Termometr: zwykły kafelek, 3 kolumny szerokości.
    final devices = [for (var i = 0; i < 5; i++) dev('$i', DeviceType.thermometer)];
    final layout = DashboardGrid.arrange(devices, const {});
    final rects = layout.values.toList();
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse, reason: '${rects[i]} vs ${rects[j]}');
      }
    }
    // 4 kafelki po 3 kolumny w pierwszym rzędzie, piąty niżej.
    expect([for (final r in rects.take(4)) r.x], [0, 3, 6, 9]);
    expect(rects[4].x, 0);
    expect(rects[4].y, greaterThan(0));
  });

  test('żywe kafelki (brama, światło) są kompaktowe: 2 × 3', () {
    expect(DashboardGrid.defaultSize(dev('g', DeviceType.gate)), const TileRect(0, 0, 2, 3));
    expect(DashboardGrid.defaultSize(dev('l', DeviceType.light)), const TileRect(0, 0, 2, 3));
  });

  test('upuszczenie na inny kafelek spycha go (kaskadowo) w dół', () {
    const a = TileRect(0, 0, 3, 3), b = TileRect(0, 3, 3, 3), c = TileRect(0, 6, 3, 3);
    final out = DashboardGrid.place({'a': a, 'b': b, 'c': c}, 'x', const TileRect(0, 3, 3, 2));
    expect(out['a'], a); // nad nim — bez zmian
    expect(out['x'], const TileRect(0, 3, 3, 2));
    expect(out['b']!.y, 5); // pod upuszczonym
    expect(out['c']!.y, 8); // zepchnięty przez b
  });

  test('pozycja przycinana do siatki i minimalnego rozmiaru', () {
    expect(DashboardGrid.clamp(const TileRect(11, -2, 4, 1)), const TileRect(8, 0, 4, DashboardGrid.minH));
    expect(DashboardGrid.clamp(const TileRect(0, 0, 1, 3)).w, DashboardGrid.minW);
  });

  test('zapis i odczyt z ustawień konta; śmieci odrzucane', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctl = c.read(dashboardLayoutProvider.notifier);
    ctl.save('home', {'d1': const TileRect(1, 2, 3, 4)});
    final json = ctl.toJson();
    expect(json, {
      'home': {
        'd1': [1, 2, 3, 4],
      },
    });
    ctl.applyJson({
      'home': {
        'd1': [1, 2, 3, 4],
        'zle': [1, 2],
        'ujemne': [-1, 0, 3, 3],
      },
      'x': 'nie mapa',
    });
    expect(c.read(dashboardLayoutProvider), {
      'home': {'d1': const TileRect(1, 2, 3, 4)},
    });
  });

  test('wąski ekran: kolejność wiersz po wierszu', () {
    final devices = [dev('a', DeviceType.light), dev('b', DeviceType.light), dev('c', DeviceType.light)];
    final layout = {'a': const TileRect(0, 5, 3, 2), 'b': const TileRect(6, 0, 3, 2), 'c': const TileRect(0, 0, 3, 2)};
    expect(DashboardGrid.ordered(devices, layout).map((d) => d.id), ['c', 'b', 'a']);
  });
}
