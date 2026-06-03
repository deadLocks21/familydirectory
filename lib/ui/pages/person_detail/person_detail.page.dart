import 'package:family_directory/core/application/dtos/person.dto.dart';
import 'package:family_directory/infrastructure/api/providers/data.providers.dart';
import 'package:family_directory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:family_directory/infrastructure/providers/app.providers.dart';
import 'package:family_directory/ui/pages/person_edit/person_edit_sheet.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:family_directory/ui/widgets/link_pill.dart';
import 'package:family_directory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PersonDetailPage extends ConsumerWidget {
  final String personId;
  const PersonDetailPage({super.key, required this.personId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);
    final online = ref.watch(connectivityStatusProvider).value ?? true;

    return Scaffold(
      appBar: AppBar(title: const Text('Fiche')),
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
              if (person.age != null && !person.isDeceased)
                _InfoTile(icon: Icons.cake_outlined, label: '${person.age} ans'),
              if (person.isDeceased && person.deathYear != null)
                _InfoTile(icon: Icons.local_florist_outlined, label: 'Décédé·e en ${person.deathYear}'),
              if (person.phoneNumber != null)
                _InfoTile(icon: Icons.phone_outlined, label: person.phoneNumber!),
              if (household != null)
                _InfoTile(
                  icon: Icons.home_outlined,
                  label: person.exactAddress ?? '${household.city}${household.region != null ? ', ${household.region}' : ''}',
                ),
              if (person.tier.name == 'extended')
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Famille étendue : seule la ville est visible.',
                    style: TextStyle(color: colors.textMuted, fontSize: 12),
                  ),
                ),
              if (person.canEdit) ...[
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: online
                      ? () => showPersonEditSheet(context, ref, existing: domain)
                      : null,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Modifier la fiche'),
                ),
                const SizedBox(height: 8),
                if (!person.isSelf)
                  OutlinedButton.icon(
                    onPressed: online ? () => _confirmDelete(context, ref, service, person) : null,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Retirer de la tribu'),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    dynamic service,
    PersonDto person,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Retirer ${person.firstName} ?'),
        content: const Text('La fiche sera masquée (suppression douce).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Retirer')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final mode = ref.read(adminModeControllerProvider);
    try {
      await ref.read(personEditServiceProvider).deletePerson(person.id, mode: mode);
      ref.invalidate(egocentricViewProvider);
      if (context.mounted) Navigator.of(context).pop();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }
}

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
