import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/core/theme/app_theme.dart';
import 'package:sviniarski_systems/data/demo_home_repository.dart';
import 'package:sviniarski_systems/data/home_repository.dart';
import 'package:sviniarski_systems/domain/device.dart';
import 'package:sviniarski_systems/features/devices/camera_view.dart';
import 'package:sviniarski_systems/l10n/gen/app_localizations.dart';

void main() {
  test('kamera z bazy: typ i powiązanie z bramą', () {
    final gate = Device.fromJson({
      'id': 'g', 'home_id': 'h', 'provider': 'supla', 'external_id': '1', 'name': 'Brama', 'type': 'gate',
      'camera_id': 'cam1', 'state': <String, dynamic>{},
    });
    expect(gate.cameraId, 'cam1');
    expect(gate.copyWith(clearCamera: true).cameraId, isNull);
    final cam = Device.fromJson({
      'id': 'cam1', 'home_id': 'h', 'provider': 'imou', 'external_id': 'ABC:0', 'name': 'Wjazd', 'type': 'camera',
    });
    expect(cam.type, DeviceType.camera);
  });

  test('podgląd po poleceniu: włącz i wyłącz', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(cameraPeekProvider.notifier).show('g');
    expect(c.read(cameraPeekProvider).containsKey('g'), isTrue);
    c.read(cameraPeekProvider.notifier).hide('g');
    expect(c.read(cameraPeekProvider), isEmpty);
  });

  testWidgets('brak obrazu: czytelny komunikat zamiast błędu', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [homeRepositoryProvider.overrideWithValue(DemoHomeRepository())],
      child: MaterialApp(
        theme: AppTheme.light(const AppSettings()),
        locale: const Locale('pl'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: SizedBox(width: 320, child: CameraView(cameraId: 'cam1'))),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Nie udało się pobrać obrazu.'), findsOneWidget);
    expect(find.byTooltip('Odśwież obraz'), findsOneWidget);
  });
}
