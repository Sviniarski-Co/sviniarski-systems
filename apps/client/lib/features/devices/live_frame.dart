import 'package:flutter/widgets.dart';

import 'live_frame_stub.dart' if (dart.library.js_interop) 'live_frame_web.dart' as impl;

/// Odtwarzacz strumienia HLS. Na webie: osadzona strona `live.html`
/// (hls.js). Na pozostałych platformach na razie zastępczy komunikat.
/// [sources]: adresy próbowane po kolei, gdy poprzedni nie działa.
Widget liveFrame(List<String> sources, {required String errorText, bool controls = false}) =>
    impl.liveFrame(sources, errorText: errorText, controls: controls);

bool get liveFrameSupported => impl.liveFrameSupported;
