import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Dostawcy, z którymi łączy się Hub. Kolejne (Shelly, Tuya, Hue,
/// Home Assistant) dochodzą jako nowe wartości + konektor w Hubie.
enum IntegrationProvider {
  supla('Supla', Color(0xFF1F9A55), Icons.bolt, available: true),
  ewelink('eWeLink', Color(0xFF1E88E5), Icons.power, available: false),
  // Kamery i rejestratory — w przygotowaniu (konektory w Hubie).
  imou('Imou', Color(0xFF2B2B2B), Icons.videocam_outlined, available: false),
  hikvision('Hikvision', Color(0xFFD71820), Icons.videocam_outlined, available: false),
  demo('Demo', Color(0xFF6B4FBB), Icons.science_outlined, available: true);

  const IntegrationProvider(this.displayName, this.color, this.icon,
      {required this.available});
  final String displayName;
  final Color color;
  final IconData icon;

  /// Czy łączenie jest już zaimplementowane.
  final bool available;

  String description(AppLocalizations l) => switch (this) {
        supla => l.integrationSuplaDesc,
        ewelink => l.integrationEwelinkDesc,
        imou => l.integrationImouDesc,
        hikvision => l.integrationHikvisionDesc,
        demo => l.integrationDemoDesc,
      };
}

enum IntegrationStatus {
  notConnected('not_connected'),
  connecting('connecting'),
  connected('connected'),
  error('error');

  const IntegrationStatus(this.dbName);
  final String dbName;

  static IntegrationStatus fromDb(String? v) =>
      values.firstWhere((s) => s.dbName == v, orElse: () => notConnected);
}

@immutable
class IntegrationInfo {
  const IntegrationInfo({
    required this.provider,
    this.homeId = '',
    this.status = IntegrationStatus.notConnected,
    this.accountLabel,
    this.lastError,
  });

  final IntegrationProvider provider;
  final String homeId;
  final IntegrationStatus status;
  final String? accountLabel;
  final String? lastError;

  bool get isConnected =>
      status == IntegrationStatus.connected || status == IntegrationStatus.error;

  factory IntegrationInfo.fromJson(Map<String, dynamic> j) => IntegrationInfo(
        provider: IntegrationProvider.values.byName(j['provider'] as String),
        homeId: j['home_id'] as String? ?? '',
        status: IntegrationStatus.fromDb(j['status'] as String?),
        accountLabel: j['account_label'] as String?,
        lastError: j['last_error'] as String?,
      );
}
