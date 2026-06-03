import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logo de Ma Tribu — la marque « lien de filiation » (un parent relié à deux
/// enfants), rendue depuis l'asset SVG partagé avec `design/`.
class TribuLogo extends StatelessWidget {
  const TribuLogo({super.key, this.size = 96});

  /// Côté du logo (carré), en pixels logiques.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/branding/ma-tribu-logo.svg',
      width: size,
      height: size,
      semanticsLabel: 'Ma Tribu',
    );
  }
}
