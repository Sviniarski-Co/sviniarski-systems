import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Dostawcy, z którymi łączy się Hub. Kolejne (Shelly, Tuya, Hue,
/// Home Assistant) dochodzą jako nowe wartości + konektor w Hubie.
enum IntegrationProvider {
  supla('Supla', Color(0xFF1F9A55), Icons.bolt),
  ewelink('eWeLink', Color(0xFF1E88E5), Icons.power);

  const IntegrationProvider(this.displayName, this.color, this.icon);
  final String displayName;
  final Color color;
  final IconData icon;

  String description(AppLocalizations l) => switch (this) {
        supla => l.integrationSuplaDesc,
        ewelink => l.integrationEwelinkDesc,
      };
}

enum IntegrationStatus { notConnected, connecting, connected, error }
