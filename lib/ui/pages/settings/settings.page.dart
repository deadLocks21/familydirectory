import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/household_edit/household_edit_sheet.dart';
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
    final online = ref.watch(connectivityStatusProvider).value ?? true;
    // Mon foyer (pour éditer mon adresse), depuis la vue égocentrée.
    final view = ref.watch(egocentricViewProvider).value;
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
          if (myHousehold != null) ...[
            Card(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.outline),
              ),
              child: ListTile(
                leading: Icon(Icons.home_outlined, color: colors.accent),
                title: const Text('Mon adresse'),
                subtitle: Text(
                  myHousehold.hasExactAddress ? myHousehold.oneLineAddress : myHousehold.city,
                  style: TextStyle(color: colors.textMuted),
                ),
                trailing: const Icon(Icons.settings_outlined),
                enabled: online,
                onTap: online
                    ? () => showHouseholdEditSheet(context, ref, household: myHousehold)
                    : null,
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
