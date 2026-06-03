import 'package:family_directory/infrastructure/api/providers/data.providers.dart';
import 'package:family_directory/ui/router/app_router.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:family_directory/ui/widgets/member_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class DirectoryPage extends ConsumerStatefulWidget {
  const DirectoryPage({super.key});

  @override
  ConsumerState<DirectoryPage> createState() => _DirectoryPageState();
}

class _DirectoryPageState extends ConsumerState<DirectoryPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Rechercher un nom, une ville…',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.outline),
              ),
            ),
          ),
        ),
        Expanded(
          child: viewAsync.when(
            data: (view) {
              final people = service.directory(view, query: _query);
              if (people.isEmpty) {
                return Center(
                  child: Text('Aucun résultat.', style: TextStyle(color: colors.textMuted)),
                );
              }
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(egocentricViewProvider),
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: people.length,
                  itemBuilder: (_, i) => MemberCard(
                    person: people[i],
                    onTap: () => context.push(AppRoutes.person(people[i].id)),
                  ),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => _ErrorView(message: '$e', onRetry: () => ref.invalidate(egocentricViewProvider)),
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: colors.textMuted, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: TextStyle(color: colors.textMuted)),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}
