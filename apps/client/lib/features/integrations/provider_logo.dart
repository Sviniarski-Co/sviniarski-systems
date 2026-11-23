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
