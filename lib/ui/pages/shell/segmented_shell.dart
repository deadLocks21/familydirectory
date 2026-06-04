import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/ui/pages/person_edit/person_edit_sheet.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/offline_banner.dart';
import 'package:familydirectory/ui/widgets/tribu_bottom_bar.dart';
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
      // La barre flottante passe par-dessus le contenu (qui s'étend derrière).
      extendBody: true,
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
      floatingActionButton: index != 0
          ? null
          : FloatingActionButton.extended(
              onPressed: online ? () => showPersonEditSheet(context, ref) : null,
              backgroundColor: online ? colors.accent : colors.deceased,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Ajouter'),
            ),
      bottomNavigationBar: TribuBottomBar(
        selectedIndex: index,
        onChanged: (i) {
          switch (i) {
            case 1:
              context.go(AppRoutes.map);
            case 2:
              context.go(AppRoutes.tree);
            default:
              context.go(AppRoutes.directory);
          }
        },
        items: const [
          TribuBottomBarItem(
            icon: Icons.list_outlined,
            selectedIcon: Icons.list,
            label: 'Annuaire',
          ),
          TribuBottomBarItem(
            icon: Icons.map_outlined,
            selectedIcon: Icons.map,
            label: 'Carte',
          ),
          TribuBottomBarItem(
            icon: Icons.account_tree_outlined,
            selectedIcon: Icons.account_tree,
            label: 'Arbre',
          ),
        ],
      ),
      body: Column(
        children: [
          if (!online) const OfflineBanner(),
          Expanded(child: child),
        ],
      ),
    );
  }
}
