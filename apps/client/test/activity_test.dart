import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/domain/activity.dart';
import 'package:sviniarski_systems/features/history/live_activity_notice.dart';

final now = DateTime(2026, 11, 23, 22, 0);

ActivityEvent ev(
  int id,
  String kind, {
  String? actor,
  String home = 'h',
  String? device,
  String? cmd,
  Duration ago = Duration.zero,
}) =>
    ActivityEvent(
      id: id,
      homeId: home,
      kind: kind,
      actorId: actor,
      deviceId: device,
      payload: {'kind': ?cmd},
      createdAt: now.subtract(ago),
    );

HomeActivity act(List<ActivityEvent> events, [String home = 'h']) => HomeActivity(home, events);

void main() {
  test('kategorie: akcje, stany, zmiany', () {
    expect(ev(1, 'command').category, ActivityCategory.action);
    expect(ev(1, 'scene_run').category, ActivityCategory.action);
    expect(ev(1, 'state_changed').category, ActivityCategory.state);
    expect(ev(1, 'online_changed').category, ActivityCategory.state);
    expect(ev(1, 'room_renamed').category, ActivityCategory.change);
    expect(ev(1, 'member_joined').category, ActivityCategory.change);
  });

  test('powiadomienie tylko o nowych akcjach innych osób', () {
    final before = [ev(2, 'command', actor: 'anna'), ev(1, 'state_changed')];
    final after = [
      ev(6, 'room_created', actor: 'anna'), // zmiana ustawień – bez powiadomienia
      ev(5, 'state_changed'), // czujnik – bez powiadomienia
      ev(4, 'command', actor: 'me'), // własna akcja – bez powiadomienia
      ev(3, 'command', actor: 'anna', device: 'd1', cmd: 'open'), // tak
      ...before,
    ];
    final fresh = othersNewActions(act(before), act(after), 'me', now: now);
    expect(fresh.map((e) => e.id), [3]);
  });

  test('pierwsze wczytanie historii nie zasypuje powiadomieniami', () {
    expect(othersNewActions(null, act([ev(1, 'command', actor: 'anna')]), 'me', now: now), isEmpty);
  });

  test('dołączenie do innego domu nie pokazuje jego starej historii', () {
    final ownHome = act(const [], 'moj');
    final joined = act([
      for (var i = 50; i > 0; i--) ev(i, 'command', actor: 'wlasciciel', home: 'jego', ago: const Duration(hours: 4)),
    ], 'jego');
    expect(othersNewActions(ownHome, joined, 'me', now: now), isEmpty);
  });

  test('akcja sprzed 3 minut już nie wyskakuje, sprzed 30 sekund tak', () {
    final fresh = othersNewActions(
      act(const []),
      act([
        ev(2, 'command', actor: 'anna', device: 'd1', cmd: 'open', ago: const Duration(seconds: 30)),
        ev(1, 'command', actor: 'anna', device: 'd2', cmd: 'open', ago: const Duration(minutes: 3)),
      ]),
      'me',
      now: now,
    );
    expect(fresh.map((e) => e.id), [2]);
  });

  test('stare wpisy, które dotarły później, nie są „właśnie teraz”', () {
    final fresh = othersNewActions(
      act(const []),
      act([ev(9, 'command', actor: 'anna', ago: const Duration(hours: 2))]),
      'me',
      now: now,
    );
    expect(fresh, isEmpty);
  });

  test('seria ruchów suwakiem = jedno powiadomienie z ostatnią wartością', () {
    final burst = [
      for (var i = 15; i > 0; i--)
        ev(i, 'command', actor: 'anna', device: 'd1', cmd: 'set_brightness', ago: Duration(seconds: 15 - i)),
    ];
    final fresh = othersNewActions(act(const []), act(burst), 'me', now: now);
    expect(fresh.map((e) => e.id), [15]);
  });

  test('różne urządzenia i osoby to osobne powiadomienia, w kolejności zdarzeń', () {
    final fresh = othersNewActions(
      act(const []),
      act([
        ev(3, 'command', actor: 'bartek', device: 'd1', cmd: 'open'),
        ev(2, 'scene_run', actor: 'anna'),
        ev(1, 'command', actor: 'anna', device: 'd2', cmd: 'turn_on'),
      ]),
      'me',
      now: now,
    );
    expect(fresh.map((e) => e.id), [1, 2, 3]);
  });

  test('historia: seria zwinięta, różne akcje zostają', () {
    final list = collapseBursts([
      ev(4, 'command', actor: 'anna', device: 'd1', cmd: 'set_brightness'),
      ev(3, 'command', actor: 'anna', device: 'd1', cmd: 'set_brightness', ago: const Duration(seconds: 2)),
      ev(2, 'command', actor: 'anna', device: 'd1', cmd: 'turn_off', ago: const Duration(seconds: 3)),
      ev(1, 'state_changed', ago: const Duration(seconds: 4)),
    ]);
    expect(list.map((e) => e.id), [4, 2, 1]);
  });
}
