import 'package:flutter/material.dart';

/// Aplikacje mobilne i desktop: odtwarzacz HLS dojdzie w kolejnej wersji.
Widget liveFrame(List<String> sources, {required String errorText, bool controls = false}) => Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(errorText, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
      ),
    );

const liveFrameSupported = false;
