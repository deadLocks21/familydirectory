import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fusion de doublons : `person` est la fiche **conservée**, celle qu'on choisit
/// ici est absorbée (ses liens sont repointés, puis elle est soft-supprimée).
Future<void> showMergeSheet(
  BuildContext context,
  WidgetRef ref, {
  required SelfPerson person,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _MergeSheet(person: person),
    ),
  );
}

class _MergeSheet extends ConsumerStatefulWidget {
  final SelfPerson person;
  const _MergeSheet({required this.person});

  @override
  ConsumerState<_MergeSheet> createState() => _MergeSheetState();
}

class _MergeSheetState extends ConsumerState<_MergeSheet> {
  final _search = TextEditingController();
  String _query = '';
  SelfPerson? _duplicate;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _merge() async {
    final dup = _duplicate;
    if (dup == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(adminServiceProvider).merge(
            sourceId: dup.id,
            targetId: widget.person.id,
            mode: ref.read(adminModeControllerProvider),
          );
      ref.invalidate(adminPersonsProvider);
      ref.invalidate(egocentricViewProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final candidates = (ref.watch(adminPersonsProvider).value ?? const <SelfPerson>[])
        .where((p) => p.id != widget.person.id)
        .where((p) =>
            _query.isEmpty || p.fullName.toLowerCase().contains(_query))
        .take(30)
        .toList();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fusionner un doublon', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'On garde ${widget.person.fullName}. La fiche choisie sera absorbée : '
              'ses liens sont repointés, puis elle disparaît.',
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Chercher la fiche en double',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: candidates.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text('Aucun résultat.', style: TextStyle(color: colors.textMuted)),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: candidates.length,
                      itemBuilder: (_, i) {
                        final p = candidates[i];
                        final selected = _duplicate?.id == p.id;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(p.fullName),
                          subtitle: p.phoneNumber == null
                              ? null
                              : Text(
                                  p.phoneNumber!,
                                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                                ),
                          trailing: selected
                              ? Icon(Icons.check_circle, color: colors.accent)
                              : null,
                          selected: selected,
                          onTap: () => setState(() => _duplicate = selected ? null : p),
                        );
                      },
                    ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: colors.terracotta)),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving || _duplicate == null ? null : _merge,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _duplicate == null
                            ? 'Choisis une fiche'
                            : 'Absorber ${_duplicate!.fullName}',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
