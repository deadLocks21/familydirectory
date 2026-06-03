import 'package:family_directory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:family_directory/ui/pages/person_edit/person_edit_sheet.dart';
import 'package:family_directory/ui/router/app_router.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:family_directory/ui/widgets/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Coquille à 3 vues du même graphe filtré (BRIEF §11.3). Le segmented button
/// bascule la représentation, pas le contenu.
class SegmentedShell extends ConsumerWidget {
  final Widget child;
  const SegmentedShell({super.key, required this.child});

  int _indexFor(String location) {
    if (location.startsWith(AppRoutes.map)) return 1;
    if (location.startsWith(AppRoutes.tree)) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final location = GoRouterState.of(context).matchedLocation;
    final index = _indexFor(location);
    final online = ref.watch(connectivityStatusProvider).value ?? true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ma Tribu'),
        actions: [
          IconButton(
            tooltip: 'Anniversaires',
            icon: const Icon(Icons.cake_outlined),
            onPressed: () => context.push(AppRoutes.birthdays),
          ),
          IconButton(
            tooltip: 'Profil & réglages',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      floatingActionButton: index == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: online ? () => showPersonEditSheet(context, ref) : null,
              backgroundColor: online ? colors.accent : colors.deceased,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Ajouter'),
            ),
      body: Column(
        children: [
          if (!online) const OfflineBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Annuaire'), icon: Icon(Icons.list)),
                ButtonSegment(value: 1, label: Text('Carte'), icon: Icon(Icons.map_outlined)),
                ButtonSegment(value: 2, label: Text('Arbre'), icon: Icon(Icons.account_tree_outlined)),
              ],
              selected: {index},
              showSelectedIcon: false,
              onSelectionChanged: (s) {
                switch (s.first) {
                  case 1:
                    context.go(AppRoutes.map);
                  case 2:
                    context.go(AppRoutes.tree);
                  default:
                    context.go(AppRoutes.directory);
                }
              },
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
