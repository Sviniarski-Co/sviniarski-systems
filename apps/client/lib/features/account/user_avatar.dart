import 'dart:convert';

import 'package:flutter/material.dart';

/// Zdjęcie profilowe albo pierwsza litera nicku.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.label, this.url, this.radius = 20});

  final String label;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = Text(
      label.isEmpty ? '?' : label.characters.first.toUpperCase(),
      style: TextStyle(fontWeight: FontWeight.w700, fontSize: radius * 0.8, color: scheme.onPrimary),
    );
    final u = url;
    ImageProvider? image;
    if (u != null && u.startsWith('data:')) {
      image = MemoryImage(base64Decode(u.substring(u.indexOf(',') + 1)));
    } else if (u != null && u.isNotEmpty) {
      image = NetworkImage(u);
    }
    return Semantics(
      image: true,
      label: label,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: scheme.primary,
        foregroundImage: image,
        onForegroundImageError: image == null ? null : (_, _) {},
        child: initial,
      ),
    );
  }
}
