import 'dart:async';

import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Champ d'adresse unique avec autocomplétion Mapbox. La sélection renvoie une
/// [AddressSuggestion] (composants + lat/long) via [onSelected] ; taper sans
/// sélectionner renvoie `null` (sélection invalidée).
class AddressAutocompleteField extends ConsumerStatefulWidget {
  final String? initialText;
  final AddressSuggestion? initialSelection;
  final ValueChanged<AddressSuggestion?> onSelected;
  final String label;

  const AddressAutocompleteField({
    super.key,
    this.initialText,
    this.initialSelection,
    required this.onSelected,
    this.label = 'Adresse',
  });

  @override
  ConsumerState<AddressAutocompleteField> createState() => _AddressAutocompleteFieldState();
}

class _AddressAutocompleteFieldState extends ConsumerState<AddressAutocompleteField> {
  late final TextEditingController _controller;
  AddressSuggestion? _selected;
  List<AddressSuggestion> _suggestions = const [];
  bool _searching = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText ?? '');
    _selected = widget.initialSelection;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (_selected != null) {
      _selected = null;
      widget.onSelected(null);
    }
    setState(() {}); // rafraîchit l'icône (croix) selon le contenu
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
  }

  void _clear() {
    _debounce?.cancel();
    setState(() {
      _controller.clear();
      _suggestions = const [];
      _selected = null;
    });
    widget.onSelected(null);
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
      _controller.text = s.placeName;
      _suggestions = const [];
    });
    widget.onSelected(s);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          onChanged: _onChanged,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'Rechercher une adresse…',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : _controller.text.isEmpty
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_selected != null)
                            Icon(Icons.check_circle, color: colors.accent, size: 20),
                          IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: 'Effacer',
                            onPressed: _clear,
                          ),
                        ],
                      ),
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
      ],
    );
  }
}
