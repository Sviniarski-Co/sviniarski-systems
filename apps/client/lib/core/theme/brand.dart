import 'package:flutter/material.dart';

/// Kolory marki odczytane z logo Sviniarski Systems.
abstract final class Brand {
  static const navy = Color(0xFF0F2240);
  static const navyDeep = Color(0xFF0A1830);
  static const copper = Color(0xFFC17A4B);
  static const steel = Color(0xFF6B7A8A);
  static const paper = Color(0xFFF7F5F2);

  /// Wysoki kontrast: żółty na czarnym.
  static const hcYellow = Color(0xFFFFE500);
  static const hcBlack = Color(0xFF000000);
}

/// Akcenty do wyboru przez użytkownika. Klucz jest zapisywany w ustawieniach.
enum AccentColor {
  copper(Brand.copper),
  navy(Color(0xFF2C4A7A)),
  steel(Brand.steel),
  emerald(Color(0xFF1F8A6B)),
  violet(Color(0xFF6B4FBB)),
  rose(Color(0xFFC0466A));

  const AccentColor(this.color);
  final Color color;
}
