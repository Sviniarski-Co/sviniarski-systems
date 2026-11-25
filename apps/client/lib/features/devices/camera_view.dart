import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/home_repository.dart';
import '../../data/hub_client.dart';
import '../../l10n/gen/app_localizations.dart';

/// Obraz z kamery: zdjęcie pobierane przez Hub, opcjonalnie odświeżane
/// co [refreshEvery] (np. podczas otwierania bramy), przez [stopAfter].
class CameraView extends ConsumerStatefulWidget {
  const CameraView({
    super.key,
    required this.cameraId,
    this.refreshEvery,
    this.stopAfter = const Duration(seconds: 30),
    this.onFinished,
  });

  final String cameraId;
  final Duration? refreshEvery;
  final Duration stopAfter;
  final VoidCallback? onFinished;

  @override
  ConsumerState<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends ConsumerState<CameraView> {
  Uint8List? _image;
  bool _loading = false;
  String? _error;
  Timer? _timer;
  Timer? _stop;

  @override
  void initState() {
    super.initState();
    // Pierwsze zdjęcie po zbudowaniu (tłumaczenia są wtedy dostępne).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
    if (widget.refreshEvery != null) {
      _timer = Timer.periodic(widget.refreshEvery!, (_) => _load());
      _stop = Timer(widget.stopAfter, () {
        _timer?.cancel();
        widget.onFinished?.call();
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stop?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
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
    final live = _timer?.isActive ?? false;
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
              ColoredBox(color: Colors.black),
              if (_image != null)
                Image.memory(_image!, fit: BoxFit.cover, gaplessPlayback: true)
              else if (_error != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                  ),
                )
              else
                const Center(child: Icon(Icons.videocam_outlined, color: Colors.white38, size: 40)),
              if (live)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: scheme.error, borderRadius: BorderRadius.circular(999)),
                    child: Text(l.cameraLive, style: TextStyle(color: scheme.onError, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              Positioned(
                right: 4,
                bottom: 4,
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                      )
                    : IconButton(
                        tooltip: l.cameraRefresh,
                        onPressed: _load,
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
