import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/open_link.dart';
import 'package:sviniarski_systems/features/legal/terms_content.dart';
import 'package:sviniarski_systems/features/legal/terms_page.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  late List<(String, LaunchMode, String?)> opened;

  setUp(() {
    opened = [];
    final original = linkLauncher;
    addTearDown(() => linkLauncher = original);
    linkLauncher = (uri, {mode = LaunchMode.platformDefault, webOnlyWindowName}) async {
      opened.add((uri.toString(), mode, webOnlyWindowName));
      return true;
    };
  });

  test('regulamin i prywatność: zewnętrzna przeglądarka, na webie nowa karta', () async {
    await openTerms();
    await openPrivacyPolicy();
    expect(opened, [
      (termsUrl, LaunchMode.externalApplication, '_blank'),
      (privacyPolicyUrl, LaunchMode.externalApplication, '_blank'),
    ]);
  });

  test('logowanie OAuth: zewnętrzna przeglądarka, na webie ta sama karta', () async {
    await openExternal(Uri.parse('https://example.com/oauth'), sameTab: true);
    expect(opened, [('https://example.com/oauth', LaunchMode.externalApplication, '_self')]);
  });

  test('żaden link nie omija openExternal', () {
    final direct = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && f.readAsStringSync().contains('package:url_launcher/'))
        .map((f) => f.path.replaceAll(r'\', '/'));
    expect(direct, ['lib/core/open_link.dart']);
  });
}
