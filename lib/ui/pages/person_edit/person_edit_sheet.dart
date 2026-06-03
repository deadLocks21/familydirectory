import 'package:family_directory/core/application/dtos/session_state.dart';
import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/person.dart';
import 'package:family_directory/infrastructure/api/providers/data.providers.dart';
import 'package:family_directory/infrastructure/auth/providers/auth.providers.dart';
import 'package:family_directory/infrastructure/providers/app.providers.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet d'ajout / édition (BRIEF §11.4) avec bloc Foyer.
Future<void> showPersonEditSheet(BuildContext context, WidgetRef ref, {Person? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _PersonEditSheet(existing: existing),
    ),
  );
}

class _PersonEditSheet extends ConsumerStatefulWidget {
  final Person? existing;
  const _PersonEditSheet({this.existing});

  @override
  ConsumerState<_PersonEditSheet> createState() => _PersonEditSheetState();
}

class _PersonEditSheetState extends ConsumerState<_PersonEditSheet> {
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _phone;
  late final TextEditingController _bio;
  Gender _gender = Gender.unknown;
  DateTime? _birthDate;
  LinkType _linkType = LinkType.child;

  bool _ownAddress = false;
  final _line1 = TextEditingController();
  final _postal = TextEditingController();
  final _city = TextEditingController();
  final _country = TextEditingController(text: 'France');

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _first = TextEditingController(text: e?.firstName ?? '');
    _last = TextEditingController(text: e?.lastName ?? '');
    _phone = TextEditingController(text: e?.phoneNumber ?? '');
    _bio = TextEditingController(text: e?.bio ?? '');
    _gender = e?.gender ?? Gender.unknown;
    _birthDate = e?.birthDate;
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _phone, _bio, _line1, _postal, _city, _country]) {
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
      if (_isEdit) {
        await editService.updatePerson(
          widget.existing!.id,
          PersonPatch(
            firstName: _first.text.trim(),
            lastName: _last.text.trim(),
            gender: _gender.wire,
            birthDate: _birthDate,
            bio: _bio.text.trim().isEmpty ? null : _bio.text.trim(),
            phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            phoneNumberProvided: true,
          ),
          mode: mode,
        );
        if (_ownAddress && _line1.text.trim().isNotEmpty) {
          await householdService.create(_household(widget.existing!.id), mode: mode);
        }
      } else {
        final session = ref.read(sessionControllerProvider);
        final egoId = switch (session) {
          Authenticated(:final session) => session.person.id,
          Claiming(:final session) => session.person.id,
          _ => null,
        };
        final created = await ref.read(personsRepositoryProvider).createPerson(
              NewPerson(
                firstName: _first.text.trim(),
                lastName: _last.text.trim(),
                gender: _gender.wire,
                birthDate: _birthDate,
                phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
                link: egoId == null
                    ? null
                    : NewPersonLink(anchorId: egoId, type: _linkType.wire),
              ),
              mode: mode,
            );
        if (_ownAddress && _line1.text.trim().isNotEmpty) {
          await householdService.create(_household(created.id), mode: mode);
        }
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

  NewHousehold _household(String personId) => NewHousehold(
        addressLine1: _line1.text.trim(),
        postalCode: _postal.text.trim(),
        city: _city.text.trim(),
        country: _country.text.trim(),
        assignPersonId: personId,
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isEdit ? 'Modifier la fiche' : 'Ajouter un membre',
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
          if (!_isEdit) ...[
            Text('Lien avec moi', style: TextStyle(color: colors.textMuted, fontSize: 13)),
            const SizedBox(height: 6),
            SegmentedButton<LinkType>(
              segments: const [
                ButtonSegment(value: LinkType.parent, label: Text('Parent')),
                ButtonSegment(value: LinkType.child, label: Text('Enfant')),
                ButtonSegment(value: LinkType.spouse, label: Text('Conjoint·e')),
              ],
              selected: {_linkType},
              onSelectionChanged: (s) => setState(() => _linkType = s.first),
            ),
            const SizedBox(height: 12),
          ],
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
          if (_isEdit) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _bio,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Bio (optionnel)', border: OutlineInputBorder()),
            ),
          ],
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
          if (_ownAddress) ...[
            TextField(
              controller: _line1,
              decoration: const InputDecoration(labelText: 'Adresse', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _postal,
                    decoration: const InputDecoration(labelText: 'Code postal', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _city,
                    decoration: const InputDecoration(labelText: 'Ville', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _country,
              decoration: const InputDecoration(labelText: 'Pays', border: OutlineInputBorder()),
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
                  : Text(_isEdit ? 'Enregistrer' : 'Ajouter'),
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
