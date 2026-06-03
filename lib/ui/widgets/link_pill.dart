import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Pastille de lien colorée par catégorie (BRIEF §11.4) :
/// parent/enfant → terracotta, fratrie/conjoint → sauge, étendu → beige.
class LinkPill extends StatelessWidget {
  final String label;
  final LinkCategory category;
  final bool deceased;

  const LinkPill({super.key, required this.label, required this.category, this.deceased = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (bg, fg) = switch (deceased ? null : category) {
      LinkCategory.self => (colors.accent, colors.onAccent),
      LinkCategory.parent || LinkCategory.child => (colors.terracotta, colors.onTerracotta),
      LinkCategory.sibling || LinkCategory.spouse => (colors.accentSoft, colors.onAccentSoft),
      LinkCategory.extended => (colors.extendedBg, colors.onExtended),
      null => (colors.deceased.withValues(alpha: 0.25), colors.deceased),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
