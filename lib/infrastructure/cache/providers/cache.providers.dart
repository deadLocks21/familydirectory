import 'package:familydirectory/core/domain/services/persons_cache.repository.dart';
import 'package:familydirectory/infrastructure/cache/drift.persons_cache.repository.dart';
import 'package:familydirectory/infrastructure/cache/drift/app_database.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.persons_cache.repository.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cache.providers.g.dart';

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
PersonsCacheRepository personsCacheRepository(Ref ref) {
  // Démo / web : cache mémoire. Sinon : drift.
  if (ref.watch(demoModeProvider) || kIsWeb) {
    return InMemoryPersonsCacheRepository();
  }
  return DriftPersonsCacheRepository(ref.watch(appDatabaseProvider));
}
