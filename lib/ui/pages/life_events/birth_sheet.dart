import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/date_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// « Un enfant est né » — le geste de vie le plus courant.
///
/// L'enfant est rattaché à ses **deux** parents en un seul appel (transaction
/// serveur) : `parent` est l'ancre, le second parent est proposé parmi les
/// conjoint·e·s connu·e·s — au-delà, le serveur refuserait pour un membre.
Future<void> showBirthSheet(
  BuildContext context,
  WidgetRef ref, {
  required Person parent,
  required List<Person> possibleCoParents,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _BirthSheet(parent: parent, possibleCoParents: possibleCoParents),
    ),
  );
}

class _BirthSheet extends ConsumerStatefulWidget {
  final Person parent;
  final List<Person> possibleCoParents;
  const _BirthSheet({required this.parent, required this.possibleCoParents});

  @override
  ConsumerState<_BirthSheet> createState() => _BirthSheetState();
}

class _BirthSheetState extends ConsumerState<_BirthSheet> {
  late final TextEditingController _first;
  late final TextEditingController _last;
  Gender _gender = Gender.unknown;
  DateTime? _birthDate;
  String? _coParentId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _first = TextEditingController();
    // Le nom de famille du parent est le défaut le plus probable — modifiable.
    _last = TextEditingController(text: widget.parent.lastName);
    // Un seul conjoint connu : c'est presque toujours le bon, on le présélectionne.
    if (widget.possibleCoParents.length == 1) {
      _coParentId = widget.possibleCoParents.first.id;
    }
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_first.text.trim().isEmpty || _last.text.trim().isEmpty) {
      setState(() => _error = 'Prénom et nom obligatoires.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(lifeEventServiceProvider).recordBirth(
            parentId: widget.parent.id,
            coParentId: _coParentId,
            firstName: _first.text.trim(),
            lastName: _last.text.trim(),
            birthDate: _birthDate,
            gender: _gender,
            // L'enfant naît dans le foyer de son parent.
            householdId: widget.parent.householdId,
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Une naissance 🎉', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Enfant de ${widget.parent.firstName}',
            style: TextStyle(color: colors.textMuted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _first,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Prénom', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _last,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Gender>(
            initialValue: _gender,
            decoration: const InputDecoration(labelText: 'Genre', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: Gender.female, child: Text('Fille')),
              DropdownMenuItem(value: Gender.male, child: Text('Garçon')),
              DropdownMenuItem(value: Gender.other, child: Text('Autre')),
              DropdownMenuItem(value: Gender.unknown, child: Text('Non précisé')),
            ],
            onChanged: (g) => setState(() => _gender = g ?? Gender.unknown),
          ),
          const SizedBox(height: 12),
          DateField(
            label: 'Date de naissance',
            value: _birthDate,
            onChanged: (d) => setState(() => _birthDate = d),
          ),
          if (widget.possibleCoParents.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _coParentId,
              decoration: const InputDecoration(
                labelText: 'Second parent',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Aucun')),
                ...widget.possibleCoParents.map(
                  (p) => DropdownMenuItem<String?>(value: p.id, child: Text(p.fullName)),
                ),
              ],
              onChanged: (id) => setState(() => _coParentId = id),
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
                  : const Text('Ajouter l’enfant'),
            ),
          ),
        ],
      ),
    );
  }
}
