import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/domain/motion.dart';

void main() {
  final t0 = DateTime(2026, 11, 27, 12);
  DateTime at(double s) => t0.add(Duration(milliseconds: (s * 1000).round()));

  test('cykl jednego przycisku: w górę → stop → w dół → stop', () {
    final m = Motion(travel: const Duration(seconds: 20))..observeGate(closed: true, now: t0);
    expect(m.openAt(t0), 0);
    expect(m.nextStep(t0), 1);

    m.step(t0); // w górę
    expect(m.direction, 1);
    expect(m.openAt(at(5)), closeTo(0.25, 1e-9));

    m.step(at(5)); // stop w 25%
    expect(m.movingAt(at(6)), isFalse);
    expect(m.openAt(at(30)), closeTo(0.25, 1e-9));
    expect(m.nextStep(at(30)), -1);

    m.step(at(30)); // w dół
    expect(m.direction, -1);
    expect(m.nextStep(at(31)), 0); // następne = stop
    // Po dojechaniu do końca stoi i jest zamknięta.
    expect(m.movingAt(at(40)), isFalse);
    expect(m.openAt(at(40)), 0);
    expect(m.nextStep(at(40)), 1);
  });

  test('po zatrzymaniu następny krok jedzie w przeciwną stronę', () {
    final m = Motion(travel: const Duration(seconds: 10))..observeGate(closed: true, now: t0);
    m.step(t0); // w górę
    m.step(at(4)); // stop 40%
    m.step(at(5)); // w dół
    m.step(at(6)); // stop 30%
    expect(m.openAt(at(6)), closeTo(0.3, 1e-9));
    expect(m.nextStep(at(7)), 1);
  });

  test('czujnik: zamknięcie kończy ruch, otwarcie z pilota animuje otwieranie', () {
    final m = Motion(travel: const Duration(seconds: 10))..observeGate(closed: true, now: t0);
    // Ten sam odczyt nic nie zmienia (czujnik bywa spóźniony względem polecenia).
    m.step(t0);
    m.observeGate(closed: true, now: at(1));
    expect(m.direction, 1);

    m.observeGate(closed: false, now: at(2));
    m.step(at(3)); // stop
    m.step(at(4)); // w dół
    m.observeGate(closed: true, now: at(5)); // czujnik: zamknięta
    expect(m.movingAt(at(5)), isFalse);
    expect(m.openAt(at(5)), 0);

    // Ktoś otworzył pilotem — kafelek pokazuje otwieranie.
    m.observeGate(closed: false, now: at(20));
    expect(m.direction, 1);
  });

  test('pierwszy odczyt ustawia pozycję; brak czujnika = stan nieznany', () {
    expect((Motion(travel: const Duration(seconds: 10))..observeGate(closed: false, now: t0)).openAt(t0), 1);
    expect(
      (Motion(travel: const Duration(seconds: 10))..observeGate(closed: false, partiallyClosed: true, now: t0)).openAt(t0),
      0.5,
    );
    final unknown = Motion(travel: const Duration(seconds: 10))..observeGate(closed: null, now: t0);
    expect(unknown.known, isFalse);
    expect(unknown.nextStep(t0), 1);
  });

  test('roleta: jazda do zadanej pozycji zatrzymuje się na niej', () {
    final m = Motion(travel: const Duration(seconds: 20))..observePosition(position: 0, now: t0);
    m.goTo(0.5, t0);
    expect(m.direction, 1);
    expect(m.openAt(at(5)), closeTo(0.25, 1e-9));
    expect(m.movingAt(at(15)), isFalse);
    expect(m.openAt(at(15)), closeTo(0.5, 1e-9));
    // Nowy odczyt pozycji z urządzenia.
    m.observePosition(position: 80, now: at(16));
    expect(m.openAt(at(16)), closeTo(0.8, 1e-9));
  });
}
