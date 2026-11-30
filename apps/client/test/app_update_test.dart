import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/config.dart';
import 'package:sviniarski_systems/core/update/app_update.dart';

void main() {
  final manifest = {
    'platforms': {
      'windows': {'version': '0.2.0', 'build': 60, 'url': 'https://download.example.com/apps/60/setup.exe'},
      'android': {'version': '0.2.0', 'build': 58, 'url': 'http://insecure.example.com/app.apk'},
      'macos': {'version': '0.1.0', 'build': 40, 'url': 'https://download.example.com/apps/40/mac.zip'},
    },
  };

  test('nowsza kompilacja dla platformy → aktualizacja', () {
    final u = pickUpdate(manifest, platform: 'windows', currentBuild: 57);
    expect(u?.build, 60);
    expect(u?.label, '0.2.60');
    expect(u?.url.host, 'download.example.com');
  });

  test('ta sama albo starsza kompilacja → brak', () {
    expect(pickUpdate(manifest, platform: 'windows', currentBuild: 60), isNull);
    expect(pickUpdate(manifest, platform: 'macos', currentBuild: 57), isNull);
  });

  test('brak platformy, zły adres albo zły plik → brak', () {
    expect(pickUpdate(manifest, platform: 'ios', currentBuild: 1), isNull);
    expect(pickUpdate(manifest, platform: 'android', currentBuild: 1), isNull);
    expect(pickUpdate('nie json', platform: 'windows', currentBuild: 1), isNull);
    expect(pickUpdate({'platforms': []}, platform: 'windows', currentBuild: 1), isNull);
  });

  test('web nie sprawdza aktualizacji', () {
    expect(updatePlatformKey(isWeb: true), isNull);
    expect(updatePlatformKey(isWeb: false, platform: TargetPlatform.windows), 'windows');
    expect(updatePlatformKey(isWeb: false, platform: TargetPlatform.android), 'android');
  });

  test('wersja jako główna.poboczna.kompilacja', () {
    expect(appVersionLabel('0.1.0', 58), '0.1.58');
    expect(appVersionLabel('0.1.58', 58), '0.1.58');
    expect(appVersionLabel('0.1.0', 0), '0.1.0');
  });
}
