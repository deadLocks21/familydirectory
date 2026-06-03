import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:family_directory/ui/widgets/tribu_logo.dart';

void main() {
  runApp(const ProviderScope(child: MaTribuApp()));
}

class MaTribuApp extends StatelessWidget {
  const MaTribuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ma Tribu',
      debugShowCheckedModeBanner: false,
      theme: AppThemeData.buildLightTheme(),
      darkTheme: AppThemeData.buildDarkTheme(),
      home: const _BrandSplashPage(),
    );
  }
}

/// Écran d'accueil provisoire : montre le logo le temps de mettre en place
/// la navigation (Annuaire / Carte / Arbre — cf. BRIEF §11.3).
class _BrandSplashPage extends StatelessWidget {
  const _BrandSplashPage();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const TribuLogo(size: 112),
            const SizedBox(height: 24),
            Text(
              'Ma Tribu',
              style: textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "L'annuaire géolocalisé de toute la famille",
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
