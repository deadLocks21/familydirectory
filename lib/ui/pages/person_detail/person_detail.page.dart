import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/ui/pages/person_edit/person_edit_sheet.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/link_pill.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PersonDetailPage extends ConsumerWidget {
  final String personId;
  const PersonDetailPage({super.key, required this.personId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final online = ref.watch(connectivityStatusProvider).value ?? true;
    final editable = viewAsync.value?.persons.where((p) => p.id == personId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiche'),
        actions: [
          if (editable != null && editable.canEdit)
            IconButton(
              tooltip: 'Modifier la fiche',
              icon: const Icon(Icons.settings_outlined),
              onPressed: online
                  ? () => showPersonEditSheet(context, ref, existing: editable)
                  : null,
            ),
        ],
      ),
      body: viewAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (view) {
          final domain = view.persons.where((p) => p.id == personId).firstOrNull;
          if (domain == null) {
            return const Center(child: Text('Personne introuvable ou hors de ton périmètre.'));
          }
          final person = PersonDto.fromDomain(domain, view.householdById(domain.householdId));
          final household = view.householdById(domain.householdId);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(child: PersonAvatar(person: person, radius: 44)),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  person.isDeceased ? '✝ ${person.fullName}' : person.fullName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (person.maidenName != null)
                Center(
                  child: Text('née ${person.maidenName}', style: TextStyle(color: colors.textMuted)),
                ),
              const SizedBox(height: 10),
              Center(child: LinkPill(label: person.relationLabel, category: person.category)),
              const SizedBox(height: 24),
              if (person.birthDate != null && !person.isDeceased)
                _InfoTile(
                  icon: Icons.cake_outlined,
                  label: person.age != null
                      ? '${_formatDate(person.birthDate!)} · ${person.age} ans'
                      : _formatDate(person.birthDate!),
                ),
              if (person.isDeceased && person.deathYear != null)
                _InfoTile(icon: Icons.local_florist_outlined, label: 'Décédé·e en ${person.deathYear}'),
              if (person.phoneNumber != null)
                _InfoTile(icon: Icons.phone_outlined, label: person.phoneNumber!),
              if (household != null)
                _InfoTile(
                  icon: Icons.home_outlined,
                  label: person.exactAddress ?? household.city,
                ),
              if (person.tier.name == 'extended')
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Famille étendue : seule la ville est visible.',
                    style: TextStyle(color: colors.textMuted, fontSize: 12),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

}

String _formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoTile({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: colors.textMuted, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(color: colors.textPrimary))),
        ],
      ),
    );
  }
}
