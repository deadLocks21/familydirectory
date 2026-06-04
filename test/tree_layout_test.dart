// Géométrie de l'arbre généalogique : structure (générations, couples, enfants),
// pas de pixels exacts → stable quelle que soit la plateforme.
import 'package:family_directory/core/application/services/directory.service.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory.persons.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory.persons_cache.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:family_directory/ui/pages/tree/tree_layout.dart';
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

  Future<TreeLayout> buildLayout() async {
    final view = await service.loadView(mode: AdminMode.normal);
    return TreeLayout.build(service.treeNodes(view), view.egoId);
  }

  String idOf(TreeLayout layout, String firstName) =>
      layout.nodeById.values.firstWhere((n) => n.person.firstName == firstName).person.id;

  test('ego placé, ascendants au-dessus des descendants', () async {
    final layout = await buildLayout();
    final view = await service.loadView(mode: AdminMode.normal);

    expect(layout.rects.containsKey(view.egoId), isTrue);
    final egoTop = layout.rects[view.egoId]!.top;
    expect(layout.rects[idOf(layout, 'Robert')]!.top, lessThan(egoTop)); // grand-père au-dessus
    expect(layout.rects[idOf(layout, 'Léo')]!.top, greaterThan(egoTop)); // fils en dessous
  });

  test('les couples sont côte à côte et reliés', () async {
    final layout = await buildLayout();
    final tim = layout.rects[idOf(layout, 'Tim')]!;
    final sophie = layout.rects[idOf(layout, 'Sophie')]!;

    expect(tim.top, sophie.top); // même génération, même rangée
    final gap = (sophie.left - tim.right).abs();
    expect(gap, closeTo(kCoupleGap, 0.5)); // adjacents (écart de couple)
    // Tim+Sophie et Jean+Marie → deux traits de couple.
    expect(layout.couples.length, 2);
  });

  test('aucun chevauchement de cartes sur une même rangée', () async {
    final layout = await buildLayout();
    final byRow = <double, List<dynamic>>{};
    for (final r in layout.rects.values) {
      byRow.putIfAbsent(r.top, () => []).add(r);
    }
    for (final row in byRow.values) {
      row.sort((a, b) => a.left.compareTo(b.left));
      for (var i = 1; i < row.length; i++) {
        expect(row[i].left, greaterThanOrEqualTo(row[i - 1].right - 0.01));
      }
    }
  });

  test('chaque couple-parent a un peigne de filiation', () async {
    final layout = await buildLayout();
    expect(layout.families, isNotEmpty);
    // Le peigne de Tim+Sophie pointe sur Léo (un seul enfant).
    final leoTop = layout.rects[idOf(layout, 'Léo')]!.top;
    expect(
      layout.families.any((f) => f.childTops.any((o) => (o.dy - leoTop).abs() < 0.01)),
      isTrue,
    );
  });

  test('une personne sans lien d’arbre est reléguée hors du canevas', () async {
    final layout = await buildLayout();
    final yvette = idOf(layout, 'Yvette');
    expect(layout.unlinked.any((n) => n.person.id == yvette), isTrue);
    expect(layout.rects.containsKey(yvette), isFalse); // pas posée dans l'arbre
  });
}
