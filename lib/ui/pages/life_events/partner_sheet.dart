import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/date_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// « Je me mets en couple » — la personne rejoint la tribu par son union.
Future<void> showPartnerSheet(
  BuildContext context,
  WidgetRef ref, {
  required Person anchor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _PartnerSheet(anchor: anchor),
    ),
  );
}

class _PartnerSheet extends ConsumerStatefulWidget {
  final Person anchor;
  const _PartnerSheet({required this.anchor});

  @override
  ConsumerState<_PartnerSheet> createState() => _PartnerSheetState();
}

class _PartnerSheetState extends ConsumerState<_PartnerSheet> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  Gender _gender = Gender.unknown;
  DateTime? _birthDate;
  UnionStatus _status = UnionStatus.partners;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_first, _last, _phone]) {
      c.dispose();
    }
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
      await ref.read(lifeEventServiceProvider).addPartner(
            anchorId: widget.anchor.id,
            firstName: _first.text.trim(),
            lastName: _last.text.trim(),
            status: _status,
            birthDate: _birthDate,
            gender: _gender,
            phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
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
          Text('Un nouveau couple', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Conjoint·e de ${widget.anchor.firstName}',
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
          DropdownButtonFormField<UnionStatus>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Statut', border: OutlineInputBorder()),
            items: UnionStatus.values
                .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                .toList(),
            onChanged: (s) => setState(() => _status = s ?? UnionStatus.partners),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Gender>(
            initialValue: _gender,
            decoration: const InputDecoration(labelText: 'Genre', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: Gender.female, child: Text('Femme')),
              DropdownMenuItem(value: Gender.male, child: Text('Homme')),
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
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Téléphone (optionnel)',
              hintText: '+33…',
              helperText: 'Avec son numéro, la personne pourra réclamer sa fiche.',
              border: OutlineInputBorder(),
            ),
          ),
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
                  : const Text('Ajouter'),
            ),
          ),
        ],
      ),
    );
  }
}
