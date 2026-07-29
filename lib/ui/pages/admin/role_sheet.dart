import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Promotion / rétrogradation — super admin uniquement (BRIEF §10.1).
Future<void> showRoleSheet(
  BuildContext context,
  WidgetRef ref, {
  required SelfPerson person,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _RoleSheet(person: person),
  );
}

class _RoleSheet extends ConsumerStatefulWidget {
  final SelfPerson person;
  const _RoleSheet({required this.person});

  @override
  ConsumerState<_RoleSheet> createState() => _RoleSheetState();
}

class _RoleSheetState extends ConsumerState<_RoleSheet> {
  late Role _role;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _role = widget.person.role;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(adminServiceProvider).setRole(
            personId: widget.person.id,
            role: _role,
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
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rôle de ${widget.person.firstName}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            RadioGroup<Role>(
              groupValue: _role,
              onChanged: (r) => setState(() => _role = r ?? _role),
              child: const Column(
                children: [
                  RadioListTile<Role>(
                    contentPadding: EdgeInsets.zero,
                    value: Role.member,
                    title: Text('Membre'),
                    subtitle: Text('Ses liens directs uniquement'),
                  ),
                  RadioListTile<Role>(
                    contentPadding: EdgeInsets.zero,
                    value: Role.admin,
                    title: Text('Admin de branche'),
                    subtitle: Text('Tout dans la borne 3 niveaux'),
                  ),
                  RadioListTile<Role>(
                    contentPadding: EdgeInsets.zero,
                    value: Role.superAdmin,
                    title: Text('Super admin'),
                    subtitle: Text('Tout, à tous les niveaux'),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: colors.terracotta)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving || _role == widget.person.role ? null : _save,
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
      ),
    );
  }
}
