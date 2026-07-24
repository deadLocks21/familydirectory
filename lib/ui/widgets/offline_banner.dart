import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Bannière « Hors connexion » en tête d'écran (BRIEF §11.4).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: double.infinity,
      color: colors.textMuted.withValues(alpha: 0.18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off, size: 16, color: colors.textMuted),
          const SizedBox(width: 8),
          Text(
            'Hors connexion — lecture seule',
            style: TextStyle(color: colors.textMuted, fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
