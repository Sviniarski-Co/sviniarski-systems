import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/feedback/tap_feedback.dart';

void main() {
  late List<String> haptics;

  setUp(() {
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => TapFeedback(reduceMotion: reduceMotion, child: child!),
      home: Scaffold(
        body: ListView(
          children: [
            ElevatedButton(onPressed: () {}, child: const Text('aktywny')),
            const ElevatedButton(onPressed: null, child: Text('wyłączony')),
            const Text('zwykły tekst'),
            ListTile(title: const Text('pozycja'), onTap: () {}),
            GestureDetector(onTap: () {}, child: const Text('kafelek')),
            Switch(value: false, onChanged: (_) {}),
            for (var i = 0; i < 30; i++) SizedBox(height: 40, child: InkWell(onTap: () {}, child: Text('wiersz $i'))),
          ],
        ),
      ),
    ));
  }

  TapFeedbackState state(WidgetTester tester) => tester.state(find.byType(TapFeedback));

  for (final label in ['aktywny', 'pozycja', 'kafelek']) {
    testWidgets('klik w "$label": wibracja i błysk', (tester) async {
      await pump(tester);
      await tester.tap(find.text(label));
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      expect(state(tester).activeFlashes, 1);
      // Błysk gaśnie sam.
      await tester.pumpAndSettle();
      expect(state(tester).activeFlashes, 0);
    });
  }

  testWidgets('przełącznik też potwierdza kliknięcie', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(haptics, hasLength(1));
    expect(state(tester).activeFlashes, 1);
  });

  for (final label in ['wyłączony', 'zwykły tekst']) {
    testWidgets('klik w "$label": nic się nie dzieje', (tester) async {
      await pump(tester);
      await tester.tap(find.text(label), warnIfMissed: false);
      await tester.pump();
      expect(haptics, isEmpty);
      expect(state(tester).activeFlashes, 0);
    });
  }

  testWidgets('przewijanie listy nie wibruje ani nie błyska', (tester) async {
    await pump(tester);
    await tester.drag(find.text('wiersz 3'), const Offset(0, -200));
    await tester.pump();
    expect(haptics, isEmpty);
    expect(state(tester).activeFlashes, 0);
  });

  testWidgets('ograniczony ruch: błysk krótszy, wibracja zostaje', (tester) async {
    await pump(tester, reduceMotion: true);
    await tester.tap(find.text('aktywny'));
    await tester.pump();
    expect(haptics, hasLength(1));
    expect(state(tester).activeFlashes, 1);
    await tester.pump(const Duration(milliseconds: 250));
    expect(state(tester).activeFlashes, 0);
  });

  testWidgets('szybkie kliknięcia: każdy ma swój błysk', (tester) async {
    await pump(tester);
    await tester.tap(find.text('aktywny'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('pozycja'));
    await tester.pump();
    expect(haptics, hasLength(2));
    expect(state(tester).activeFlashes, 2);
  });
}
