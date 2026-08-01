import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/address_autocomplete_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet d'édition d'un foyer : nom + un seul champ d'adresse avec
/// autocomplétion Mapbox. La sélection capture lat/long (Option A).
Future<void> showHouseholdEditSheet(
  BuildContext context,
  WidgetRef ref, {
  required Household household,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _HouseholdEditSheet(household: household),
    ),
  );
}

class _HouseholdEditSheet extends ConsumerStatefulWidget {
  final Household household;
  const _HouseholdEditSheet({required this.household});

  @override
  ConsumerState<_HouseholdEditSheet> createState() => _HouseholdEditSheetState();
}

class _HouseholdEditSheetState extends ConsumerState<_HouseholdEditSheet> {
  late final TextEditingController _label;

  /// Adresse retenue (composants + coordonnées), initialisée avec le foyer.
  AddressSuggestion? _selected;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final h = widget.household;
    _label = TextEditingController(text: h.label ?? '');
    if (h.latitude != null && h.longitude != null) {
      _selected = AddressSuggestion(
        placeName: h.oneLineAddress,
        addressLine1: h.addressLine1 ?? '',
        postalCode: h.postalCode ?? '',
        city: h.city,
        country: h.country,
        latitude: h.latitude!,
        longitude: h.longitude!,
      );
    }
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = _selected;
    if (s == null) {
      setState(() => _error = 'Choisis une adresse dans la liste de suggestions.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final mode = ref.read(adminModeControllerProvider);
    try {
      await ref.read(householdServiceProvider).update(
            widget.household.id,
            NewHousehold(
              label: _label.text.trim().isEmpty ? null : _label.text.trim(),
              addressLine1: s.addressLine1,
              postalCode: s.postalCode,
              city: s.city,
              country: s.country,
              latitude: s.latitude,
              longitude: s.longitude,
            ),
            mode: mode,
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
    // Cf. TribuSheet : sans cette marge, la barre système du bas recouvre
    // « Enregistrer ». `padding` retombe à zéro clavier ouvert, donc pas de
    // double marge avec le `viewInsets` appliqué à l'ouverture de la feuille.
    final systemBottom = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + systemBottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Modifier le foyer', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _label,
            decoration: const InputDecoration(
              labelText: 'Nom du foyer (optionnel)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          AddressAutocompleteField(
            initialText: widget.household.oneLineAddress,
            initialSelection: _selected,
            onSelected: (s) => setState(() {
              _selected = s;
              if (s != null) _error = null;
            }),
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
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Enregistrer'),
            ),
          ),
        ],
      ),
    );
  }
}
