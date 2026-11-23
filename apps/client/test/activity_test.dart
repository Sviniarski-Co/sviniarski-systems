import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/domain/home.dart';
import 'package:sviniarski_systems/l10n/gen/app_localizations.dart';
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
    final fresh = newNoticeEvents(act(before), act(after), 'me', now: now);
    expect(fresh.map((e) => e.id), [3]);
  });

  test('pierwsze wczytanie historii nie zasypuje powiadomieniami', () {
    expect(newNoticeEvents(null, act([ev(1, 'command', actor: 'anna')]), 'me', now: now), isEmpty);
  });

  test('dołączenie do innego domu nie pokazuje jego starej historii', () {
    final ownHome = act(const [], 'moj');
    final joined = act([
      for (var i = 50; i > 0; i--) ev(i, 'command', actor: 'wlasciciel', home: 'jego', ago: const Duration(hours: 4)),
    ], 'jego');
    expect(newNoticeEvents(ownHome, joined, 'me', now: now), isEmpty);
  });

  test('akcja sprzed 3 minut już nie wyskakuje, sprzed 30 sekund tak', () {
    final fresh = newNoticeEvents(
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
    final fresh = newNoticeEvents(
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
    final fresh = newNoticeEvents(act(const []), act(burst), 'me', now: now);
    expect(fresh.map((e) => e.id), [15]);
  });

  test('różne urządzenia i osoby to osobne powiadomienia, w kolejności zdarzeń', () {
    final fresh = newNoticeEvents(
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

  test('dołączenie nowego domownika: powiadomienie u pozostałych, nie u niego', () {
    final joined = act([ev(7, 'member_joined', actor: 'nowy')]);
    expect(newNoticeEvents(act(const []), joined, 'me', now: now).map((e) => e.id), [7]);
    expect(newNoticeEvents(act(const []), joined, 'nowy', now: now), isEmpty);
  });

  test('zmiany ustawień i stany nie wyskakują', () {
    final fresh = newNoticeEvents(
      act(const []),
      act([ev(3, 'room_renamed', actor: 'anna'), ev(2, 'state_changed'), ev(1, 'invite_created', actor: 'anna')]),
      'me',
      now: now,
    );
    expect(fresh, isEmpty);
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

  group('domownicy', () {
    final l = lookupAppLocalizations(const Locale('pl'));
    ActivityEvent member(int id, String kind, {required String actor, required String user, String? to}) => ActivityEvent(
          id: id,
          homeId: 'h',
          kind: kind,
          actorId: actor,
          payload: {'user': user, 'name': 'Anna', 'to': ?to},
          createdAt: now,
        );
    const members = {
      'admin': Member(userId: 'admin', role: HomeRole.owner, displayName: 'Krzysztof'),
      'anna': Member(userId: 'anna', role: HomeRole.member, displayName: 'Anna'),
    };

    test('opuszczenie a usunięcie przez administratora', () {
      final left = member(1, 'member_removed', actor: 'anna', user: 'anna');
      final kicked = member(2, 'member_removed', actor: 'admin', user: 'anna');
      expect(left.isSelfLeave, isTrue);
      expect(kicked.isSelfLeave, isFalse);
      expect(noticeFor(l, left, const {}, members).what, l.noticeMemberLeft);
      final k = noticeFor(l, kicked, const {}, members);
      expect(k.who, 'Krzysztof');
      expect(k.what, l.noticeMemberRemoved('Anna'));
    });

    test('zmiana roli: inaczej dla zainteresowanej osoby, inaczej dla reszty', () {
      final e = member(3, 'member_role_changed', actor: 'admin', user: 'anna', to: 'admin');
      expect(noticeFor(l, e, const {}, members, me: 'anna').what, l.noticeYourRole(l.roleAdmin));
      expect(noticeFor(l, e, const {}, members, me: 'bartek').what, l.noticeRoleChanged('Anna', l.roleAdmin));
      // Każda strona dostaje powiadomienie — także administrator (autor).
      expect(newNoticeEvents(act(const []), act([e]), 'anna', now: now), hasLength(1));
      expect(newNoticeEvents(act(const []), act([e]), 'bartek', now: now), hasLength(1));
      expect(newNoticeEvents(act(const []), act([e]), 'admin', now: now), hasLength(1));
      expect(noticeFor(l, e, const {}, members, me: 'admin').what, l.noticeYouChangedRole('Anna', l.roleAdmin));
    });

    test('zmiana nazwy domu: wszyscy, autor po swojemu', () {
      final e = ActivityEvent(
          id: 9, homeId: 'h', kind: 'home_renamed', actorId: 'admin', payload: const {'from': 'Dom', 'to': 'Willa'}, createdAt: now);
      expect(newNoticeEvents(act(const []), act([e]), 'admin', now: now), hasLength(1));
      expect(newNoticeEvents(act(const []), act([e]), 'anna', now: now), hasLength(1));
      expect(noticeFor(l, e, const {}, members, me: 'admin').what, l.noticeYouRenamedHome('Willa'));
      expect(noticeFor(l, e, const {}, members, me: 'anna').what, l.noticeHomeRenamed('Willa'));
    });

    test('usunięcie przez administratora: on też dostaje powiadomienie', () {
      final kicked = member(10, 'member_removed', actor: 'admin', user: 'anna');
      expect(newNoticeEvents(act(const []), act([kicked]), 'admin', now: now), hasLength(1));
      expect(noticeFor(l, kicked, const {}, members, me: 'admin').what, l.noticeYouRemoved('Anna'));
      // Samodzielne opuszczenie: autor ma osobną kartę „Opuściłeś(-aś)…”.
      final left = member(11, 'member_removed', actor: 'anna', user: 'anna');
      expect(newNoticeEvents(act(const []), act([left]), 'anna', now: now), isEmpty);
      expect(newNoticeEvents(act(const []), act([left]), 'admin', now: now), hasLength(1));
    });

    test('Historia: domownicy w osobnej zakładce', () {
      expect(member(4, 'member_joined', actor: 'anna', user: 'anna').isAboutPeople, isTrue);
      expect(ev(5, 'invite_created', actor: 'admin').isAboutPeople, isTrue);
      expect(ev(6, 'command', actor: 'anna').isAboutPeople, isFalse);
      expect(ev(7, 'room_renamed', actor: 'anna').isAboutPeople, isFalse);
    });
  });
}
