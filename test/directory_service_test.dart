import 'package:family_directory/core/application/services/directory.service.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory.persons.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory.persons_cache.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DirectoryService service;

  setUp(() {
    InMemoryBackend.instance.reset();
    service = DirectoryService(
      InMemoryPersonsRepository(),
      InMemoryPersonsCacheRepository(),
      const AlwaysOnlineConnectivityService(),
    );
  });

  test('loadView renvoie la famille démo centrée sur l’ego', () async {
    final view = await service.loadView(mode: AdminMode.normal);
    expect(view.egoId, isNotEmpty);
    expect(view.persons.any((p) => p.relationLabel == 'Moi'), isTrue);
  });

  test('annuaire exclut les défunts et trie par nom', () async {
    final view = await service.loadView(mode: AdminMode.normal);
    final directory = service.directory(view);
    expect(directory.every((p) => !p.isDeceased), isTrue);
    expect(directory.any((p) => p.fullName == 'Robert Martin'), isFalse); // défunt
  });

  test('arbre inclut les défunts (✝) avec une génération ascendante', () async {
    final view = await service.loadView(mode: AdminMode.normal);
    final nodes = service.treeNodes(view);
    final robert = nodes.firstWhere((n) => n.person.fullName == 'Robert Martin');
    expect(robert.person.isDeceased, isTrue);
    expect(robert.generation, lessThan(0)); // grand-père
  });

  test('carte regroupe les habitants par foyer localisé', () async {
    final view = await service.loadView(mode: AdminMode.normal);
    final markers = service.mapMarkers(view);
    expect(markers, isNotEmpty);
    expect(markers.every((m) => m.residents.isNotEmpty), isTrue);
    // Le foyer tier B (Bordeaux) est marqué approximatif.
    expect(markers.any((m) => m.isApproximate), isTrue);
  });

  test('anniversaires : tri par proximité, défunts exclus', () async {
    final view = await service.loadView(mode: AdminMode.normal);
    final birthdays = service.birthdays(view);
    expect(birthdays, isNotEmpty);
    expect(birthdays.every((b) => !b.person.isDeceased), isTrue);
    for (var i = 1; i < birthdays.length; i++) {
      expect(birthdays[i - 1].daysUntil <= birthdays[i].daysUntil, isTrue);
    }
  });

  test('recherche filtre par nom', () async {
    final view = await service.loadView(mode: AdminMode.normal);
    final results = service.directory(view, query: 'claire');
    expect(results.length, 1);
    expect(results.first.firstName, 'Claire');
  });
}
