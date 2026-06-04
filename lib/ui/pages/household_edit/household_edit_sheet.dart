import 'dart:async';

import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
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
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
  late final TextEditingController _address;

  /// Adresse retenue (composants + coordonnées) issue de la sélection Mapbox,
  /// initialisée avec le foyer existant.
  AddressSuggestion? _selected;

  List<AddressSuggestion> _suggestions = const [];
  bool _searching = false;
  Timer? _debounce;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final h = widget.household;
    _label = TextEditingController(text: h.label ?? '');
    _address = TextEditingController(text: h.oneLineAddress);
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
    _debounce?.cancel();
    _label.dispose();
    _address.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    // Taper réinvalide la sélection : il faut re-choisir une suggestion.
    _selected = null;
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
  }

  Future<void> _search(String value) async {
    if (value.trim().length < 3) {
      setState(() => _suggestions = const []);
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await ref.read(mapboxGeocodingProvider).suggest(value);
      if (mounted) setState(() => _suggestions = results);
    } catch (_) {
      if (mounted) setState(() => _suggestions = const []);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _pick(AddressSuggestion s) {
    setState(() {
      _selected = s;
      _address.text = s.placeName;
      _suggestions = const [];
      _error = null;
    });
    FocusScope.of(context).unfocus();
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
          TextField(
            controller: _address,
            onChanged: _onQueryChanged,
            decoration: InputDecoration(
              labelText: 'Adresse',
              hintText: 'Rechercher une adresse…',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : (_selected != null
                      ? Icon(Icons.check_circle, color: colors.accent)
                      : null),
            ),
          ),
          if (_suggestions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outline),
              ),
              child: Column(
                children: [
                  for (final s in _suggestions)
                    ListTile(
                      dense: true,
                      leading: Icon(Icons.place_outlined, color: colors.textMuted),
                      title: Text(s.placeName, style: const TextStyle(fontSize: 14)),
                      onTap: () => _pick(s),
                    ),
                ],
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
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Enregistrer'),
            ),
          ),
        ],
      ),
    );
  }
}
