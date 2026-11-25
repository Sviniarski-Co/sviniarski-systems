import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _registered = <String>{};

/// Osadzona strona odtwarzacza (`web/live.html`) — adres strumienia w fragmencie.
Widget liveFrame(List<String> sources, {required String errorText, bool controls = false}) {
  final viewType = 'sviniarski-live-${Object.hashAll(sources)}-$controls';
  if (_registered.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) {
      final fragment = Uri(queryParameters: {'src': sources, 'err': errorText, if (controls) 'controls': '1'}).query;
      return web.HTMLIFrameElement()
        ..src = 'live.html#$fragment'
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow = 'autoplay; fullscreen'
        ..allowFullscreen = true;
    });
  }
  return HtmlElementView(viewType: viewType);
}

const liveFrameSupported = true;
