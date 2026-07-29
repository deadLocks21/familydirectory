import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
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
    final session = ref.watch(sessionControllerProvider);
    final SelfPerson? me = switch (session) {
      Authenticated(:final session) => session.person,
      Claiming(:final session) => session.person,
      _ => null,
    };
    final mode = ref.watch(adminModeControllerProvider);
    final isSuperAdmin = me?.role == Role.superAdmin;
    final isAdmin = isSuperAdmin || me?.role == Role.admin;
    final online = ref.watch(connectivityStatusProvider).value ?? true;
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
                enabled: online,
                onTap: online && view != null
                    ? () => showLifeEventsSheet(context, ref, person: mySelf, view: view)
                    : null,
              ),
            ),
            const SizedBox(height: 16),
          ],
          // La console de maintenance : doublons, transfert, rôles, liens
          // arbitraires. Invisible pour un membre, qui n'a rien à y faire.
          if (isAdmin) ...[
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
          if (isSuperAdmin)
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
          const SizedBox(height: 16),
          ListTile(
            leading: Icon(Icons.logout, color: colors.terracotta),
            title: Text('Se déconnecter', style: TextStyle(color: colors.terracotta)),
            onTap: () => ref.read(sessionControllerProvider.notifier).logout(),
          ),
        ],
      ),
      // Suppression de compte : épinglée tout en bas de la page, discrète, pour
      // ne pas la confondre avec « Se déconnecter » — mais accessible (stores).
      bottomNavigationBar: SafeArea(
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
