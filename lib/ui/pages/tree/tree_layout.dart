import 'dart:math';
import 'dart:ui';

import 'package:familydirectory/core/application/dtos/tree_node.dto.dart';
import 'package:familydirectory/core/domain/model/enums.dart';

// Gabarit de l'arbre (en pixels logiques). Une carte = 1 « emplacement ».
const double kCardW = 144;
const double kCardH = 66;
const double kCoupleGap = 16; // entre deux conjoints d'un même couple
const double kSiblingGap = 28; // entre deux sous-arbres frères
const double kRowGap = 70; // espace vertical sous une carte (zone des traits)
const double kRowH = kCardH + kRowGap;
const double kPad = 56;

/// Unité de disposition : une personne « pivot » et ses conjoint·e·s « rapporté·e·s »
/// (sans ascendance dans la vue), affiché·e·s à sa droite. Gère le remariage :
/// plusieurs satellites possibles (ex-conjoint·e·s + conjoint·e actuel·le). Les
/// enfants pendent sous le couple-parent concerné.
class _Unit {
  final String primaryId;
  final List<String> satellites;
  final int generation;
  final List<_Unit> children = [];
  double left = 0;
  // Satellites posés à gauche du pivot (au lieu de la droite) : sert à pousser
  // un·e conjoint·e « satellite » à l'extérieur quand un·e co-parent·e
  // inter-familles doit être adjacent·e au pivot de l'autre côté.
  bool satellitesLeft = false;

  _Unit({required this.primaryId, required this.satellites, required this.generation});

  int get cardCount => 1 + satellites.length;
  double get width => kCardW * cardCount + kCoupleGap * satellites.length;
}

/// Trait de couple : polyligne reliant deux conjoints. Cas courant = segment
/// bord à bord (2 points) ; si une carte s'intercale, routage orthogonal par le
/// couloir sous la rangée (4 points) pour ne pas passer sous les cartes. `status`
/// permet de styliser le trait (atténué/pointillé si union dissoute).
class CoupleEdge {
  final List<Offset> points;
  final UnionStatus status;
  const CoupleEdge(this.points, this.status);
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
    List<String> inViewPartners(String id) =>
        byId[id]!.partnerIds.where(byId.containsKey).toList();
    String? partnerOf(String id) {
      final p = inViewPartners(id);
      return p.isEmpty ? null : p.first;
    }

    // Conjoint « rapporté » : sans ascendance dans la vue, et avec un·e seul·e
    // partenaire en vue qui sert de pivot (ce/cette dernier·e ayant une ascendance,
    // ou étant un « hub » à plusieurs unions, ou via départage par id).
    bool isSatellite(String id) {
      if (hasParents(id)) return false;
      final partners = inViewPartners(id);
      if (partners.length != 1) return false; // 0 → isolé ; ≥2 → pivot (hub d'unions)
      final partner = partners.first;
      if (hasParents(partner)) return true;
      if (inViewPartners(partner).length >= 2) return true; // le/la partenaire est le hub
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
      final gen = byId[primaryId]!.generation;
      final pivotKids = (childrenOf[primaryId] ?? const []).toSet();
      bool sharesKids(String s) => (childrenOf[s] ?? const []).any(pivotKids.contains);
      // Conjoint·e·s rapporté·e·s : co-parents (partageant des enfants) d'abord,
      // pour que le peigne de filiation soit adjacent au pivot.
      final satellites = inViewPartners(primaryId).where(isSatellite).toList()
        ..sort((a, b) {
          final sa = sharesKids(a), sb = sharesKids(b);
          if (sa != sb) return sa ? -1 : 1;
          return a.compareTo(b);
        });
      final unit = _Unit(primaryId: primaryId, satellites: satellites, generation: gen);
      units.add(unit);

      // Rang du co-parent (index du satellite parent), pour grouper les enfants
      // d'une même union ensemble. -1 = enfant du pivot sans co-parent rapporté.
      int coParentRank(String childId) {
        final parents = byId[childId]!.parentIds;
        for (var i = 0; i < satellites.length; i++) {
          if (parents.contains(satellites[i])) return i;
        }
        return -1;
      }

      final kidIds = <String>{
        ...?childrenOf[primaryId],
        for (final s in satellites) ...?childrenOf[s],
      }.where((c) =>
          !assigned.contains(c) &&
          !unlinkedIds.contains(c) &&
          byId[c]!.generation > gen).toList()
        ..sort((a, b) {
          final ra = coParentRank(a), rb = coParentRank(b);
          if (ra != rb) return ra.compareTo(rb);
          return _birthThenName(byId[a]!, byId[b]!);
        });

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
          u.primaryId == id || u.satellites.contains(id) || u.children.any(contains);
      for (final ru in rootUnits) {
        if (contains(ru)) return ru;
      }
      return null;
    }

    // Pousse la branche menant à `targetId` vers le bord (gauche ou droite) à
    // chaque niveau, pour rapprocher la cible de la frontière de sa famille.
    bool reorderToward(_Unit u, String targetId, bool toLeft) {
      if (u.primaryId == targetId || u.satellites.contains(targetId)) return true;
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

    // Couples inter-familles : un mariage reliant deux familles racines distinctes
    // (chaque conjoint·e ayant sa propre ascendance, ex. ego⨯conjoint·e, ou les
    // parents divorcés d'un·e conjoint·e). On ordonne les familles le long de la
    // chaîne de mariages (depuis l'ego) et, dans chacune, on pousse le membre marié
    // vers la frontière qui touche la famille voisine.
    final primaryIds = {for (final u in units) u.primaryId};
    final crossLinks = <_Unit, List<({_Unit other, String mine})>>{};
    final seenLink = <String>{};
    for (final n in nodes) {
      final a = n.person.id;
      if (!primaryIds.contains(a)) continue;
      for (final b in n.partnerIds) {
        if (!primaryIds.contains(b)) continue;
        final key = a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';
        if (!seenLink.add(key)) continue;
        final fa = rootUnitContaining(a), fb = rootUnitContaining(b);
        if (fa == null || fb == null || identical(fa, fb)) continue;
        crossLinks.putIfAbsent(fa, () => []).add((other: fb, mine: a));
        crossLinks.putIfAbsent(fb, () => []).add((other: fa, mine: b));
      }
    }

    if (crossLinks.isNotEmpty) {
      // Ordre des familles : parcours en largeur depuis celle de l'ego.
      final egoRoot = rootUnitContaining(egoId);
      final ordered = <_Unit>[];
      final visited = <_Unit>{};
      final queue = <_Unit>[?egoRoot];
      while (queue.isNotEmpty) {
        final f = queue.removeAt(0);
        if (!visited.add(f)) continue;
        ordered.add(f);
        for (final link in crossLinks[f] ?? const []) {
          queue.add(link.other);
        }
      }
      for (final ru in rootUnits) {
        if (!visited.contains(ru)) ordered.add(ru);
      }
      rootUnits
        ..clear()
        ..addAll(ordered);

      // Oriente chaque membre marié vers la famille voisine (gauche si avant).
      final famIndex = {for (var i = 0; i < rootUnits.length; i++) rootUnits[i]: i};
      final mineToOther = <String, _Unit>{};
      crossLinks.forEach((fam, links) {
        final fi = famIndex[fam]!;
        for (final link in links) {
          reorderToward(fam, link.mine, famIndex[link.other]! < fi);
          mineToOther[link.mine] = link.other;
        }
      });

      // Priorité à la co-parentalité : pour un pivot remarié, on place ses
      // satellites du côté OPPOSÉ à sa famille co-parente inter-familles, afin que
      // la co-parente soit adjacente au pivot (et le/la conjoint·e sans enfants en
      // commun rejeté·e à l'extérieur).
      for (final u in units) {
        if (u.satellites.isEmpty) continue;
        final other = mineToOther[u.primaryId];
        final myFam = rootUnitContaining(u.primaryId);
        if (other == null || myFam == null) continue;
        // co-parente à droite (index supérieur) → satellites à gauche.
        if ((famIndex[other] ?? 0) > (famIndex[myFam] ?? 0)) u.satellitesLeft = true;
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

    // Empaquetage par contour : on tasse chaque famille vers la gauche contre le
    // contour droit du bloc déjà placé (écart ≥ kSiblingGap, génération par
    // génération). Combiné au tri/orientation ci-dessus, les conjoint·e·s
    // inter-familles deviennent adjacent·e·s sans chevauchement.
    if (crossLinks.isNotEmpty && rootUnits.length > 1) {
      List<_Unit> flatten(_Unit u) => [u, for (final c in u.children) ...flatten(c)];
      final clusterRight = <int, double>{};
      void absorb(List<_Unit> fam) {
        for (final u in fam) {
          clusterRight[u.generation] =
              max(clusterRight[u.generation] ?? double.negativeInfinity, u.left + u.width);
        }
      }
      absorb(flatten(rootUnits.first));
      for (var i = 1; i < rootUnits.length; i++) {
        final fam = flatten(rootUnits[i]);
        var shift = double.infinity;
        for (final u in fam) {
          final cr = clusterRight[u.generation];
          if (cr != null) shift = min(shift, u.left - (cr + kSiblingGap));
        }
        if (shift.isFinite && shift > 0) {
          for (final u in fam) {
            u.left -= shift;
          }
        }
        absorb(fam);
      }
    }

    // Générations → Y (les ascendants en haut, les descendants en bas).
    final minGen = nodes.map((n) => n.generation).reduce(min);
    double yOf(int gen) => kPad + (gen - minGen) * kRowH;

    final rects = <String, Rect>{};
    for (final u in units) {
      final y = yOf(u.generation);
      var x = u.left;
      if (u.satellitesLeft) {
        for (final s in u.satellites) {
          rects[s] = Rect.fromLTWH(x, y, kCardW, kCardH);
          x += kCardW + kCoupleGap;
        }
        rects[u.primaryId] = Rect.fromLTWH(x, y, kCardW, kCardH);
      } else {
        rects[u.primaryId] = Rect.fromLTWH(x, y, kCardW, kCardH);
        for (final s in u.satellites) {
          x += kCardW + kCoupleGap;
          rects[s] = Rect.fromLTWH(x, y, kCardW, kCardH);
        }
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
        final status = n.partnerStatus[b] ?? byId[b]?.partnerStatus[a] ?? UnionStatus.partners;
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
          ], status));
        } else {
          // Routage orthogonal par le couloir sous la rangée.
          final busY = max(left.bottom, right.bottom) + kRowGap * 0.4;
          couples.add(CoupleEdge([
            Offset(left.center.dx, left.bottom),
            Offset(left.center.dx, busY),
            Offset(right.center.dx, busY),
            Offset(right.center.dx, right.bottom),
          ], status));
        }
      }
    }

    // Traits de filiation : un peigne par couple-parent (les enfants sont groupés
    // par co-parent, d'où potentiellement plusieurs peignes pour un pivot remarié).
    final families = <FamilyEdge>[];
    for (final u in units) {
      if (u.children.isEmpty) continue;
      final pivotRect = rects[u.primaryId]!;
      final groups = <String, List<_Unit>>{};
      for (final c in u.children) {
        final parents = byId[c.primaryId]!.parentIds;
        final co = u.satellites.firstWhere(parents.contains, orElse: () => '');
        groups.putIfAbsent(co, () => []).add(c);
      }
      groups.forEach((co, kids) {
        var coRect = co.isEmpty ? null : rects[co];
        // Couple inter-familles : le co-parent n'est pas un satellite mais une
        // carte distincte (autre famille). On centre le peigne sur le milieu du
        // couple pour que le lien des enfants tombe bien sous les deux parents.
        if (coRect == null) {
          for (final pid in byId[kids.first.primaryId]!.parentIds) {
            if (pid != u.primaryId && rects.containsKey(pid)) {
              coRect = rects[pid];
              break;
            }
          }
        }
        // On ne centre le peigne sur le milieu du couple QUE si les deux parents
        // sont adjacents. Si une carte tierce s'intercale (ex. l'autre conjoint·e
        // du pivot remarié), le milieu tomberait sur elle → on ancre alors le
        // peigne sous le parent porteur des enfants.
        if (coRect != null) {
          final lo = pivotRect.left < coRect.left ? pivotRect : coRect;
          final hi = pivotRect.left < coRect.left ? coRect : pivotRect;
          final blocked = rects.values.any((r) =>
              !identical(r, lo) &&
              !identical(r, hi) &&
              (r.center.dy - pivotRect.center.dy).abs() < 0.5 &&
              r.left >= lo.right - 0.5 &&
              r.right <= hi.left + 0.5);
          if (blocked) coRect = null;
        }
        final parentX =
            coRect != null ? (pivotRect.center.dx + coRect.center.dx) / 2 : pivotRect.center.dx;
        families.add(FamilyEdge(
          parentX: parentX,
          parentBottomY: pivotRect.bottom,
          busY: pivotRect.bottom + kRowGap / 2,
          childTops: [
            for (final c in kids)
              Offset(rects[c.primaryId]!.center.dx, rects[c.primaryId]!.top),
          ],
        ));
      });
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
