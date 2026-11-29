import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/feedback/tap_feedback.dart';
import 'core/settings/app_settings.dart';
import 'data/preferences_sync.dart';
import 'core/theme/app_theme.dart';
import 'l10n/gen/app_localizations.dart';
import 'features/history/live_notice_host.dart';

class SviniarskiApp extends ConsumerWidget {
  const SviniarskiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    // Ustawienia należą do konta – wczytywane i zapisywane w profilu.
    ref.watch(preferencesSyncProvider);

    return MaterialApp.router(
      title: 'Sviniarski Systems',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: AppTheme.light(settings),
      darkTheme: AppTheme.dark(settings),
      themeMode: AppTheme.materialMode(settings),
      themeAnimationDuration: settings.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 250),
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Rozmiar tekstu z paska dostępności mnożony przez ustawienie systemowe.
        final mq = MediaQuery.of(context);
        final systemScale = mq.textScaler.scale(1);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(systemScale * settings.textScale),
            disableAnimations: mq.disableAnimations || settings.reduceMotion,
          ),
          // Wibracja i błysk w miejscu kliknięcia — na każdym ekranie,
          // także w oknach dialogowych i na ekranie logowania.
          child: TapFeedback(
            reduceMotion: mq.disableAnimations || settings.reduceMotion,
            // Tekst poza motywem (własne style) też dziedziczy podkreślenie.
            child: settings.underlineLinks
                ? DefaultTextStyle.merge(
                    style: const TextStyle(decoration: TextDecoration.underline),
                    child: _withNotices(child!),
                  )
                : _withNotices(child!),
          ),
        );
      },
    );
  }
}

/// Komunikaty (karty w rogu) leżą nad całą aplikacją — także nad oknami
/// dialogowymi i ekranem logowania.
Widget _withNotices(Widget child) => Stack(
      children: [
        Positioned.fill(child: child),
        const LiveNoticeHost(),
      ],
    );
