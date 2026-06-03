import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Cache de lecture : on stocke la dernière vue égocentrée filtrée sérialisée en
/// JSON (snapshot). On ne met jamais en cache plus que ce que le serveur a renvoyé
/// (BRIEF §9.3, ARCHITECTURE §6.4).
class ViewCache extends Table {
  TextColumn get id => text()();
  TextColumn get payload => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [ViewCache])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'ma_tribu_cache'));

  @override
  int get schemaVersion => 1;

  Future<void> putView(String json) => into(viewCache).insertOnConflictUpdate(
        ViewCacheCompanion.insert(id: 'current', payload: json),
      );

  Future<String?> getView() async {
    final row = await (select(viewCache)..where((t) => t.id.equals('current')))
        .getSingleOrNull();
    return row?.payload;
  }

  Future<void> clearView() => delete(viewCache).go();
}
