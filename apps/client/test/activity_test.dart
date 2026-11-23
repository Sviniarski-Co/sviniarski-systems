import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/domain/activity.dart';
import 'package:sviniarski_systems/features/history/live_activity_notice.dart';

ActivityEvent ev(int id, String kind, {String? actor}) => ActivityEvent(
      id: id,
      homeId: 'h',
      kind: kind,
      actorId: actor,
      createdAt: DateTime(2026, 11, 23, 12, id),
    );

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
      ev(3, 'command', actor: 'anna'), // tak
      ...before,
    ];
    final fresh = othersNewActions(before, after, 'me');
    expect(fresh.map((e) => e.id), [3]);
  });

  test('pierwsze wczytanie historii nie zasypuje powiadomieniami', () {
    expect(othersNewActions(null, [ev(1, 'command', actor: 'anna')], 'me'), isEmpty);
  });

  test('kilka akcji naraz – w kolejności, w jakiej się wydarzyły', () {
    final fresh = othersNewActions(
      const [],
      [ev(2, 'scene_run', actor: 'anna'), ev(1, 'command', actor: 'bartek')],
      'me',
    );
    expect(fresh.map((e) => e.id), [1, 2]);
  });
}
