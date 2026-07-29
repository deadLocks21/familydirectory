import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/links.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/date_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// « Mon couple évolue » — mariage, séparation, divorce, veuvage.
///
/// On modifie l'union **en place** : elle garde son identité et sa date de
/// début. Casser puis reposer le lien perdrait l'histoire du couple.
Future<void> showUnionStatusSheet(
  BuildContext context,
  WidgetRef ref, {
  required FamilyUnion union,
  required String partnerName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _UnionStatusSheet(union: union, partnerName: partnerName),
    ),
  );
}

class _UnionStatusSheet extends ConsumerStatefulWidget {
  final FamilyUnion union;
  final String partnerName;
  const _UnionStatusSheet({required this.union, required this.partnerName});

  @override
  ConsumerState<_UnionStatusSheet> createState() => _UnionStatusSheetState();
}

class _UnionStatusSheetState extends ConsumerState<_UnionStatusSheet> {
  late UnionStatus _status;
  late DateTime? _endedOn;
  bool _saving = false;
  String? _error;

  /// Les statuts qui referment une union : eux seuls appellent une date de fin.
  static const _closing = {UnionStatus.separated, UnionStatus.divorced, UnionStatus.widowed};

  @override
  void initState() {
    super.initState();
    _status = widget.union.status;
    _endedOn = widget.union.endedOn;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(lifeEventServiceProvider).updateUnion(
            widget.union.id,
            status: _status,
            endedOn: _endedOn,
            mode: ref.read(adminModeControllerProvider),
          );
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
    final closing = _closing.contains(_status);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Le couple évolue', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Avec ${widget.partnerName}', style: TextStyle(color: colors.textMuted)),
          const SizedBox(height: 16),
          DropdownButtonFormField<UnionStatus>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Statut', border: OutlineInputBorder()),
            items: UnionStatus.values
                .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                .toList(),
            onChanged: (s) => setState(() => _status = s ?? _status),
          ),
          if (closing) ...[
            const SizedBox(height: 12),
            DateField(
              label: 'Depuis le (optionnel)',
              value: _endedOn,
              onChanged: (d) => setState(() => _endedOn = d),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: colors.terracotta)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enregistrer'),
            ),
          ),
        ],
      ),
    );
  }
}
