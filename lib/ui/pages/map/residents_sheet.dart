import 'package:familydirectory/core/application/dtos/map_marker.dto.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/link_pill.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Bottom sheet des habitants d'un foyer (tap sur un marqueur).
///
/// La feuille se dimensionne au nombre d'habitants, sans jamais couvrir plus des
/// deux tiers de l'écran : ville et note restent fixes, seule la liste défile.
/// Un foyer nombreux (ou un écran court en paysage) ne la fait plus déborder.
Future<void> showResidentsSheet(BuildContext context, MapMarkerDto marker) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
    builder: (sheetContext) {
      final colors = sheetContext.appColors;
      // Un libellé de lien long (« Arrière-grand-mère paternelle ») ne doit pas
      // écraser le nom : la pastille cède la place, c'est le nom qui compte.
      final pillMaxWidth = MediaQuery.sizeOf(sheetContext).width * 0.34;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(marker.city, style: Theme.of(sheetContext).textTheme.titleLarge),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: marker.residents.length,
                itemBuilder: (_, i) {
                  final p = marker.residents[i];
                  return ListTile(
                    leading: PersonAvatar(person: p, radius: 20),
                    title: Text(p.fullName, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: pillMaxWidth),
                      child: LinkPill(label: p.relationLabel, category: p.category),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push(AppRoutes.person(p.id));
                    },
                  );
                },
              ),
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
