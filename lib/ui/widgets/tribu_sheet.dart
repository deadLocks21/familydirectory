import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Cadre commun des *bottom sheets* de saisie.
///
/// Une feuille dont le contenu grandit finit par occuper tout l'écran, et là
/// l'utilisateur est piégé : il ne reste plus de scrim à taper à côté, et le
/// glissement vers le bas est **capté par la zone défilante** au lieu de
/// remonter à la feuille. Ne restait que la poignée, collée à la barre d'état.
///
/// D'où quatre garanties portées ici une fois pour toutes :
///  - un **en-tête fixe** avec une croix, toujours atteignable ;
///  - une **hauteur plafonnée**, qui laisse un scrim tapable ;
///  - le contenu défile **sous** l'en-tête, jamais par-dessus ;
///  - le dernier élément — le bouton de validation — passe **au-dessus** de la
///    barre système du bas.
class TribuSheet extends StatelessWidget {
  final String title;

  /// Ligne de contexte sous le titre (« Enfant de Tim », « Avec Isabelle »…).
  final String? subtitle;

  /// Contenu défilant. Reçoit déjà la marge latérale.
  final List<Widget> children;

  /// Part de la hauteur d'écran que la feuille peut occuper au maximum.
  /// En dessous de 1.0, il reste toujours de quoi taper à côté pour fermer.
  final double maxHeightFactor;

  const TribuSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.maxHeightFactor = 0.85,
  });

  /// Ouvre la feuille. À préférer à un `showModalBottomSheet` direct : la
  /// poignée est remplacée par l'en-tête, qui est une cible bien plus sûre.
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    String? subtitle,
    required List<Widget> Function(BuildContext sheetContext) builder,
    double maxHeightFactor = 0.85,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      // Pas de `showDragHandle` : l'en-tête porte le titre ET la fermeture.
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: TribuSheet(
          title: title,
          subtitle: subtitle,
          maxHeightFactor: maxHeightFactor,
          children: builder(sheetContext),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // Le clavier mange la hauteur utile : on plafonne sur ce qu'il reste, sinon
    // l'en-tête serait poussé hors de l'écran dès qu'un champ prend le focus.
    final available =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;

    // La feuille est ancrée au bas de l'écran, sous la barre système (Android
    // dessine en *edge-to-edge*) : sans cette marge, les trois boutons de
    // navigation recouvrent le dernier élément, c'est-à-dire « Enregistrer ».
    // `padding` — et non `viewPadding` — car il retombe à zéro quand le clavier
    // est ouvert : la marge ne s'ajoute donc jamais à celle du clavier.
    final systemBottom = MediaQuery.paddingOf(context).bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: available * maxHeightFactor),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + systemBottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
