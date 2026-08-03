import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/impersonation.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/ui/pages/admin/impersonation_actions.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/tribu_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Choix d'une cible d'observation, toutes familles confondues (BRIEF §10.4).
///
/// Sa place est dans les réglages, et non dans la console d'administration comme
/// « Voir l'app comme … » : ce n'est pas un geste de maintenance sur une fiche
/// mais un outil de mise au point, ouvert par un build particulier et par un
/// droit posé en base. L'appeler suppose que les deux verrous sont déjà tombés —
/// la feuille ne les vérifie pas, elle n'est pas atteignable autrement.
Future<void> showImpersonationPickerSheet(BuildContext context, WidgetRef ref) {
  return TribuSheet.show<void>(
    context,
    title: 'Observer quelqu’un',
    subtitle: 'Sa vue, en lecture seule, pendant 15 min',
    builder: (_) => const [_CandidateList()],
  );
}

class _CandidateList extends ConsumerStatefulWidget {
  const _CandidateList();

  @override
  ConsumerState<_CandidateList> createState() => _CandidateListState();
}

class _CandidateListState extends ConsumerState<_CandidateList> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Filtre sur le nom de la personne **et** sur celui de la famille : sur une
  /// instance multi-familles, « je cherche quelqu'un chez les Durand » est une
  /// entrée aussi naturelle qu'un prénom.
  List<CandidateFamily> _filter(List<CandidateFamily> families) {
    if (_query.isEmpty) return families;
    return families
        .map((f) {
          if (f.name.toLowerCase().contains(_query)) return f;
          final persons = f.persons
              .where((p) => p.fullName.toLowerCase().contains(_query))
              .toList();
          return CandidateFamily(id: f.id, name: f.name, persons: persons);
        })
        // Une tribu dont plus personne ne ressort n'a pas d'en-tête à afficher.
        .where((f) => f.persons.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final candidates = ref.watch(impersonationCandidatesProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Rechercher un nom, une famille…',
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
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        ),
        candidates.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text('$error', style: TextStyle(color: colors.terracotta)),
          ),
          data: (families) {
            if (families.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Personne d’autre sur cette instance.',
                  style: TextStyle(color: colors.textMuted),
                ),
              );
            }
            final shown = _filter(families);
            if (shown.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Personne ne correspond à « $_query ».',
                  style: TextStyle(color: colors.textMuted),
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final family in shown) ..._familySection(context, family),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Une famille et ses fiches. L'en-tête n'est pas décoratif : c'est lui qui
  /// dit qu'on s'apprête à sortir de sa propre tribu.
  List<Widget> _familySection(BuildContext context, CandidateFamily family) {
    final colors = context.appColors;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(
          family.name,
          style: TextStyle(
            color: colors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ),
      for (final person in family.persons) _CandidateTile(person: person),
    ];
  }
}

class _CandidateTile extends ConsumerWidget {
  final ImpersonationCandidate person;
  const _CandidateTile({required this.person});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: colors.accentSoft,
        child: Icon(Icons.visibility_outlined, color: colors.accent, size: 20),
      ),
      title: Text(person.fullName),
      subtitle: Text(
        '${_roleLabel(person.role)} · ${person.claimed ? 'fiche réclamée' : 'non réclamée'}',
        style: TextStyle(color: colors.textMuted, fontSize: 12),
      ),
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        final navigator = Navigator.of(context);
        final router = GoRouter.of(context);
        final error = await startImpersonation(ref, person.id);
        if (error != null) {
          messenger.showSnackBar(SnackBar(content: Text(error)));
          return;
        }
        navigator.pop(); // ferme la feuille
        // Retour à l'annuaire : c'est sa vue qu'on est venu regarder, pas les
        // réglages — qui montreraient désormais les siens.
        router.go(AppRoutes.directory);
      },
    );
  }

  static String _roleLabel(Role role) => switch (role) {
    Role.member => 'Membre',
    Role.admin => 'Admin de branche',
    Role.superAdmin => 'Super admin',
  };
}
