import 'dart:convert';

import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/services/persons_cache.repository.dart';
import 'package:family_directory/infrastructure/cache/drift/app_database.dart';

class DriftPersonsCacheRepository implements PersonsCacheRepository {
  final AppDatabase _db;
  const DriftPersonsCacheRepository(this._db);

  @override
  Future<void> replaceView(EgocentricView view) =>
      _db.putView(jsonEncode(view.toJson()));

  @override
  Future<EgocentricView?> readView() async {
    final raw = await _db.getView();
    if (raw == null) return null;
    try {
      return EgocentricView.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clear() => _db.clearView();
}
