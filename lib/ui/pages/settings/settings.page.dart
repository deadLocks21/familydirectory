import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/admin/impersonation_actions.dart';
import 'package:familydirectory/ui/pages/admin/super_admin_impersonation_sheet.dart';
import 'package:familydirectory/ui/pages/life_events/life_events_sheet.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    // La personne observée, le cas échéant : cette page doit montrer SES
    // réglages, sinon l'observation s'arrête à la porte de l'écran le plus
    // révélateur (rôle, foyer, situation).
    final SelfPerson? me = ref.watch(viewerPersonProvider);
    final impersonating = ref.watch(isImpersonatingProvider);
    final mode = ref.watch(adminModeControllerProvider);
    final isSuperAdmin = me?.role == Role.superAdmin;
    final isAdmin = isSuperAdmin || me?.role == Role.admin;
    final online = ref.watch(connectivityStatusProvider).value ?? true;
    // Observer un pair super admin : deux verrous, et il faut les deux. Le build
    // (--dart-define, debug seulement) et le droit posé sur la fiche, côté
    // serveur. Hors mise au point, cette section n'existe pour personne.
    final canObservePeers =
        ref.watch(superAdminImpersonationEnabledProvider) &&
        (me?.canImpersonateSuperAdmin ?? false);
    // En observation, tout ce qui écrit ou engage le compte réel disparaît :
    // le serveur les refuse déjà, les afficher ne ferait que promettre en vain.
    final canAct = online && !impersonating;
    // Ma fiche et mon foyer, depuis la vue égocentrée : les gestes de vie
    // courante s'appliquent à la personne, pas au `SelfPerson` d'auth.
    final view = ref.watch(egocentricViewProvider).value;
    final mySelf = view?.persons.where((p) => p.isSelf).firstOrNull;
    final myHousehold = (me?.householdId != null && view != null)
        ? view.householdById(me!.householdId)
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & réglages')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (me != null) ...[
            Card(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.outline),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.accent,
                  child: Text(
                    '${me.firstName.isNotEmpty ? me.firstName[0] : ''}${me.lastName.isNotEmpty ? me.lastName[0] : ''}',
                    style: TextStyle(color: colors.onAccent, fontWeight: FontWeight.w700),
                  ),
                ),
                title: Text(me.fullName),
                subtitle: Text(_roleLabel(me.role)),
              ),
            ),
            const SizedBox(height: 16),
          ],
          // Point d'entrée des gestes de la vie courante sur sa propre fiche :
          // déménagement, naissance, couple, coordonnées. Le sous-titre montre
          // l'adresse actuelle, qui est l'information qu'on vient vérifier.
          if (mySelf != null) ...[
            Card(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.outline),
              ),
              child: ListTile(
                leading: Icon(Icons.home_outlined, color: colors.accent),
                title: const Text('Ma situation'),
                subtitle: Text(
                  myHousehold == null
                      ? 'Déménagement, naissance, couple…'
                      : (myHousehold.hasExactAddress
                            ? myHousehold.oneLineAddress
                            : myHousehold.city),
                  style: TextStyle(color: colors.textMuted),
                ),
                trailing: const Icon(Icons.chevron_right),
                enabled: canAct,
                onTap: canAct && view != null
                    ? () => showLifeEventsSheet(context, ref, person: mySelf, view: view)
                    : null,
              ),
            ),
            const SizedBox(height: 16),
          ],
          // La console de maintenance : doublons, transfert, rôles, liens
          // arbitraires. Invisible pour un membre, qui n'a rien à y faire —
          // et pendant une observation, où elle ne répondrait que des 403.
          if (isAdmin && !impersonating) ...[
            Card(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.outline),
              ),
              child: ListTile(
                leading: Icon(Icons.admin_panel_settings_outlined, color: colors.accent),
                title: const Text('Administration'),
                subtitle: Text(
                  'Annuaire complet, doublons, liens, rôles',
                  style: TextStyle(color: colors.textMuted),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.admin),
              ),
            ),
            const SizedBox(height: 16),
          ],
          // La bascule de mode est sans objet en observation : c'est le rôle de
          // la personne observée qui borne sa vue.
          if (isSuperAdmin && !impersonating)
            Card(
              color: mode == AdminMode.superView ? colors.accentSoft : colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.outline),
              ),
              child: SwitchListTile(
                title: const Text('Mode super admin'),
                subtitle: Text(
                  mode == AdminMode.superView
                      ? 'Tu vois TOUT, à tous les niveaux.'
                      : 'Expérience bornée (comme un membre/admin).',
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
                value: mode == AdminMode.superView,
                onChanged: (_) => ref.read(adminModeControllerProvider.notifier).toggle(),
              ),
            ),
          // Observation d'un pair (BRIEF §10.4) — sous la bascule de mode, avec
          // laquelle elle forme les réglages propres au super admin. Absente en
          // observation, comme tout ce qui engage le compte réel : c'est le
          // super admin qui observe, jamais la personne observée.
          if (isSuperAdmin && !impersonating && canObservePeers) ...[
            const SizedBox(height: 16),
            Card(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.outline),
              ),
              child: ListTile(
                leading: Icon(Icons.supervisor_account_outlined, color: colors.accent),
                title: const Text('Observer un autre super admin'),
                subtitle: Text(
                  online
                      ? 'Build de mise au point — sa vue, en lecture seule'
                      : 'Hors ligne — rien à observer',
                  style: TextStyle(color: colors.textMuted),
                ),
                trailing: const Icon(Icons.chevron_right),
                enabled: online,
                onTap: online
                    ? () => showSuperAdminImpersonationSheet(context, ref)
                    : null,
              ),
            ),
          ],
          const SizedBox(height: 16),
          // En observation, la seule sortie proposée ici est le retour à soi :
          // « se déconnecter » déconnecterait le super admin, et « supprimer
          // mon compte » viserait sa propre fiche, pas celle qu'il regarde.
          if (impersonating)
            ListTile(
              leading: Icon(Icons.visibility_off_outlined, color: colors.terracotta),
              title: Text(
                'Quitter la vue de ${me?.firstName ?? 'cette personne'}',
                style: TextStyle(color: colors.terracotta),
              ),
              onTap: () => stopImpersonation(ref),
            )
          else
            ListTile(
              leading: Icon(Icons.logout, color: colors.terracotta),
              title: Text('Se déconnecter', style: TextStyle(color: colors.terracotta)),
              onTap: () => ref.read(sessionControllerProvider.notifier).logout(),
            ),
        ],
      ),
      // Suppression de compte : épinglée tout en bas de la page, discrète, pour
      // ne pas la confondre avec « Se déconnecter » — mais accessible (stores).
      // Masquée en observation : elle viserait le compte du super admin.
      bottomNavigationBar: impersonating
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => context.push(AppRoutes.deleteAccount),
                      child: Text(
                        'Supprimer mon compte',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 13,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  String _roleLabel(Role role) => switch (role) {
    Role.member => 'Membre',
    Role.admin => 'Admin de branche',
    Role.superAdmin => 'Super admin',
  };
}
