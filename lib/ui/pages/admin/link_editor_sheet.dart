import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Édition **libre** du graphe autour d'une personne.
///
/// C'est ce que l'app ne propose jamais à un membre : rattacher n'importe qui à
/// n'importe qui, et détacher. Le serveur borne quand même l'admin de branche à
/// son voisinage.
Future<void> showLinkEditorSheet(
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
      child: _LinkEditorSheet(person: person),
    ),
  );
}

class _LinkEditorSheet extends ConsumerStatefulWidget {
  final SelfPerson person;
  const _LinkEditorSheet({required this.person});

  @override
  ConsumerState<_LinkEditorSheet> createState() => _LinkEditorSheetState();
}

class _LinkEditorSheetState extends ConsumerState<_LinkEditorSheet> {
  final _search = TextEditingController();
  String _query = '';
  LinkType _type = LinkType.child;
  SelfPerson? _other;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  AdminMode get _mode => ref.read(adminModeControllerProvider);

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      ref.invalidate(egocentricViewProvider);
      ref.invalidate(adminPersonsProvider);
      if (mounted) setState(() => _busy = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _addLink() async {
    final other = _other;
    if (other == null) return;
    final admin = ref.read(adminServiceProvider);
    final me = widget.person.id;
    await _run(() async {
      switch (_type) {
        case LinkType.parent:
          // « other » devient le parent de la personne affichée.
          await admin.linkParentChild(parentId: other.id, childId: me, mode: _mode);
        case LinkType.child:
          await admin.linkParentChild(parentId: me, childId: other.id, mode: _mode);
        case LinkType.spouse:
          await admin.linkUnion(
            personAId: me,
            personBId: other.id,
            status: UnionStatus.partners,
            mode: _mode,
          );
      }
    });
    if (mounted) setState(() => _other = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final view = ref.watch(egocentricViewProvider).value;
    final all = ref.watch(adminPersonsProvider).value ?? const <SelfPerson>[];
    final id = widget.person.id;

    String nameOf(String personId) =>
        all.where((p) => p.id == personId).firstOrNull?.fullName ?? 'Fiche hors de ta vue';

    final parents = view?.parentChild.where((l) => l.childId == id).toList() ?? const [];
    final children = view?.parentChild.where((l) => l.parentId == id).toList() ?? const [];
    final unions = view?.unions.where((u) => u.partnerOf(id) != null).toList() ?? const [];

    final candidates = all
        .where((p) => p.id != id)
        .where((p) => _query.isEmpty || p.fullName.toLowerCase().contains(_query))
        .take(20)
        .toList();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Liens de ${widget.person.firstName}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),

            if (view == null)
              Text(
                'Passe en mode super admin pour voir les liens de cette fiche.',
                style: TextStyle(color: colors.textMuted, fontSize: 12),
              )
            else ...[
              if (parents.isEmpty && children.isEmpty && unions.isEmpty)
                Text('Aucun lien.', style: TextStyle(color: colors.textMuted)),
              for (final l in parents)
                _LinkRow(
                  label: 'Parent · ${nameOf(l.parentId)}',
                  onDelete: _busy
                      ? null
                      : () => _run(() => ref
                          .read(adminServiceProvider)
                          .unlinkParentChild(l.id, mode: _mode)),
                ),
              for (final l in children)
                _LinkRow(
                  label: 'Enfant · ${nameOf(l.childId)}',
                  onDelete: _busy
                      ? null
                      : () => _run(() => ref
                          .read(adminServiceProvider)
                          .unlinkParentChild(l.id, mode: _mode)),
                ),
              for (final u in unions)
                _LinkRow(
                  label: 'Conjoint·e · ${nameOf(u.partnerOf(id)!)} (${u.status.label})',
                  onDelete: _busy
                      ? null
                      : () => _run(
                          () => ref.read(adminServiceProvider).unlinkUnion(u.id, mode: _mode)),
                ),
            ],

            const SizedBox(height: 20),
            Text('Rattacher', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<LinkType>(
              segments: LinkType.values
                  .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                  .toList(),
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 8),
            Text(
              switch (_type) {
                LinkType.parent => 'La personne choisie devient le parent.',
                LinkType.child => 'La personne choisie devient l’enfant.',
                LinkType.spouse => 'Les deux forment un couple.',
              },
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Chercher une personne',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: candidates.length,
                itemBuilder: (_, i) {
                  final p = candidates[i];
                  final selected = _other?.id == p.id;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(p.fullName),
                    trailing:
                        selected ? Icon(Icons.check_circle, color: colors.accent) : null,
                    onTap: () => setState(() => _other = selected ? null : p),
                  );
                },
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: colors.terracotta)),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy || _other == null ? null : _addLink,
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Rattacher'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  final String label;
  final VoidCallback? onDelete;
  const _LinkRow({required this.label, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label),
      trailing: IconButton(
        tooltip: 'Détacher',
        icon: Icon(Icons.link_off, color: colors.terracotta, size: 20),
        onPressed: onDelete,
      ),
    );
  }
}
