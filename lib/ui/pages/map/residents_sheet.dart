import 'package:family_directory/core/application/dtos/map_marker.dto.dart';
import 'package:family_directory/ui/router/app_router.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:family_directory/ui/widgets/link_pill.dart';
import 'package:family_directory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Bottom sheet des habitants d'un foyer (tap sur un marqueur).
Future<void> showResidentsSheet(BuildContext context, MapMarkerDto marker) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final colors = sheetContext.appColors;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(marker.city, style: Theme.of(sheetContext).textTheme.titleLarge),
            ),
            for (final p in marker.residents)
              ListTile(
                leading: PersonAvatar(person: p, radius: 20),
                title: Text(p.fullName),
                trailing: LinkPill(label: p.relationLabel, category: p.category),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push(AppRoutes.person(p.id));
                },
              ),
            const SizedBox(height: 8),
            if (marker.isApproximate)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  'Position approximative (centre-ville).',
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
              ),
          ],
        ),
      );
    },
  );
}
