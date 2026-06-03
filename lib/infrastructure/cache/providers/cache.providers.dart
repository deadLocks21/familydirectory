import 'package:family_directory/core/domain/services/persons_cache.repository.dart';
import 'package:family_directory/infrastructure/cache/drift.persons_cache.repository.dart';
import 'package:family_directory/infrastructure/cache/drift/app_database.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory.persons_cache.repository.dart';
import 'package:family_directory/infrastructure/providers/app.providers.dart';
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
