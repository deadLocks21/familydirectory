import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/links.dart';
import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/ui/pages/life_events/birth_sheet.dart';
import 'package:familydirectory/ui/pages/life_events/death_sheet.dart';
import 'package:familydirectory/ui/pages/life_events/move_sheet.dart';
import 'package:familydirectory/ui/pages/life_events/partner_sheet.dart';
import 'package:familydirectory/ui/pages/life_events/union_status_sheet.dart';
import 'package:familydirectory/ui/pages/person_edit/person_edit_sheet.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Le menu des **gestes de la vie courante** (BRIEF §10.3).
///
/// On propose des verbes de la vie — « une naissance », « on déménage » — et
/// jamais des verbes du modèle de données (« poser un lien de filiation »).
/// Construire le graphe au-delà de ses liens directs reste l'affaire de
/// l'écran Administration.
Future<void> showLifeEventsSheet(
  BuildContext context,
  WidgetRef ref, {
  required Person person,
  required EgocentricView view,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => _LifeEventsSheet(person: person, view: view),
  );
}

class _LifeEventsSheet extends ConsumerWidget {
  final Person person;
  final EgocentricView view;
  const _LifeEventsSheet({required this.person, required this.view});

  /// Les unions vivantes auxquelles la personne participe.
  List<FamilyUnion> _unionsOf() =>
      view.unions.where((u) => u.partnerOf(person.id) != null).toList();

  /// Conjoint·e·s connu·e·s : les seuls seconds parents qu'un membre puisse
  /// désigner à une naissance (au-delà, le serveur refuse).
  List<Person> _partners() {
    final ids = _unionsOf().map((u) => u.partnerOf(person.id)!).toSet();
    return view.persons.where((p) => ids.contains(p.id)).toList();
  }

  String _nameOf(String id) =>
      view.persons.where((p) => p.id == id).firstOrNull?.fullName ?? 'son/sa conjoint·e';

  /// La personne partage-t-elle son foyer avec quelqu'un d'autre ? Si oui,
  /// « on déménage » déplacerait tout le monde — il faut le dire.
  bool _sharesHousehold() {
    final hid = person.householdId;
    if (hid == null) return false;
    return view.persons.any((p) => p.id != person.id && p.householdId == hid);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final isSelf = person.isSelf;
    final household = view.householdById(person.householdId);
    final unions = _unionsOf();
    final who = isSelf ? 'Toi' : person.firstName;

    void close() => Navigator.of(context).pop();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Que s’est-il passé ?', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              isSelf ? 'Tiens ta fiche à jour' : 'Mets à jour la fiche de ${person.firstName}',
              style: TextStyle(color: colors.textMuted),
            ),
            const SizedBox(height: 12),

            _Event(
              icon: Icons.child_friendly_outlined,
              title: 'Une naissance',
              subtitle: '$who ${isSelf ? 'as' : 'a'} un enfant',
              onTap: () {
                close();
                showBirthSheet(context, ref, parent: person, possibleCoParents: _partners());
              },
            ),

            if (unions.isEmpty)
              _Event(
                icon: Icons.favorite_outline,
                title: 'Une mise en couple',
                subtitle: 'Ajouter son/sa conjoint·e',
                onTap: () {
                  close();
                  showPartnerSheet(context, ref, anchor: person);
                },
              )
            else
              for (final union in unions)
                _Event(
                  icon: Icons.favorite_outline,
                  title: 'Le couple évolue',
                  subtitle:
                      'Avec ${_nameOf(union.partnerOf(person.id)!)} · ${union.status.label}',
                  onTap: () {
                    close();
                    showUnionStatusSheet(
                      context,
                      ref,
                      union: union,
                      partnerName: _nameOf(union.partnerOf(person.id)!),
                    );
                  },
                ),

            if (household != null)
              _Event(
                icon: Icons.local_shipping_outlined,
                title: 'On déménage',
                subtitle: _sharesHousehold()
                    ? 'Nouvelle adresse pour tout le foyer'
                    : 'Nouvelle adresse',
                onTap: () {
                  close();
                  showMoveSheet(
                    context,
                    ref,
                    person: person,
                    kind: MoveKind.together,
                    household: household,
                  );
                },
              ),

            _Event(
              icon: Icons.vpn_key_outlined,
              title: isSelf ? 'Je prends mon propre logement' : 'Il/elle prend son propre logement',
              subtitle: 'Quitter le foyer pour une adresse à soi',
              onTap: () {
                close();
                showMoveSheet(context, ref, person: person, kind: MoveKind.ownPlace);
              },
            ),

            _Event(
              icon: Icons.badge_outlined,
              title: 'Corriger la fiche',
              subtitle: 'Nom, date de naissance, téléphone',
              onTap: () {
                close();
                showPersonEditSheet(context, ref, existing: person);
              },
            ),

            if (!isSelf && !person.isDeceased)
              _Event(
                icon: Icons.local_florist_outlined,
                title: 'Déclarer un décès',
                subtitle: 'Reste dans l’arbre, quitte la carte',
                onTap: () {
                  close();
                  showDeathSheet(context, ref, person: person);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Event extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _Event({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: colors.accentSoft,
        child: Icon(icon, color: colors.accent, size: 20),
      ),
      title: Text(title),
      subtitle: Text(subtitle, style: TextStyle(color: colors.textMuted, fontSize: 12)),
      onTap: onTap,
    );
  }
}
