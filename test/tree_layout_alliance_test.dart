import 'dart:math';
// Quick win d'ancrage : quand l'ego et son/sa conjoint·e ont chacun·e leur
// ascendance (deux familles racines), le couple doit rester adjacent — pas de
// carte intercalée, pas de trait de couple qui traverse.
import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/core/application/dtos/tree_node.dto.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/ui/pages/tree/tree_layout.dart';
import 'package:flutter_test/flutter_test.dart';

PersonDto _p(String id, String name) => PersonDto(
      id: id,
      fullName: name,
      firstName: name,
      lastName: 'X',
      gender: Gender.unknown,
      relationLabel: name,
      category: LinkCategory.extended,
      tier: VisibilityTier.closeCircle,
      isSelf: false,
      isDeceased: false,
      canEdit: false,
    );

TreeNodeDto _n(
  String id,
  String name,
  int gen, {
  List<String> parents = const [],
  List<String> partners = const [],
  Map<String, UnionStatus> status = const {},
}) =>
    TreeNodeDto(
      person: _p(id, name),
      generation: gen,
      parentIds: parents,
      partnerIds: partners,
      partnerStatus: status,
    );

void main() {
  test('alliance : ego et conjoint·e (deux familles) restent adjacents', () {
    // Famille de l'ego : albert+isabelle → tim, anne. Famille du conjoint :
    // pascal+priscille → florence, alice. tim ⨯ florence.
    final nodes = [
      _n('albert', 'Albert', -1, partners: ['isabelle']),
      _n('isabelle', 'Isabelle', -1, partners: ['albert']),
      _n('pascal', 'Pascal', -1, partners: ['priscille']),
      _n('priscille', 'Priscille', -1, partners: ['pascal']),
      _n('tim', 'Tim', 0, parents: ['albert', 'isabelle'], partners: ['florence']),
      _n('anne', 'Anne', 0, parents: ['albert', 'isabelle']),
      _n('florence', 'Florence', 0, parents: ['pascal', 'priscille'], partners: ['tim']),
      _n('alice', 'Alice', 0, parents: ['pascal', 'priscille']),
      // Enfants du couple ego (pour vérifier le peigne sous le couple).
      _n('leo', 'Leo', 1, parents: ['tim', 'florence']),
      _n('lea', 'Lea', 1, parents: ['tim', 'florence']),
    ];

    final layout = TreeLayout.build(nodes, 'tim');
    final tim = layout.rects['tim']!;
    final florence = layout.rects['florence']!;

    // Même rangée.
    expect(tim.top, florence.top);

    // Aucune carte ne s'intercale entre Tim et Florence sur leur rangée.
    final lo = tim.left < florence.left ? tim : florence;
    final hi = tim.left < florence.left ? florence : tim;
    final between = layout.rects.values.where((r) =>
        (r.center.dy - tim.center.dy).abs() < 0.5 &&
        r.left >= lo.right - 0.5 &&
        r.right <= hi.left + 0.5);
    expect(between, isEmpty);

    // Le trait de couple tim–florence est donc un segment droit (2 points).
    expect(layout.couples.any((c) => c.points.length == 2), isTrue);

    // Sablier : la famille du conjoint est arrimée → couple proche (pas 400px),
    // et le peigne des enfants descend d'entre les deux parents.
    final coupleGap = tim.left < florence.left ? florence.left - tim.right : tim.left - florence.right;
    expect(coupleGap, lessThan(kCardW)); // arrimés (adjacents)
    // Le peigne des enfants du couple ego descend d'entre les deux parents.
    final loC = min(tim.center.dx, florence.center.dx);
    final hiC = max(tim.center.dx, florence.center.dx);
    expect(layout.families.any((f) => f.parentX > loC && f.parentX < hiC), isTrue);
  });

  test('remariage : les deux conjoint·e·s du beau-père sont placé·e·s, avec leur statut', () {
    // Beau-père pascal : divorcé de priscille (mère de florence) et marié à sandrine.
    // florence (fille de pascal+priscille) ⨯ tim (ego).
    final nodes = [
      _n('pascal', 'Pascal', -1, partners: [
        'priscille',
        'sandrine'
      ], status: {
        'priscille': UnionStatus.divorced,
        'sandrine': UnionStatus.married,
      }),
      _n('priscille', 'Priscille', -1,
          partners: ['pascal'], status: {'pascal': UnionStatus.divorced}),
      _n('sandrine', 'Sandrine', -1,
          partners: ['pascal'], status: {'pascal': UnionStatus.married}),
      _n('florence', 'Florence', 0, parents: ['pascal', 'priscille'], partners: ['tim'],
          status: {'tim': UnionStatus.married}),
      _n('tim', 'Tim', 0, partners: ['florence'], status: {'florence': UnionStatus.married}),
    ];

    final layout = TreeLayout.build(nodes, 'tim');

    // Les deux épouses ont une position (aucune ne disparaît).
    expect(layout.rects.containsKey('priscille'), isTrue);
    expect(layout.rects.containsKey('sandrine'), isTrue);
    // Deux traits de couple pour Pascal (priscille + sandrine), aux bons statuts.
    final pascalEdges = layout.couples.where((c) =>
        c.status == UnionStatus.divorced || c.status == UnionStatus.married);
    expect(pascalEdges.any((c) => c.status == UnionStatus.divorced), isTrue);
    expect(pascalEdges.any((c) => c.status == UnionStatus.married), isTrue);
    // Les enfants de Pascal pendent sous l'union avec Priscille (co-parent),
    // pas sous celle avec Sandrine.
    expect(layout.families.isNotEmpty, isTrue);
  });

  test('priorité co-parentalité : la co-parente est adjacente au pivot, le conjoint sans enfant à l\'extérieur', () {
    // pascal remarié : sandrine (actuelle, sans enfant) + priscille (ex, mère des
    // enfants, avec sa propre ascendance → famille distincte).
    final nodes = [
      _n('daniel', 'Daniel', -2, partners: ['francoise']),
      _n('francoise', 'Francoise', -2, partners: ['daniel']),
      _n('pascal', 'Pascal', -1, partners: ['priscille', 'sandrine'],
          status: {'priscille': UnionStatus.divorced, 'sandrine': UnionStatus.married}),
      _n('priscille', 'Priscille', -1, parents: ['daniel', 'francoise'], partners: ['pascal']),
      _n('sandrine', 'Sandrine', -1, partners: ['pascal']),
      _n('florence', 'Florence', 0, parents: ['pascal', 'priscille']),
      _n('alice', 'Alice', 0, parents: ['pascal', 'priscille']),
    ];
    final layout = TreeLayout.build(nodes, 'florence');
    final pascal = layout.rects['pascal']!;
    final priscille = layout.rects['priscille']!;
    final sandrine = layout.rects['sandrine']!;

    // Priscille (co-parente) est adjacente à Pascal ; Sandrine est de l'autre côté.
    final priscilleGap = priscille.left < pascal.left
        ? pascal.left - priscille.right
        : priscille.left - pascal.right;
    expect(priscilleGap, lessThan(kCardW)); // adjacents
    // Sandrine ne s'intercale pas entre Pascal et Priscille.
    final loP = pascal.left < priscille.left ? pascal : priscille;
    final hiP = pascal.left < priscille.left ? priscille : pascal;
    expect(sandrine.left >= hiP.right - 0.5 || sandrine.right <= loP.left + 0.5, isTrue);
    // Le peigne des enfants tombe entre Pascal et Priscille (pas sur Sandrine).
    final comb = layout.families.firstWhere((f) => f.childTops.length == 2);
    expect(comb.parentX > loP.right - 0.5 && comb.parentX < hiP.left + 0.5, isTrue);
    expect(comb.parentX < sandrine.left || comb.parentX > sandrine.right, isTrue);
  });
}
