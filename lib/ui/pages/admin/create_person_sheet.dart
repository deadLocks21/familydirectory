import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/date_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Création d'une fiche **sans ancre** — réservée au super admin.
///
/// Sans lien, la fiche naît hors du graphe : c'est le geste qui amorce une
/// branche entière. On la rattache ensuite via « Liens de parenté ».
Future<void> showCreatePersonSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: const _CreatePersonSheet(),
    ),
  );
}

class _CreatePersonSheet extends ConsumerStatefulWidget {
  const _CreatePersonSheet();

  @override
  ConsumerState<_CreatePersonSheet> createState() => _CreatePersonSheetState();
}

class _CreatePersonSheetState extends ConsumerState<_CreatePersonSheet> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _maiden = TextEditingController();
  final _phone = TextEditingController();
  Gender _gender = Gender.unknown;
  DateTime? _birthDate;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_first, _last, _maiden, _phone]) {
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
      await ref.read(adminServiceProvider).createPerson(
            NewPerson(
              firstName: _first.text.trim(),
              lastName: _last.text.trim(),
              maidenName: _maiden.text.trim().isEmpty ? null : _maiden.text.trim(),
              gender: _gender,
              birthDate: _birthDate,
              phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            ),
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
    final superMode = ref.watch(adminModeControllerProvider) == AdminMode.superView;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nouvelle fiche', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Sans lien de parenté. Rattache-la ensuite via « Liens de parenté ».',
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
            if (!superMode) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.extendedBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Active le mode super admin dans Réglages : une fiche sans ancre '
                  'n’est créable que là.',
                  style: TextStyle(color: colors.onExtended, fontSize: 12),
                ),
              ),
            ],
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
            TextField(
              controller: _maiden,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nom de naissance (optionnel)',
                border: OutlineInputBorder(),
              ),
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
                    : const Text('Créer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
