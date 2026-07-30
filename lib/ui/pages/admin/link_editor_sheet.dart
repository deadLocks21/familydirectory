import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/life_events/union_status_sheet.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/tribu_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Édition **libre** du graphe autour d'une personne.
///
/// C'est ce que l'app ne propose jamais à un membre : rattacher n'importe qui à
/// n'importe qui, corriger un lien existant, le détacher. Le serveur borne quand
/// même l'admin de branche à son voisinage.
///
/// Corriger prime sur détacher : changer la nature d'une filiation ou le statut
/// d'un couple n'oblige plus à casser le lien puis à le reposer.
Future<void> showLinkEditorSheet(
  BuildContext context,
  WidgetRef ref, {
  required SelfPerson person,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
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
  ParentKind _kind = ParentKind.biological;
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

  /// Corrige la nature d'une filiation existante.
  Future<void> _editKind(String linkId, ParentKind current) async {
    final picked = await showDialog<ParentKind>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Nature de la filiation'),
        children: [
          for (final k in ParentKind.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(k),
              child: Row(
                children: [
                  Icon(
                    k == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(k.label),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked == null || picked == current) return;
    await _run(
      () => ref
          .read(adminServiceProvider)
          .updateParentChild(linkId, picked, mode: _mode),
    );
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
          await admin.linkParentChild(
            parentId: other.id,
            childId: me,
            kind: _kind,
            mode: _mode,
          );
        case LinkType.child:
          await admin.linkParentChild(
            parentId: me,
            childId: other.id,
            kind: _kind,
            mode: _mode,
          );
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
        all.where((p) => p.id == personId).firstOrNull?.fullName ??
        'Fiche hors de ta vue';

    final parents =
        view?.parentChild.where((l) => l.childId == id).toList() ?? const [];
    final children =
        view?.parentChild.where((l) => l.parentId == id).toList() ?? const [];
    final unions =
        view?.unions.where((u) => u.partnerOf(id) != null).toList() ?? const [];

    final candidates = all
        .where((p) => p.id != id)
        .where(
          (p) => _query.isEmpty || p.fullName.toLowerCase().contains(_query),
        )
        .take(20)
        .toList();

    return TribuSheet(
      title: 'Liens de ${widget.person.firstName}',
      children: [
        if (view == null)
          Text(
            'Passe en mode super admin pour voir les liens de cette fiche.',
            style: TextStyle(color: colors.textMuted, fontSize: 12),
          )
        else ...[
          if (parents.isEmpty && children.isEmpty && unions.isEmpty)
            Text('Aucun lien.', style: TextStyle(color: colors.textMuted)),
          // Chaque lien s'ouvre pour être corrigé — on ne casse plus un lien
          // juste pour en changer un détail.
          for (final l in parents)
            _LinkRow(
              label: 'Parent · ${nameOf(l.parentId)}',
              detail: l.kind.label,
              onTap: _busy ? null : () => _editKind(l.id, l.kind),
              onDelete: _busy
                  ? null
                  : () => _run(
                      () => ref
                          .read(adminServiceProvider)
                          .unlinkParentChild(l.id, mode: _mode),
                    ),
            ),
          for (final l in children)
            _LinkRow(
              label: 'Enfant · ${nameOf(l.childId)}',
              detail: l.kind.label,
              onTap: _busy ? null : () => _editKind(l.id, l.kind),
              onDelete: _busy
                  ? null
                  : () => _run(
                      () => ref
                          .read(adminServiceProvider)
                          .unlinkParentChild(l.id, mode: _mode),
                    ),
            ),
          for (final u in unions)
            _LinkRow(
              label: 'Conjoint·e · ${nameOf(u.partnerOf(id)!)}',
              detail: u.status.label,
              onTap: _busy
                  ? null
                  : () => showUnionStatusSheet(
                      context,
                      ref,
                      union: u,
                      partnerName: nameOf(u.partnerOf(id)!),
                    ),
              onDelete: _busy
                  ? null
                  : () => _run(
                      () => ref
                          .read(adminServiceProvider)
                          .unlinkUnion(u.id, mode: _mode),
                    ),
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
        Text(switch (_type) {
          LinkType.parent => 'La personne choisie devient le parent.',
          LinkType.child => 'La personne choisie devient l’enfant.',
          LinkType.spouse => 'Les deux forment un couple.',
        }, style: TextStyle(color: colors.textMuted, fontSize: 12)),
        // La nature de la filiation se choisit à la pose : la laisser
        // toujours « biologique » par défaut effacerait les adoptions et
        // les belles-filiations que le modèle sait pourtant représenter.
        if (_type != LinkType.spouse) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<ParentKind>(
            initialValue: _kind,
            decoration: const InputDecoration(
              labelText: 'Nature de la filiation',
              border: OutlineInputBorder(),
            ),
            items: ParentKind.values
                .map((k) => DropdownMenuItem(value: k, child: Text(k.label)))
                .toList(),
            onChanged: (k) =>
                setState(() => _kind = k ?? ParentKind.biological),
          ),
        ],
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
                trailing: selected
                    ? Icon(Icons.check_circle, color: colors.accent)
                    : null,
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
    );
  }
}

class _LinkRow extends StatelessWidget {
  final String label;
  final String detail;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  const _LinkRow({
    required this.label,
    required this.detail,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label),
      subtitle: Text(
        detail,
        style: TextStyle(color: colors.textMuted, fontSize: 12),
      ),
      // Modifier est le geste courant, détacher l'exception : le premier est
      // sur la ligne entière, le second derrière une icône dédiée.
      onTap: onTap,
      trailing: IconButton(
        tooltip: 'Détacher',
        icon: Icon(Icons.link_off, color: colors.terracotta, size: 20),
        onPressed: onDelete,
      ),
    );
  }
}
