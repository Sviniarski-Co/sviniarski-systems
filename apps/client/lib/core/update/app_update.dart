import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config.dart';

/// Nowsza wersja aplikacji dostępna do pobrania.
@immutable
class AppUpdate {
  const AppUpdate({required this.version, required this.build, required this.url});

  final String version;
  final int build;
  final Uri url;

  /// Np. „0.1.58”.
  String get label => appVersionLabel(version, build);
}

/// Klucz platformy w latest.json. Web aktualizuje się sam (Cloudflare
/// Pages), więc nie ma klucza.
String? updatePlatformKey({bool isWeb = kIsWeb, TargetPlatform? platform}) {
  if (isWeb) return null;
  return switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.windows => 'windows',
    TargetPlatform.android => 'android',
    TargetPlatform.macOS => 'macos',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.linux => 'linux',
    TargetPlatform.fuchsia => null,
  };
}

/// Wybiera z latest.json wpis dla platformy, jeśli jest nowszy niż
/// [currentBuild]. Format (zapisuje go workflow „Apps”):
///
/// ```json
/// {"platforms": {"windows": {"version": "0.1.0", "build": 57, "url": "https://…"}}}
/// ```
AppUpdate? pickUpdate(Object? manifest, {required String platform, required int currentBuild}) {
  if (manifest is! Map) return null;
  final platforms = manifest['platforms'];
  if (platforms is! Map) return null;
  final entry = platforms[platform];
  if (entry is! Map) return null;
  final build = entry['build'];
  final url = Uri.tryParse('${entry['url'] ?? ''}');
  if (build is! int || build <= currentBuild) return null;
  if (url == null || !url.isScheme('https')) return null;
  return AppUpdate(version: '${entry['version'] ?? ''}', build: build, url: url);
}

/// Pobiera latest.json. Błąd sieci = brak aktualizacji (sprawdzimy później).
final appUpdateProvider = FutureProvider<AppUpdate?>((ref) async {
  final platform = updatePlatformKey();
  if (platform == null || AppConfig.build <= 0 || AppConfig.updateManifestUrl.isEmpty) return null;
  try {
    final res = await http
        .get(Uri.parse(AppConfig.updateManifestUrl), headers: {'Cache-Control': 'no-cache'})
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    return pickUpdate(jsonDecode(res.body), platform: platform, currentBuild: AppConfig.build);
  } catch (_) {
    return null;
  }
});
