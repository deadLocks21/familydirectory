import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet d'édition de l'adresse d'un foyer (depuis le détail foyer).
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
  late final TextEditingController _line1;
  late final TextEditingController _postal;
  late final TextEditingController _city;
  late final TextEditingController _region;
  late final TextEditingController _country;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final h = widget.household;
    _label = TextEditingController(text: h.label ?? '');
    _line1 = TextEditingController(text: h.addressLine1 ?? '');
    _postal = TextEditingController(text: h.postalCode ?? '');
    _city = TextEditingController(text: h.city);
    _region = TextEditingController(text: h.region ?? '');
    _country = TextEditingController(text: h.country);
  }

  @override
  void dispose() {
    for (final c in [_label, _line1, _postal, _city, _region, _country]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_line1.text.trim().isEmpty || _postal.text.trim().isEmpty || _city.text.trim().isEmpty) {
      setState(() => _error = 'Adresse, code postal et ville obligatoires.');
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
              addressLine1: _line1.text.trim(),
              postalCode: _postal.text.trim(),
              city: _city.text.trim(),
              region: _region.text.trim().isEmpty ? null : _region.text.trim(),
              country: _country.text.trim().isEmpty ? 'France' : _country.text.trim(),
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
            controller: _line1,
            decoration: const InputDecoration(labelText: 'Adresse', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _postal,
                  decoration: const InputDecoration(
                    labelText: 'Code postal',
                    border: OutlineInputBorder(),
                  ),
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
            controller: _region,
            decoration: const InputDecoration(
              labelText: 'Région (optionnel)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _country,
            decoration: const InputDecoration(labelText: 'Pays', border: OutlineInputBorder()),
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
