import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/address_autocomplete_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Les deux gestes d'adresse, volontairement distincts (BRIEF §6.3).
enum MoveKind {
  /// Le foyer partagé change d'adresse : **tous ses habitants suivent**.
  together,

  /// La personne prend un **nouveau** foyer, dont elle est seule habitante.
  ownPlace,
}

/// « On déménage » / « Prendre son propre logement ».
///
/// Ne pas fusionner les deux : le premier déplace toute la famille, le second
/// n'en détache qu'une personne. C'est la différence entre un déménagement et
/// une émancipation.
Future<void> showMoveSheet(
  BuildContext context,
  WidgetRef ref, {
  required Person person,
  required MoveKind kind,
  Household? household,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _MoveSheet(person: person, kind: kind, household: household),
    ),
  );
}

class _MoveSheet extends ConsumerStatefulWidget {
  final Person person;
  final MoveKind kind;
  final Household? household;
  const _MoveSheet({required this.person, required this.kind, this.household});

  @override
  ConsumerState<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends ConsumerState<_MoveSheet> {
  late final TextEditingController _label;
  AddressSuggestion? _selected;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.household?.label ?? '');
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
    final service = ref.read(lifeEventServiceProvider);
    final draft = NewHousehold(
      label: _label.text.trim().isEmpty ? null : _label.text.trim(),
      addressLine1: s.addressLine1,
      postalCode: s.postalCode,
      city: s.city,
      country: s.country,
      latitude: s.latitude,
      longitude: s.longitude,
    );
    try {
      if (widget.kind == MoveKind.together && widget.household != null) {
        await service.moveHousehold(widget.household!.id, draft, mode: mode);
      } else {
        await service.moveToOwnHousehold(widget.person.id, draft, mode: mode);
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

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final together = widget.kind == MoveKind.together;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            together ? 'On déménage' : 'Son propre logement',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            together
                ? 'La nouvelle adresse s’applique à tout le foyer.'
                : '${widget.person.firstName} quitte le foyer pour sa propre adresse.',
            style: TextStyle(color: colors.textMuted),
          ),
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
            initialText: together ? widget.household?.oneLineAddress : null,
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
