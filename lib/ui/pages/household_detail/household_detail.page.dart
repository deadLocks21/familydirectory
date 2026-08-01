import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/ui/pages/household_detail/add_resident_sheet.dart';
import 'package:familydirectory/ui/pages/household_edit/household_edit_sheet.dart';
import 'package:familydirectory/ui/pages/person_edit/person_edit_sheet.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/link_pill.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Détail d'un foyer (depuis l'Annuaire) : adresse + liste des habitants.
class HouseholdDetailPage extends ConsumerWidget {
  final String householdId;
  const HouseholdDetailPage({super.key, required this.householdId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);
    // Hors ligne ou en observation : lecture seule (BRIEF §10.4).
    final canAct = (ref.watch(connectivityStatusProvider).value ?? true) &&
        !ref.watch(isImpersonatingProvider);

    // Le foyer est éditable si l'on peut éditer au moins un de ses habitants
    // (droits serveur via canEdit) — sinon, pas de roue crantée.
    final viewData = viewAsync.value;
    final editableHousehold = viewData == null
        ? null
        : service.householdById(viewData, householdId);
    final canEditHousehold = editableHousehold?.residents.any((r) => r.canEdit) ?? false;

    // Rattacher quelqu'un à un foyer qui n'est pas le sien, c'est déplacer une
    // fiche dont on n'est pas l'habitant : un geste d'administration, pas de vie
    // courante (BRIEF §10.3). Le serveur borne ensuite au voisinage.
    final role = ref.watch(viewerPersonProvider)?.role;
    final isAdmin = role == Role.admin || role == Role.superAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Foyer'),
        actions: [
          if (canEditHousehold)
            IconButton(
              tooltip: 'Modifier le foyer',
              icon: const Icon(Icons.settings_outlined),
              onPressed: canAct && editableHousehold != null
                  ? () {
                      final household = viewData!.householdById(householdId);
                      if (household != null) {
                        showHouseholdEditSheet(context, ref, household: household);
                      }
                    }
                  : null,
            ),
        ],
      ),
      body: viewAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (view) {
          final household = service.householdById(view, householdId);
          if (household == null) {
            return const Center(child: Text('Foyer introuvable ou hors de ton périmètre.'));
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(household.displayName, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.place_outlined, size: 18, color: colors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      household.hasExactAddress ? household.oneLineAddress : household.city,
                      style: TextStyle(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
              if (!household.hasExactAddress)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 26),
                  child: Text(
                    'Adresse approximative (ville seule).',
                    style: TextStyle(color: colors.textMuted, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 20),
              Text(
                household.residentsSummary.toUpperCase(),
                style: TextStyle(
                  color: colors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 8),
              for (final p in household.residents)
                _ResidentTile(
                  person: p,
                  domain: view.persons.where((x) => x.id == p.id).firstOrNull,
                  online: canAct,
                ),
              if (isAdmin)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: OutlinedButton.icon(
                    onPressed: canAct
                        ? () => showAddResidentSheet(context, ref, household: household)
                        : null,
                    icon: const Icon(Icons.person_add_alt),
                    label: const Text('Ajouter un habitant'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      side: BorderSide(color: colors.outline),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Carte d'un habitant : tap → déplie les infos ; appui long → édite la fiche.
class _ResidentTile extends ConsumerStatefulWidget {
  final PersonDto person;
  final Person? domain;
  final bool online;
  const _ResidentTile({required this.person, required this.domain, required this.online});

  @override
  ConsumerState<_ResidentTile> createState() => _ResidentTileState();
}

class _ResidentTileState extends ConsumerState<_ResidentTile> {
  bool _expanded = false;

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final p = widget.person;
    final canEdit = widget.domain != null && p.canEdit && widget.online;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: PersonAvatar(person: p, radius: 20),
            title: Text(p.fullName),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinkPill(label: p.relationLabel, category: p.category),
                const SizedBox(width: 4),
                Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: colors.textMuted),
              ],
            ),
            onTap: () => setState(() => _expanded = !_expanded),
            onLongPress: canEdit
                ? () => showPersonEditSheet(context, ref, existing: widget.domain!)
                : null,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.birthDate != null && !p.isDeceased)
                          _DetailRow(
                            icon: Icons.cake_outlined,
                            text: p.age != null
                                ? '${_formatDate(p.birthDate!)} · ${p.age} ans'
                                : _formatDate(p.birthDate!),
                          ),
                        if (p.isDeceased && p.deathYear != null)
                          _DetailRow(
                            icon: Icons.local_florist_outlined,
                            text: 'Décédé·e en ${p.deathYear}',
                          ),
                        if (p.phoneNumber != null)
                          _DetailRow(icon: Icons.phone_outlined, text: p.phoneNumber!),
                        if (canEdit)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Appui long pour modifier la fiche.',
                              style: TextStyle(color: colors.textMuted, fontSize: 11.5),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _DetailRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: colors.textMuted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: colors.textPrimary, fontSize: 13.5))),
        ],
      ),
    );
  }
}
