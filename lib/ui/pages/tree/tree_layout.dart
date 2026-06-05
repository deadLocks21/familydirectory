import 'dart:math';
import 'dart:ui';

import 'package:familydirectory/core/application/dtos/tree_node.dto.dart';

// Gabarit de l'arbre (en pixels logiques). Une carte = 1 « emplacement ».
const double kCardW = 144;
const double kCardH = 66;
const double kCoupleGap = 16; // entre deux conjoints d'un même couple
const double kSiblingGap = 28; // entre deux sous-arbres frères
const double kRowGap = 70; // espace vertical sous une carte (zone des traits)
const double kRowH = kCardH + kRowGap;
const double kPad = 56;

/// Unité de disposition : une personne « pivot » et, éventuellement, son conjoint
/// « rapporté » (sans ascendance dans la vue, affiché à sa droite). Les enfants
/// pendent sous le couple.
class _Unit {
  final String primaryId;
  final String? satelliteId;
  final int generation;
  final List<_Unit> children = [];
  double left = 0;

  _Unit({required this.primaryId, required this.satelliteId, required this.generation});

  double get width => satelliteId == null ? kCardW : kCardW * 2 + kCoupleGap;
}

/// Trait de couple : polyligne reliant deux conjoints. Cas courant = segment
/// bord à bord (2 points) ; si une carte s'intercale, routage orthogonal par le
/// couloir sous la rangée (4 points) pour ne pas passer sous les cartes.
class CoupleEdge {
  final List<Offset> points;
  const CoupleEdge(this.points);
}

/// Trait de filiation : un « peigne » reliant le milieu d'un couple à ses enfants.
class FamilyEdge {
  final double parentX; // descend du milieu du couple
  final double parentBottomY;
  final double busY; // barre horizontale partagée
  final List<Offset> childTops; // haut-centre de chaque carte enfant

  const FamilyEdge({
    required this.parentX,
    required this.parentBottomY,
    required this.busY,
    required this.childTops,
  });
}

/// Disposition calculée d'un arbre ego-centré : positions des cartes + traits.
/// Pur (pas de Flutter) → testable. Entrée : les `TreeNodeDto` du service.
class TreeLayout {
  final Map<String, Rect> rects;
  final Map<String, TreeNodeDto> nodeById;
  final List<CoupleEdge> couples;
  final List<FamilyEdge> families;
  final List<TreeNodeDto> unlinked; // sans aucun lien d'arbre → présentés à part
  final Size size;
  final Offset egoCenter;

  const TreeLayout({
    required this.rects,
    required this.nodeById,
    required this.couples,
    required this.families,
    required this.unlinked,
    required this.size,
    required this.egoCenter,
  });

  static TreeLayout build(List<TreeNodeDto> nodes, String egoId) {
    final byId = <String, TreeNodeDto>{for (final n in nodes) n.person.id: n};

    // Enfants = inversion des parentIds, en restant dans la vue.
    final childrenOf = <String, List<String>>{};
    for (final n in nodes) {
      for (final pid in n.parentIds) {
        if (byId.containsKey(pid)) {
          childrenOf.putIfAbsent(pid, () => []).add(n.person.id);
        }
      }
    }

    bool hasParents(String id) => byId[id]!.parentIds.any(byId.containsKey);
    bool hasChildren(String id) => childrenOf[id]?.isNotEmpty ?? false;
    String? partnerOf(String id) {
      for (final p in byId[id]!.partnerIds) {
        if (byId.containsKey(p)) return p;
      }
      return null;
    }

    // Conjoint « rapporté » : sans ascendance dans la vue, marié à quelqu'un qui,
    // lui, a une ascendance (ou, deux racines mariées, l'id le plus grand).
    bool isSatellite(String id) {
      if (hasParents(id)) return false;
      final partner = partnerOf(id);
      if (partner == null) return false;
      if (hasParents(partner)) return true;
      return id.compareTo(partner) > 0;
    }

    // Personnes sans aucun lien d'arbre (ni parent, ni conjoint, ni enfant).
    final unlinked = <TreeNodeDto>[];
    for (final n in nodes) {
      final id = n.person.id;
      if (!hasParents(id) && partnerOf(id) == null && !hasChildren(id)) {
        unlinked.add(n);
      }
    }
    final unlinkedIds = unlinked.map((n) => n.person.id).toSet();

    // Racines = sans parent, non rapportées, non isolées.
    final roots = <String>[
      for (final n in nodes)
        if (!unlinkedIds.contains(n.person.id) &&
            !hasParents(n.person.id) &&
            !isSatellite(n.person.id))
          n.person.id,
    ]..sort((a, b) => _birthThenName(byId[a]!, byId[b]!));

    // Construction de la forêt d'unités (un enfant n'est rattaché qu'une fois).
    final assigned = <String>{};
    final units = <_Unit>[];

    _Unit buildUnit(String primaryId) {
      final partner = partnerOf(primaryId);
      final satelliteId = (partner != null && isSatellite(partner)) ? partner : null;
      final gen = byId[primaryId]!.generation;
      final unit = _Unit(primaryId: primaryId, satelliteId: satelliteId, generation: gen);
      units.add(unit);

      final kidIds = <String>{
        ...?childrenOf[primaryId],
        if (satelliteId != null) ...?childrenOf[satelliteId],
      }.where((c) =>
          !assigned.contains(c) &&
          !unlinkedIds.contains(c) &&
          byId[c]!.generation > gen).toList()
        ..sort((a, b) => _birthThenName(byId[a]!, byId[b]!));

      for (final c in kidIds) {
        assigned.add(c);
        unit.children.add(buildUnit(c));
      }
      return unit;
    }

    final rootUnits = [
      for (final r in roots)
        if (!assigned.contains(r)) buildUnit(r),
    ];

    // Unité racine contenant un id donné (recherche dans la forêt).
    _Unit? rootUnitContaining(String id) {
      bool contains(_Unit u) =>
          u.primaryId == id || u.satelliteId == id || u.children.any(contains);
      for (final ru in rootUnits) {
        if (contains(ru)) return ru;
      }
      return null;
    }

    // Pousse la branche menant à `targetId` vers le bord (gauche ou droite) à
    // chaque niveau, pour rapprocher la cible de la frontière de sa famille.
    bool reorderToward(_Unit u, String targetId, bool toLeft) {
      if (u.primaryId == targetId || u.satelliteId == targetId) return true;
      for (var i = 0; i < u.children.length; i++) {
        if (reorderToward(u.children[i], targetId, toLeft)) {
          final c = u.children.removeAt(i);
          if (toLeft) {
            u.children.insert(0, c);
          } else {
            u.children.add(c);
          }
          return true;
        }
      }
      return false;
    }

    // Quick win : ancrer le couple de l'ego. Si l'ego et son/sa conjoint·e
    // appartiennent à deux familles racines distinctes (chacun·e a son ascendance),
    // on place la famille du/de la conjoint·e juste à gauche de celle de l'ego et
    // on amène les deux mariés sur la frontière commune — sinon le trait de couple
    // traverse toute la largeur en passant sous les autres cartes.
    final egoPartnerId = partnerOf(egoId);
    if (egoPartnerId != null) {
      final egoRoot = rootUnitContaining(egoId);
      final partnerRoot = rootUnitContaining(egoPartnerId);
      if (egoRoot != null && partnerRoot != null && !identical(egoRoot, partnerRoot)) {
        rootUnits.remove(partnerRoot);
        rootUnits.insert(rootUnits.indexOf(egoRoot), partnerRoot);
        reorderToward(partnerRoot, egoPartnerId, false); // conjoint·e vers la droite
        reorderToward(egoRoot, egoId, true); // ego vers la gauche
      }
    }

    // Largeur d'un sous-arbre = max(largeur propre, somme des enfants).
    double subtreeWidth(_Unit u) {
      if (u.children.isEmpty) return u.width;
      var cw = 0.0;
      for (final c in u.children) {
        cw += subtreeWidth(c);
      }
      cw += kSiblingGap * (u.children.length - 1);
      return max(u.width, cw);
    }

    // Placement récursif : enfants de gauche à droite, parent centré au-dessus.
    void assign(_Unit u, double left) {
      final stW = subtreeWidth(u);
      if (u.children.isEmpty) {
        u.left = left + (stW - u.width) / 2;
        return;
      }
      var childrenW = 0.0;
      for (final c in u.children) {
        childrenW += subtreeWidth(c);
      }
      childrenW += kSiblingGap * (u.children.length - 1);
      var cursor = left + (stW - childrenW) / 2;
      for (final c in u.children) {
        assign(c, cursor);
        cursor += subtreeWidth(c) + kSiblingGap;
      }
      final first = u.children.first;
      final last = u.children.last;
      final mid = ((first.left + first.width / 2) + (last.left + last.width / 2)) / 2;
      u.left = mid - u.width / 2;
    }

    var cursor = kPad;
    for (final ru in rootUnits) {
      assign(ru, cursor);
      cursor += subtreeWidth(ru) + kSiblingGap * 2;
    }

    // Générations → Y (les ascendants en haut, les descendants en bas).
    final minGen = nodes.map((n) => n.generation).reduce(min);
    double yOf(int gen) => kPad + (gen - minGen) * kRowH;

    final rects = <String, Rect>{};
    for (final u in units) {
      final y = yOf(u.generation);
      rects[u.primaryId] = Rect.fromLTWH(u.left, y, kCardW, kCardH);
      if (u.satelliteId != null) {
        rects[u.satelliteId!] = Rect.fromLTWH(u.left + kCardW + kCoupleGap, y, kCardW, kCardH);
      }
    }

    // Traits de couple (dédupliqués), seulement si les deux cartes sont posées.
    final couples = <CoupleEdge>[];
    final seenPair = <String>{};
    final allRects = rects.values.toList();
    for (final n in nodes) {
      final a = n.person.id;
      for (final b in n.partnerIds) {
        if (!rects.containsKey(a) || !rects.containsKey(b)) continue;
        final key = (a.compareTo(b) <= 0) ? '$a|$b' : '$b|$a';
        if (!seenPair.add(key)) continue;
        final ra = rects[a]!;
        final rb = rects[b]!;
        final left = ra.left <= rb.left ? ra : rb;
        final right = ra.left <= rb.left ? rb : ra;
        final sameRow = (left.top - right.top).abs() < 0.5;
        // Une carte tierce s'intercale-t-elle entre les conjoints, sur la rangée ?
        final blocked = sameRow &&
            allRects.any((r) =>
                !identical(r, left) &&
                !identical(r, right) &&
                (r.center.dy - left.center.dy).abs() < 0.5 &&
                r.left >= left.right - 0.5 &&
                r.right <= right.left + 0.5);
        if (sameRow && !blocked) {
          // Adjacents : segment droit bord à bord.
          couples.add(CoupleEdge([
            Offset(left.right, left.center.dy),
            Offset(right.left, right.center.dy),
          ]));
        } else {
          // Routage orthogonal par le couloir sous la rangée.
          final busY = max(left.bottom, right.bottom) + kRowGap * 0.4;
          couples.add(CoupleEdge([
            Offset(left.center.dx, left.bottom),
            Offset(left.center.dx, busY),
            Offset(right.center.dx, busY),
            Offset(right.center.dx, right.bottom),
          ]));
        }
      }
    }

    // Traits de filiation (un peigne par couple-parent).
    final families = <FamilyEdge>[];
    for (final u in units) {
      if (u.children.isEmpty) continue;
      final parentRect = rects[u.primaryId]!;
      families.add(FamilyEdge(
        parentX: u.left + u.width / 2,
        parentBottomY: parentRect.bottom,
        busY: parentRect.bottom + kRowGap / 2,
        childTops: [
          for (final c in u.children)
            Offset(rects[c.primaryId]!.center.dx, rects[c.primaryId]!.top),
        ],
      ));
    }

    var maxRight = kPad;
    var maxBottom = kPad;
    for (final r in rects.values) {
      maxRight = max(maxRight, r.right);
      maxBottom = max(maxBottom, r.bottom);
    }
    final size = Size(maxRight + kPad, maxBottom + kPad);
    final egoCenter = rects[egoId]?.center ?? Offset(size.width / 2, size.height / 2);

    return TreeLayout(
      rects: rects,
      nodeById: byId,
      couples: couples,
      families: families,
      unlinked: unlinked,
      size: size,
      egoCenter: egoCenter,
    );
  }

  static int _birthThenName(TreeNodeDto a, TreeNodeDto b) {
    final ba = a.person.birthDate;
    final bb = b.person.birthDate;
    if (ba != null && bb != null) {
      final c = ba.compareTo(bb);
      if (c != 0) return c;
    } else if (ba != null) {
      return -1;
    } else if (bb != null) {
      return 1;
    }
    return a.person.firstName.compareTo(b.person.firstName);
  }
}
