import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sviniarski_systems/core/settings/app_settings.dart';
import 'package:sviniarski_systems/core/theme/app_theme.dart';
import 'package:sviniarski_systems/features/legal/terms_content.dart';
import 'package:sviniarski_systems/features/legal/terms_page.dart';
import 'package:sviniarski_systems/l10n/gen/app_localizations.dart';

void main() {
  test('polska wersja dla pl, angielska dla pozostałych', () {
    expect(termsFor('pl'), same(termsPl));
    for (final c in ['en', 'de', 'uk']) {
      expect(termsFor(c), same(termsEn));
    }
  });

  test('tłumaczenie ma te same paragrafy co wersja wiążąca', () {
    expect(termsEn.sections.length, termsPl.sections.length);
    for (var i = 0; i < termsPl.sections.length; i++) {
      expect(termsEn.sections[i].paragraphs.length,
          termsPl.sections[i].paragraphs.length,
          reason: termsPl.sections[i].title);
    }
  });

  test('regulamin mówi o oficjalnych API SUPLA i eWeLink', () {
    final all = termsPl.sections.expand((s) => s.paragraphs).join(' ');
    expect(all, contains('SUPLA Cloud API'));
    expect(all, contains('eWeLink API'));
    expect(all, contains(legalContactEmail));
  });

  testWidgets('strona regulaminu renderuje się po polsku', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(const AppSettings()),
      locale: const Locale('pl'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const TermsPage(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Regulamin'), findsOneWidget);
    expect(find.text(termsPl.title), findsOneWidget);
  });
}
