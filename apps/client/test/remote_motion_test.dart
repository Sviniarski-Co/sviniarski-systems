import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/data/motion_state.dart';
import 'package:sviniarski_systems/data/remote_motion.dart';
import 'package:sviniarski_systems/domain/activity.dart';
import 'package:sviniarski_systems/domain/device.dart';
import 'package:sviniarski_systems/domain/home.dart';
import 'package:sviniarski_systems/domain/motion.dart';
import 'package:sviniarski_systems/features/history/live_activity_notice.dart';

// Tylko dane testowe — żadne prawdziwe urządzenie nie jest sterowane.
final t0 = DateTime(2026, 11, 29, 11);
DateTime at(double s) => t0.add(Duration(milliseconds: (s * 1000).round()));

ActivityEvent cmd(int id, String kind, {String? client, Map<String, Object?>? motion, String actor = 'me', double ago = 0}) =>
    ActivityEvent(
      id: id,
      homeId: 'h',
      kind: 'command',
      deviceId: 'gate',
      actorId: actor,
      payload: {'kind': kind, 'client': ?client, 'motion': ?motion},
      createdAt: at(-ago),
    );

HomeActivity act(List<ActivityEvent> e) => HomeActivity('h', e);

void main() {
  test('polecenie z innej aplikacji tego samego konta rusza bramę od razu', () {
    final before = act(const []);
    final after = act([cmd(1, 'open', client: 'phone')]);
    final fresh = newRemoteMotionEvents(before, after, client: 'desktop', now: t0);
    expect(fresh.map((e) => e.id), [1]);
    // Aplikacja, która je wysłała, nie powtarza animacji.
    expect(newRemoteMotionEvents(before, after, client: 'phone', now: t0), isEmpty);
    // Pierwsze wczytanie i stare wpisy — nic.
    expect(newRemoteMotionEvents(null, after, client: 'desktop', now: t0), isEmpty);
    expect(
      newRemoteMotionEvents(before, act([cmd(2, 'open', client: 'phone', ago: 600)]), client: 'desktop', now: t0),
      isEmpty,
    );
  });

  test('ten sam procent otwarcia co w aplikacji nadawcy, stop zatrzymuje wszędzie', () {
    final sender = Motion(travel: const Duration(seconds: 20))..observeGate(closed: true, now: t0);
    final other = Motion(travel: const Duration(seconds: 20))..observeGate(closed: true, now: t0);

    applyCommandToMotion(sender, const DeviceCommand.openClose(), t0);
    final hint = motionHint(sender, t0);
    expect(hint, {'dir': 1, 'from': 0.0});

    // Wpis dociera po 1,2 s, ale ruch liczy się od czasu startu z Huba.
    final open = cmd(1, 'open_close', client: 'phone', motion: {...hint, 'at': t0.toUtc().toIso8601String()});
    for (final m in remoteMovesOf(open, const [])) {
      expect(followMove(other, m, at(1.2)), isTrue);
    }
    expect(other.direction, 1);
    expect(other.openAt(at(5)), closeTo(sender.openAt(at(5)), 1e-9));
    expect(other.openAt(at(5)), closeTo(0.25, 1e-9));

    // Stop w 40% na telefonie → komputer zatrzymuje kafelek na 40%.
    applyCommandToMotion(sender, const DeviceCommand.openClose(), at(8));
    final stop = cmd(2, 'open_close', client: 'phone', motion: {...motionHint(sender, at(8)), 'at': at(8).toUtc().toIso8601String()});
    for (final m in remoteMovesOf(stop, const [])) {
      followMove(other, m, at(8.5));
    }
    expect(other.movingAt(at(9)), isFalse);
    expect(other.openAt(at(30)), closeTo(0.4, 1e-9));
    // Następny „Krok” zamyka — tak samo w obu aplikacjach.
    expect(other.nextStep(at(30)), sender.nextStep(at(30)));
  });

  test('bez podpowiedzi ruchu (asystent, starsza wersja) — przewidywany z polecenia', () {
    final m = Motion(travel: const Duration(seconds: 10))..observeGate(closed: true, now: t0);
    for (final move in remoteMovesOf(cmd(1, 'open'), const [])) {
      expect(followMove(m, move, t0), isTrue);
    }
    expect(m.direction, 1);
    for (final move in remoteMovesOf(cmd(2, 'stop'), const [])) {
      followMove(m, move, at(3));
    }
    expect(m.movingAt(at(3)), isFalse);
    expect(m.openAt(at(3)), closeTo(0.3, 1e-9));
  });

  test('scena z innej aplikacji rusza jej bramy i rolety', () {
    const scene = Scene(id: 's1', homeId: 'h', name: 'Wyjazd', actions: [
      SceneAction(deviceId: 'gate', command: DeviceCommand.close()),
      SceneAction(deviceId: 'blind', command: DeviceCommand.setPosition(50)),
    ]);
    final run = ActivityEvent(
      id: 5,
      homeId: 'h',
      kind: 'scene_run',
      actorId: 'anna',
      payload: const {'scene': 's1', 'name': 'Wyjazd'},
      createdAt: t0,
    );
    final moves = remoteMovesOf(run, const [scene]);
    expect(moves.map((m) => (m.deviceId, m.command.kind)), [('gate', 'close'), ('blind', 'set_position')]);
  });

  test('zegar Huba z przyszłości nie przeskakuje ruchu', () {
    final m = Motion(travel: const Duration(seconds: 10));
    m.follow(dir: 1, from: 0, since: at(5), now: t0);
    expect(m.openAt(t0), 0);
    expect(m.openAt(at(2)), closeTo(0.2, 1e-9));
  });

  test('powiadomienie: inna aplikacja tego konta tak, ta sama nie', () {
    expect(noticeIsFor(cmd(1, 'open', client: 'phone'), 'me', client: 'desktop'), isTrue);
    expect(noticeIsFor(cmd(1, 'open', client: 'phone'), 'me', client: 'phone'), isFalse);
    // Bez okna nadawcy (np. asystent) — jak dotąd, bez powiadomienia dla autora.
    expect(noticeIsFor(cmd(1, 'open'), 'me', client: 'desktop'), isFalse);
    expect(noticeIsFor(cmd(1, 'open', actor: 'anna'), 'me', client: 'desktop'), isTrue);
  });
}
