import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/admin/admin_person_sheet.dart';
import 'package:familydirectory/ui/pages/admin/create_person_sheet.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// La **console de maintenance** (BRIEF §10.3).
///
/// Ici vivent les gestes transverses, ceux qui n'ont pas de contexte naturel :
/// retrouver quelqu'un dans toute la tribu, fusionner un doublon, transférer
/// une fiche, distribuer les rôles. Les gestes de la vie courante, eux, restent
/// sur la fiche de la personne concernée.
class AdminPage extends ConsumerStatefulWidget {
  const AdminPage({super.key});

  @override
  ConsumerState<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends ConsumerState<AdminPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final personsAsync = ref.watch(adminPersonsProvider);
    final online = ref.watch(connectivityStatusProvider).value ?? true;
    final mode = ref.watch(adminModeControllerProvider);
    final session = ref.watch(sessionControllerProvider);
    final me = switch (session) {
      Authenticated(:final session) => session.person,
      Claiming(:final session) => session.person,
      _ => null,
    };
    final isSuperAdmin = me?.role == Role.superAdmin;
    // Un super admin en mode « normal » prévisualise l'expérience bornée : ses
    // actions hors voisinage échoueront, d'où le rappel.
    final bounded = isSuperAdmin && mode == AdminMode.normal;
    final bannerDismissed = ref.watch(adminBannerDismissedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(adminPersonsProvider),
          ),
        ],
      ),
      // Créer une fiche sans ancre n'a de sens que pour un super admin : sans
      // lien, personne d'autre ne pourrait plus la rattacher au graphe.
      floatingActionButton: isSuperAdmin && online
          ? FloatingActionButton.extended(
              onPressed: () => showCreatePersonSheet(context, ref),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Nouvelle fiche'),
            )
          : null,
      body: Column(
        children: [
          if (bounded && !bannerDismissed)
            Container(
              width: double.infinity,
              color: colors.accentSoft,
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Mode « admin normal » : tu ne vois et ne modifies que ton voisinage. '
                        'Active le mode super admin dans Réglages pour agir partout.',
                        style: TextStyle(
                          color: colors.onAccentSoft,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Masquer ce rappel',
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    color: colors.onAccentSoft,
                    icon: const Icon(Icons.close),
                    onPressed: () =>
                        ref.read(adminBannerDismissedProvider.notifier).dismiss(),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Rechercher un nom, un numéro…',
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
          ),
          Expanded(
            child: personsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('$e', textAlign: TextAlign.center),
                ),
              ),
              data: (persons) {
                final filtered = _filter(persons);
                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      _query.isEmpty ? 'Aucune fiche.' : 'Aucun résultat.',
                      style: TextStyle(color: colors.textMuted),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: colors.outline),
                  itemBuilder: (_, i) {
                    final p = filtered[i];
                    return _PersonRow(
                      person: p,
                      isMe: p.id == me?.id,
                      onTap: online
                          ? () => showAdminPersonSheet(context, ref, person: p)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Recherche sur le nom et le numéro : ce sont les deux façons dont on
  /// retrouve quelqu'un quand on ne sait plus où il est dans l'arbre.
  List<SelfPerson> _filter(List<SelfPerson> persons) {
    final sorted = [...persons]
      ..sort((a, b) {
        final byLast = a.lastName.toLowerCase().compareTo(b.lastName.toLowerCase());
        return byLast != 0
            ? byLast
            : a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
      });
    if (_query.isEmpty) return sorted;
    return sorted.where((p) {
      final haystack = '${p.firstName} ${p.lastName} ${p.maidenName ?? ''} ${p.phoneNumber ?? ''}'
          .toLowerCase();
      return haystack.contains(_query);
    }).toList();
  }
}

class _PersonRow extends StatelessWidget {
  final SelfPerson person;
  final bool isMe;
  final VoidCallback? onTap;
  const _PersonRow({required this.person, required this.isMe, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final details = <String>[
      if (person.phoneNumber != null) person.phoneNumber!,
      if (person.deathDate != null) 'décédé·e',
      if (!person.claimed) 'non réclamée',
    ];
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.accentSoft,
        child: Text(
          '${person.firstName.isNotEmpty ? person.firstName[0] : ''}'
          '${person.lastName.isNotEmpty ? person.lastName[0] : ''}',
          style: TextStyle(color: colors.accent, fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      title: Row(
        children: [
          Flexible(child: Text(person.fullName, overflow: TextOverflow.ellipsis)),
          if (person.role != Role.member) ...[
            const SizedBox(width: 8),
            _RoleChip(role: person.role),
          ],
          if (isMe) ...[
            const SizedBox(width: 8),
            Text('(toi)', style: TextStyle(color: colors.textMuted, fontSize: 12)),
          ],
        ],
      ),
      subtitle: details.isEmpty
          ? null
          : Text(
              details.join(' · '),
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _RoleChip extends StatelessWidget {
  final Role role;
  const _RoleChip({required this.role});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        role == Role.superAdmin ? 'super admin' : 'admin',
        style: TextStyle(color: colors.onAccentSoft, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
