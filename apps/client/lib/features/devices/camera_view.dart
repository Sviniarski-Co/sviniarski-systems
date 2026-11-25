import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/home_repository.dart';
import '../../data/hub_client.dart';
import '../../l10n/gen/app_localizations.dart';
import 'live_frame.dart';

/// Obraz z kamery. Na webie: podgląd na żywo (HLS przez Hub) — od razu
/// przy [autoplay], inaczej po naciśnięciu ▶. Gdy strumień jest niedostępny
/// (aplikacje natywne, błąd), zdjęcie odświeżane co [refreshEvery].
/// Po [stopAfter] podgląd się zatrzymuje (oszczędność transferu).
class CameraView extends ConsumerStatefulWidget {
  const CameraView({
    super.key,
    required this.cameraId,
    this.autoplay = false,
    this.controls = false,
    this.refreshEvery,
    this.stopAfter = const Duration(minutes: 3),
    this.onFinished,
  });

  final String cameraId;
  final bool autoplay;
  final bool controls;
  final Duration? refreshEvery;
  final Duration stopAfter;
  final VoidCallback? onFinished;

  @override
  ConsumerState<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends ConsumerState<CameraView> {
  Uint8List? _image;
  List<String>? _hls;
  bool _loading = false;
  bool _active = false;
  String? _error;
  Timer? _timer;
  Timer? _stop;

  @override
  void initState() {
    super.initState();
    // Start po zbudowaniu (tłumaczenia są wtedy dostępne).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.autoplay || !liveFrameSupported) _start();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stop?.cancel();
    super.dispose();
  }

  void _start() {
    _stop?.cancel();
    setState(() {
      _active = true;
      _error = null;
      _hls = null;
    });
    _stop = Timer(widget.stopAfter, _finish);
    if (liveFrameSupported) {
      _loadLive();
    } else {
      _startSnapshots();
    }
  }

  void _finish() {
    _timer?.cancel();
    widget.onFinished?.call();
    if (mounted) setState(() => _active = false);
  }

  void _startSnapshots() {
    _loadSnapshot();
    _timer?.cancel();
    if (widget.refreshEvery != null) _timer = Timer.periodic(widget.refreshEvery!, (_) => _loadSnapshot());
  }

  Future<void> _loadLive() async {
    setState(() => _loading = true);
    final l = AppLocalizations.of(context);
    var fallback = false;
    try {
      final urls = await ref.read(homeRepositoryProvider).cameraLive(widget.cameraId, hd: widget.controls);
      if (mounted) setState(() => _hls = urls);
    } on HubException catch (e) {
      if (e.code == 'camera_offline') {
        if (mounted) setState(() => _error = l.cameraOffline);
      } else {
        fallback = true; // brak strumienia → zdjęcia
      }
    } catch (_) {
      fallback = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (fallback && mounted && _active) _startSnapshots();
  }

  Future<void> _loadSnapshot() async {
    if (_loading) return;
    setState(() => _loading = true);
    final l = AppLocalizations.of(context);
    try {
      final bytes = await ref.read(homeRepositoryProvider).cameraSnapshot(widget.cameraId);
      if (mounted) {
        setState(() {
          _image = bytes;
          _error = null;
        });
      }
    } on HubException catch (e) {
      if (mounted) setState(() => _error = e.code == 'camera_offline' ? l.cameraOffline : l.cameraNoImage);
    } catch (_) {
      if (mounted) setState(() => _error = l.cameraNoImage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final playing = _active && _hls != null && _error == null;
    final Widget content;
    if (playing) {
      content = liveFrame(_hls!, errorText: l.cameraNoImage, controls: widget.controls);
    } else if (_image != null) {
      content = Image.memory(_image!, fit: BoxFit.cover, gaplessPlayback: true);
    } else if (_error != null) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
        ),
      );
    } else {
      content = const Center(child: Icon(Icons.videocam_outlined, color: Colors.white38, size: 40));
    }
    final canPlay = liveFrameSupported && !_active && !_loading;
    final snapshotMode = _active && !playing && _hls == null && !_loading;
    return Semantics(
      image: true,
      label: l.cameraImage,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.black),
              content,
              if (playing)
                Positioned(
                  left: 8,
                  top: 8,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: scheme.error, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        l.cameraLive,
                        style: TextStyle(color: scheme.onError, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              if (canPlay)
                Center(
                  child: FilledButton.icon(
                    onPressed: _start,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(l.cameraWatchLive),
                  ),
                ),
              if (_loading)
                const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                )
              else if (snapshotMode || (!liveFrameSupported && !_active))
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: IconButton(
                    tooltip: l.cameraRefresh,
                    onPressed: _active ? _loadSnapshot : _start,
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.black45),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Które urządzenia pokazują teraz obraz z kamery (po poleceniu) — id → chwila włączenia.
class CameraPeekController extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  void show(String deviceId) => state = {...state, deviceId: DateTime.now().millisecondsSinceEpoch};

  void hide(String deviceId) => state = {...state}..remove(deviceId);
}

final cameraPeekProvider = NotifierProvider<CameraPeekController, Map<String, int>>(CameraPeekController.new);
