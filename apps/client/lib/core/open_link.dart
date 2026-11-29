import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Podmieniane w testach, żeby nie otwierać prawdziwej przeglądarki.
@visibleForTesting
Future<bool> Function(Uri uri, {LaunchMode mode, String? webOnlyWindowName}) linkLauncher = _launch;

Future<bool> _launch(Uri uri, {LaunchMode mode = LaunchMode.externalApplication, String? webOnlyWindowName}) =>
    launchUrl(uri, mode: mode, webOnlyWindowName: webOnlyWindowName);

/// Otwiera link poza aplikacją. Każdy link w aplikacji przechodzi tędy.
///
/// Windows, macOS, Android, iOS: domyślna przeglądarka (albo aplikacja
/// obsługująca adres, np. `otpauth://`), nigdy okno wewnątrz aplikacji.
/// Web: nowa karta albo — z [sameTab] — bieżąca (logowanie OAuth,
/// które potem wraca na tę samą stronę).
Future<bool> openExternal(Uri uri, {bool sameTab = false}) => linkLauncher(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: sameTab ? '_self' : '_blank',
    );
