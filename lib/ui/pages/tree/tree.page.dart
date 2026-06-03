import 'package:family_directory/core/application/dtos/tree_node.dto.dart';
import 'package:family_directory/infrastructure/api/providers/data.providers.dart';
import 'package:family_directory/ui/router/app_router.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:family_directory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Arbre ego-centré (BRIEF §5.5). Seul écran qui montre les défunts (✝).
/// Rendu par bandes de génération (ascendants en haut, descendants en bas).
class TreePage extends ConsumerWidget {
  const TreePage({super.key});

  String _generationLabel(int g) {
    if (g < -1) return 'Ascendants (${-g} gén.)';
    if (g == -1) return 'Parents';
    if (g == 0) return 'Ma génération';
    if (g == 1) return 'Enfants';
    return 'Descendants ($g gén.)';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);

    return viewAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (view) {
        final nodes = service.treeNodes(view);
        final byGen = <int, List<TreeNodeDto>>{};
        for (final n in nodes) {
          byGen.putIfAbsent(n.generation, () => []).add(n);
        }
        final generations = byGen.keys.toList()..sort();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            for (final g in generations) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Text(
                  _generationLabel(g),
                  style: TextStyle(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final n in byGen[g]!)
                    _TreeNodeCard(
                      node: n,
                      onTap: () => context.push(AppRoutes.person(n.person.id)),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _TreeNodeCard extends StatelessWidget {
  final TreeNodeDto node;
  final VoidCallback onTap;
  const _TreeNodeCard({required this.node, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final p = node.person;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: p.isDeceased ? colors.surfaceAlt : colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          children: [
            PersonAvatar(person: p, radius: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.isDeceased ? '✝ ${p.firstName}' : p.firstName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.isDeceased ? colors.deceased : colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    p.isDeceased && p.deathYear != null ? '† ${p.deathYear}' : p.relationLabel,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
