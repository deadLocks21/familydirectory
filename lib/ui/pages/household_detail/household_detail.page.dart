import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/ui/pages/household_edit/household_edit_sheet.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/link_pill.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Détail d'un foyer (depuis l'Annuaire) : adresse + liste des habitants.
class HouseholdDetailPage extends ConsumerWidget {
  final String householdId;
  const HouseholdDetailPage({super.key, required this.householdId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);
    final online = ref.watch(connectivityStatusProvider).value ?? true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Foyer'),
        actions: [
          IconButton(
            tooltip: 'Modifier le foyer',
            icon: const Icon(Icons.settings_outlined),
            onPressed: online
                ? () {
                    final household = viewAsync.value?.householdById(householdId);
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
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: colors.outline),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: PersonAvatar(person: p, radius: 20),
                    title: Text(p.fullName),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LinkPill(label: p.relationLabel, category: p.category),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right, color: colors.textMuted),
                      ],
                    ),
                    onTap: () => context.push(AppRoutes.person(p.id)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
