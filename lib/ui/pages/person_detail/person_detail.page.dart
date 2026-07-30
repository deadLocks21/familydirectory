import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/ui/pages/life_events/life_events_sheet.dart';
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
    // Les gestes d'écriture sont fermés hors ligne ET en observation :
    // `canEdit` vient du serveur pour la personne observée, mais l'écriture
    // elle-même reste refusée (BRIEF §10.4).
    final canAct = (ref.watch(connectivityStatusProvider).value ?? true) &&
        !ref.watch(isImpersonatingProvider);
    final editable = viewAsync.value?.persons.where((p) => p.id == personId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiche'),
        actions: [
          if (editable != null && editable.canEdit && viewAsync.value != null)
            IconButton(
              tooltip: 'Mettre à jour',
              icon: const Icon(Icons.settings_outlined),
              onPressed: canAct
                  ? () => showLifeEventsSheet(
                      context,
                      ref,
                      person: editable,
                      view: viewAsync.value!,
                    )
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
                  person.fullName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (person.maidenName != null)
                Center(
                  child: Text('née ${person.maidenName}', style: TextStyle(color: colors.textMuted)),
                ),
              const SizedBox(height: 10),
              // La pastille de lien garde sa couleur de catégorie, même pour un
              // défunt : on reste sa petite-fille, son frère.
              Center(child: LinkPill(label: person.relationLabel, category: person.category)),
              if (person.isDeceased) ...[
                const SizedBox(height: 10),
                Center(child: _MemorialLine(person: person)),
              ],
              const SizedBox(height: 24),
              if (person.birthDate != null)
                _InfoTile(
                  // Pas de gâteau d'anniversaire sur la fiche d'un défunt.
                  icon: person.isDeceased
                      ? Icons.event_outlined
                      : Icons.cake_outlined,
                  // Pas d'âge pour un défunt : `age` compte jusqu'à aujourd'hui
                  // (faux), et l'âge au décès est inutilement dur à lire.
                  label: person.isDeceased || person.age == null
                      ? _formatDate(person.birthDate!)
                      : '${_formatDate(person.birthDate!)} · ${person.age} ans',
                ),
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

/// Mention de mémoire : une ligne calme sous la pastille de lien, à la place de
/// l'ancien « ✝ » collé au nom et du « Décédé·e en … » d'état civil.
class _MemorialLine extends StatelessWidget {
  final PersonDto person;
  const _MemorialLine({required this.person});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: colors.deceasedSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        person.lifeSpan == null ? 'En mémoire' : 'En mémoire · ${person.lifeSpan}',
        style: TextStyle(
          color: colors.onDeceasedSoft,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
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
