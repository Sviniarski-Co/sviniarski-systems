import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/integration.dart';

/// Oficjalne logo dostawcy (Supla, eWeLink) w zaokrąglonym kafelku,
/// tak jak ikony ich aplikacji. Demo nie ma logo — ma ikonę.
class ProviderLogo extends StatelessWidget {
  const ProviderLogo({super.key, required this.provider, this.size = 40});

  final IntegrationProvider provider;
  final double size;

  static const _suplaAsset = 'assets/integrations/supla.svg';
  static const _ewelinkAsset = 'assets/integrations/ewelink.png';
  static const _imouAsset = 'assets/integrations/imou.svg';
  static const _hikvisionAsset = 'assets/integrations/hikvision.svg';

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);
    final Widget logo = switch (provider) {
      IntegrationProvider.supla => ColoredBox(
          color: provider.color,
          child: Padding(
            padding: EdgeInsets.all(size * 0.18),
            child: SvgPicture.asset(_suplaAsset, fit: BoxFit.contain),
          ),
        ),
      IntegrationProvider.ewelink => Image.asset(
          _ewelinkAsset,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      // Imou i Hikvision: znak na białym tle (logo z Simple Icons / Dashboard Icons).
      IntegrationProvider.imou || IntegrationProvider.hikvision => ColoredBox(
          color: Colors.white,
          child: Padding(
            padding: EdgeInsets.all(size * (provider == IntegrationProvider.imou ? 0.12 : 0.2)),
            child: SvgPicture.asset(
              provider == IntegrationProvider.imou ? _imouAsset : _hikvisionAsset,
              fit: BoxFit.contain,
            ),
          ),
        ),
      IntegrationProvider.demo => ColoredBox(
          color: provider.color,
          child: Icon(provider.icon, color: Colors.white, size: size * 0.6),
        ),
    };
    return Semantics(
      image: true,
      label: provider.displayName,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: ClipRRect(borderRadius: radius, child: logo),
      ),
    );
  }
}
