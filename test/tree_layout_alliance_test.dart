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
}) =>
    TreeNodeDto(person: _p(id, name), generation: gen, parentIds: parents, partnerIds: partners);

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
  });
}
