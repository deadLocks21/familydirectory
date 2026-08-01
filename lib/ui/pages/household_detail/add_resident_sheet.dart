import 'package:familydirectory/core/application/dtos/household.dto.dart';
import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/link_pill.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// « Ajouter un habitant » — geste d'admin depuis la page d'un foyer.
///
/// On ne crée pas de fiche ici : on choisit **quelqu'un qui existe déjà**. Créer
/// suppose une ancre (un parent, un conjoint) que la page d'un foyer n'a pas ;
/// c'est le rôle des gestes de vie courante et de la console (BRIEF §10.3).
/// Ce qui manquait, c'était l'inverse : reconstituer un foyer dont les habitants
/// sont saisis mais dispersés.
Future<void> showAddResidentSheet(
  BuildContext context,
  WidgetRef ref, {
  required HouseholdDto household,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _AddResidentSheet(household: household),
    ),
  );
}

class _AddResidentSheet extends ConsumerStatefulWidget {
  final HouseholdDto household;
  const _AddResidentSheet({required this.household});

  @override
  ConsumerState<_AddResidentSheet> createState() => _AddResidentSheetState();
}

class _AddResidentSheetState extends ConsumerState<_AddResidentSheet> {
  final _search = TextEditingController();
  String _query = '';

  /// Fiche en cours de rattachement : bloque la liste le temps de l'appel, pour
  /// qu'un double tap n'en déplace pas deux.
  String? _saving;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Quitter un foyer partagé n'est pas anodin : on confirme quand la personne
  /// habite déjà quelque part. Sans foyer, l'ajout est sans perte — on y va.
  Future<bool> _confirm(PersonDto person) async {
    if (person.householdId == null) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Déplacer ${person.firstName} ?'),
        content: Text(
          '${person.fullName} quittera son foyer actuel'
          '${person.city != null ? ' (${person.city})' : ''} '
          'pour rejoindre ${widget.household.displayName}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Déplacer'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _add(PersonDto person) async {
    if (_saving != null) return;
    if (!await _confirm(person)) return;
    if (!mounted) return;

    setState(() {
      _saving = person.id;
      _error = null;
    });
    try {
      await ref
          .read(householdServiceProvider)
          .addResident(
            personId: person.id,
            householdId: widget.household.id,
            mode: ref.read(adminModeControllerProvider),
          );
      ref.invalidate(egocentricViewProvider);
      ref.invalidate(adminPersonsProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = null;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);

    // Le clavier mange la hauteur utile : on plafonne sur ce qu'il reste, sinon
    // le champ de recherche sortirait de l'écran dès qu'il prend le focus.
    final available =
        MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: available * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Ajouter un habitant', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Vers ${widget.household.displayName}',
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Rechercher un nom, une ville…',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(_error!, style: TextStyle(color: colors.terracotta)),
            ),
          Flexible(
            child: viewAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text('$e', textAlign: TextAlign.center),
              ),
              data: (view) {
                // `directory` écarte déjà les défunts et applique la recherche
                // (nom ou ville). Restent à écarter : les habitants du foyer, et
                // les fiches que le serveur refuserait d'éditer — mieux vaut ne
                // pas les proposer que de laisser tomber un 403 sur le tap.
                final candidates = service
                    .directory(view, query: _query)
                    .where((p) => p.canEdit && p.householdId != widget.household.id)
                    .toList();
                if (candidates.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Text(
                      _query.isEmpty
                          ? 'Personne à ajouter : toutes les fiches que tu peux '
                                'modifier habitent déjà ici.'
                          : 'Aucun résultat.',
                      style: TextStyle(color: colors.textMuted),
                    ),
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.only(
                    bottom: 12 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: candidates.length,
                  itemBuilder: (_, i) => _CandidateTile(
                    person: candidates[i],
                    saving: _saving == candidates[i].id,
                    // Un tap ailleurs pendant l'appel ne doit rien déclencher.
                    onTap: _saving == null ? () => _add(candidates[i]) : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CandidateTile extends StatelessWidget {
  final PersonDto person;
  final bool saving;
  final VoidCallback? onTap;
  const _CandidateTile({required this.person, required this.saving, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListTile(
      leading: PersonAvatar(person: person, radius: 20),
      title: Text(person.fullName, maxLines: 1, overflow: TextOverflow.ellipsis),
      // Où la personne habite aujourd'hui : c'est ce qu'on lui fait quitter.
      subtitle: Text(
        person.householdId == null ? 'Sans foyer' : (person.city ?? 'Foyer actuel'),
        style: TextStyle(color: colors.textMuted, fontSize: 12),
      ),
      trailing: saving
          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.3),
                  child: LinkPill(label: person.relationLabel, category: person.category),
                ),
                const SizedBox(width: 4),
                Icon(Icons.add, color: colors.textMuted),
              ],
            ),
      onTap: onTap,
    );
  }
}
