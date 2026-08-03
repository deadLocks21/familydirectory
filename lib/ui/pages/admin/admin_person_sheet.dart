import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/admin/impersonation_actions.dart';
import 'package:familydirectory/ui/pages/admin/link_editor_sheet.dart';
import 'package:familydirectory/ui/pages/admin/merge_sheet.dart';
import 'package:familydirectory/ui/pages/admin/role_sheet.dart';
import 'package:familydirectory/ui/pages/person_edit/person_edit_sheet.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/tribu_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Les actions de maintenance disponibles sur **une** fiche.
Future<void> showAdminPersonSheet(
  BuildContext context,
  WidgetRef ref, {
  required SelfPerson person,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _AdminPersonSheet(person: person),
  );
}

class _AdminPersonSheet extends ConsumerWidget {
  final SelfPerson person;
  const _AdminPersonSheet({required this.person});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final me = ref.watch(viewerPersonProvider);
    final isSuperAdmin = me?.role == Role.superAdmin;
    final isMe = me?.id == person.id;
    // Observer un pair super admin est refusé côté serveur — sauf build de mise
    // au point ET droit posé sur la fiche (BRIEF §10.4). Hors de ce cas, ne pas
    // le proposer : ce serait promettre un 403.
    final canObservePeer =
        ref.watch(superAdminImpersonationEnabledProvider) &&
        (me?.canImpersonateSuperAdmin ?? false);
    final canObserve =
        isSuperAdmin && !isMe && (person.role != Role.superAdmin || canObservePeer);
    final view = ref.watch(egocentricViewProvider).value;
    final asPerson = view?.persons.where((p) => p.id == person.id).firstOrNull;

    void close() => Navigator.of(context).pop();

    return TribuSheet(
      title: person.fullName,
      subtitle: [
        _roleLabel(person.role),
        if (person.phoneNumber != null) person.phoneNumber!,
        person.claimed ? 'fiche réclamée' : 'non réclamée',
      ].join(' · '),
      children: [
        // La fiche complète : l'admin édite tous les champs, sans passer par
        // les gestes de vie courante.
        if (asPerson != null)
          _Action(
            icon: Icons.edit_outlined,
            title: 'Modifier la fiche',
            subtitle: 'État civil, téléphone, adresse',
            onTap: () {
              close();
              showPersonEditSheet(context, ref, existing: asPerson);
            },
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Cette fiche est hors de ta vue égocentrée : passe en mode super '
              'admin pour l’éditer.',
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
          ),

        _Action(
          icon: Icons.account_tree_outlined,
          title: 'Liens de parenté',
          subtitle: 'Rattacher, corriger ou détacher',
          onTap: () {
            close();
            showLinkEditorSheet(context, ref, person: person);
          },
        ),

        _Action(
          icon: Icons.merge_outlined,
          title: 'Fusionner un doublon',
          subtitle: 'Cette fiche absorbe une autre, ou disparaît dedans',
          onTap: () {
            close();
            showMergeSheet(context, ref, person: person);
          },
        ),

        // « Voir comme » : la vérification par l'observation, plutôt que par
        // déduction. Lecture seule — d'où sa place ici, entre les gestes
        // d'administration, et non dans les réglages.
        if (canObserve)
          _Action(
            icon: Icons.visibility_outlined,
            title: 'Voir l’app comme ${person.firstName}',
            subtitle: 'Sa vue, en lecture seule, pendant 15 min',
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);
              final router = GoRouter.of(context);
              final error = await startImpersonation(ref, person);
              if (error != null) {
                messenger.showSnackBar(SnackBar(content: Text(error)));
                return;
              }
              navigator.pop(); // ferme la feuille
              // Retour à l'annuaire : la console n'est pas accessible à la
              // personne observée, et c'est sa vue qu'on est venu regarder.
              router.go(AppRoutes.directory);
            },
          ),

        if (isSuperAdmin)
          _Action(
            icon: Icons.shield_outlined,
            title: 'Rôle',
            subtitle: isMe
                ? 'Impossible sur soi-même — garde-fou'
                : 'Actuellement : ${_roleLabel(person.role)}',
            enabled: !isMe,
            onTap: () {
              close();
              showRoleSheet(context, ref, person: person);
            },
          ),

        _Action(
          icon: Icons.delete_outline,
          title: 'Supprimer la fiche',
          subtitle: isMe
              ? 'Impossible sur soi-même — passe par « Supprimer mon compte »'
              : 'Retire la personne et ses liens',
          destructive: true,
          enabled: !isMe,
          onTap: () => _confirmDelete(context, ref),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette fiche ?'),
        content: Text(
          '${person.fullName} disparaîtra de l’annuaire, de la carte et de l’arbre, '
          'et ses liens de parenté seront retirés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref
          .read(adminServiceProvider)
          .deletePerson(person.id, mode: ref.read(adminModeControllerProvider));
      ref.invalidate(adminPersonsProvider);
      ref.invalidate(egocentricViewProvider);
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  static String _roleLabel(Role role) => switch (role) {
    Role.member => 'Membre',
    Role.admin => 'Admin de branche',
    Role.superAdmin => 'Super admin',
  };
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;
  final bool enabled;

  const _Action({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final tint = destructive ? colors.terracotta : colors.accent;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: enabled,
      leading: CircleAvatar(
        backgroundColor: destructive ? colors.extendedBg : colors.accentSoft,
        child: Icon(icon, color: tint, size: 20),
      ),
      title: Text(title, style: destructive ? TextStyle(color: tint) : null),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: colors.textMuted, fontSize: 12),
      ),
      onTap: enabled ? onTap : null,
    );
  }
}
