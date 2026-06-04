import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/address_autocomplete_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet d'édition d'une fiche (BRIEF §11.4) avec bloc Foyer.
/// Édition seule : l'ajout de membres est réservé aux admins (hors app mobile).
Future<void> showPersonEditSheet(BuildContext context, WidgetRef ref, {required Person existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _PersonEditSheet(existing: existing),
    ),
  );
}

class _PersonEditSheet extends ConsumerStatefulWidget {
  final Person existing;
  const _PersonEditSheet({required this.existing});

  @override
  ConsumerState<_PersonEditSheet> createState() => _PersonEditSheetState();
}

class _PersonEditSheetState extends ConsumerState<_PersonEditSheet> {
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _phone;
  Gender _gender = Gender.unknown;
  DateTime? _birthDate;

  bool _ownAddress = false;
  AddressSuggestion? _address; // adresse choisie via l'autocomplétion Mapbox

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _first = TextEditingController(text: e.firstName);
    _last = TextEditingController(text: e.lastName);
    _phone = TextEditingController(text: e.phoneNumber ?? '');
    _gender = e.gender;
    _birthDate = e.birthDate;
  }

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
    final mode = ref.read(adminModeControllerProvider);
    final editService = ref.read(personEditServiceProvider);
    final householdService = ref.read(householdServiceProvider);
    try {
      await editService.updatePerson(
        widget.existing.id,
        PersonPatch(
          firstName: _first.text.trim(),
          lastName: _last.text.trim(),
          gender: _gender.wire,
          birthDate: _birthDate,
          phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          phoneNumberProvided: true,
        ),
        mode: mode,
      );
      if (_ownAddress && _address != null) {
        await householdService.create(_household(widget.existing.id, _address!), mode: mode);
      }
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

  NewHousehold _household(String personId, AddressSuggestion a) => NewHousehold(
        addressLine1: a.addressLine1,
        postalCode: a.postalCode,
        city: a.city,
        country: a.country,
        latitude: a.latitude,
        longitude: a.longitude,
        assignPersonId: personId,
      );

  /// La personne partage-t-elle le foyer d'un de ses parents ? Le switch
  /// « A sa propre adresse » n'a de sens que dans ce cas (pour l'en sortir).
  bool _livesWithParents() {
    final view = ref.watch(egocentricViewProvider).value;
    final hid = widget.existing.householdId;
    if (view == null || hid == null) return false;
    final parentIds = view.parentChild
        .where((l) => l.childId == widget.existing.id)
        .map((l) => l.parentId)
        .toSet();
    return view.persons.any((p) => parentIds.contains(p.id) && p.householdId == hid);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final showOwnAddress = _livesWithParents();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Modifier la fiche',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _first,
            decoration: const InputDecoration(labelText: 'Prénom', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _last,
            decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder()),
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
          _DateField(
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
          if (showOwnAddress) ...[
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('A sa propre adresse'),
              subtitle: Text(
                _ownAddress ? 'Renseigne l’adresse du foyer' : 'Sinon : vit chez ses parents',
                style: TextStyle(color: colors.textMuted, fontSize: 12),
              ),
              value: _ownAddress,
              onChanged: (v) => setState(() => _ownAddress = v),
            ),
            if (_ownAddress)
              AddressAutocompleteField(
                onSelected: (s) => setState(() => _address = s),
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
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Enregistrer'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  const _DateField({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime(2000),
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(label: Text(label), border: const OutlineInputBorder()),
        child: Text(
          value == null
              ? 'Choisir une date'
              : '${value!.day.toString().padLeft(2, '0')}/${value!.month.toString().padLeft(2, '0')}/${value!.year}',
        ),
      ),
    );
  }
}
