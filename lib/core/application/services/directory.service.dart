import 'package:familydirectory/core/application/dtos/birthday.dto.dart';
import 'package:familydirectory/core/application/dtos/household.dto.dart';
import 'package:familydirectory/core/application/dtos/map_marker.dto.dart';
import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/core/application/dtos/tree_node.dto.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/services/connectivity.service.dart';
import 'package:familydirectory/core/domain/services/persons.repository.dart';
import 'package:familydirectory/core/domain/services/persons_cache.repository.dart';

/// Sert Annuaire / Carte / Arbre / Anniversaires depuis UNE vue égocentrée filtrée
/// (ARCHITECTURE §5, §11). Gère la lecture hors-ligne via le cache (BRIEF §9.3).
class DirectoryService {
  final PersonsRepository _persons;
  final PersonsCacheRepository _cache;
  final ConnectivityService _connectivity;

  const DirectoryService(this._persons, this._cache, this._connectivity);

  /// Récupère la vue : en ligne → réseau + mise en cache ; hors-ligne → cache.
  ///
  /// `useCache: false` pendant une observation (BRIEF §10.4) : le cache est
  /// celui de la personne connectée, sur son appareil. Y écrire la vue de
  /// quelqu'un d'autre la lui servirait au prochain démarrage hors ligne ; y
  /// lire lui montrerait sa propre vue en croyant observer. Sans réseau, une
  /// observation n'a donc simplement pas lieu.
  Future<EgocentricView> loadView({required AdminMode mode, bool useCache = true}) async {
    if (!useCache) return _persons.fetchView(mode: mode);
    if (_connectivity.isOnline) {
      final view = await _persons.fetchView(mode: mode);
      await _cache.replaceView(view);
      return view;
    }
    final cached = await _cache.readView();
    if (cached != null) return cached;
    // Pas de cache : on tente quand même le réseau (l'erreur remontera).
    return _persons.fetchView(mode: mode);
  }

  List<PersonDto> directory(EgocentricView view, {String query = ''}) {
    final q = query.trim().toLowerCase();
    final people = view.persons.where((p) => !p.isDeceased).toList()
      ..sort((a, b) {
        final byLast = a.lastName.toLowerCase().compareTo(b.lastName.toLowerCase());
        return byLast != 0 ? byLast : a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
      });
    return people
        .map((p) => PersonDto.fromDomain(p, view.householdById(p.householdId)))
        .where(
          (dto) =>
              q.isEmpty ||
              dto.fullName.toLowerCase().contains(q) ||
              (dto.city?.toLowerCase().contains(q) ?? false),
        )
        .toList();
  }

  /// Annuaire des foyers : un foyer par groupe d'habitants vivants, trié par
  /// ville puis nom. Filtre par ville, libellé du foyer, ou nom d'un habitant.
  List<HouseholdDto> households(EgocentricView view, {String query = ''}) {
    final q = query.trim().toLowerCase();
    final all = _buildHouseholds(view);
    all.sort((a, b) {
      final byCity = a.city.toLowerCase().compareTo(b.city.toLowerCase());
      return byCity != 0 ? byCity : a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
    if (q.isEmpty) return all;
    return all
        .where(
          (h) =>
              h.city.toLowerCase().contains(q) ||
              h.displayName.toLowerCase().contains(q) ||
              h.residents.any((p) => p.fullName.toLowerCase().contains(q)),
        )
        .toList();
  }

  /// Détail d'un foyer (null si introuvable / hors périmètre).
  HouseholdDto? householdById(EgocentricView view, String id) =>
      _buildHouseholds(view).where((h) => h.id == id).firstOrNull;

  List<HouseholdDto> _buildHouseholds(EgocentricView view) {
    final byHousehold = <String, List<PersonDto>>{};
    for (final p in view.persons) {
      if (p.isDeceased || p.householdId == null) continue;
      final household = view.householdById(p.householdId);
      if (household == null) continue;
      byHousehold.putIfAbsent(p.householdId!, () => []).add(PersonDto.fromDomain(p, household));
    }
    final result = <HouseholdDto>[];
    for (final entry in byHousehold.entries) {
      final household = view.householdById(entry.key)!;
      result.add(
        HouseholdDto(
          id: entry.key,
          label: household.label,
          city: household.city,
          oneLineAddress: household.oneLineAddress,
          hasExactAddress: household.hasExactAddress,
          residents: entry.value,
        ),
      );
    }
    return result;
  }

  List<MapMarkerDto> mapMarkers(EgocentricView view) {
    final byHousehold = <String, List<PersonDto>>{};
    for (final p in view.persons) {
      if (p.isDeceased || p.householdId == null) continue;
      final household = view.householdById(p.householdId);
      if (household == null || !household.hasCoordinates) continue;
      byHousehold.putIfAbsent(p.householdId!, () => []).add(PersonDto.fromDomain(p, household));
    }
    final markers = <MapMarkerDto>[];
    for (final entry in byHousehold.entries) {
      final household = view.householdById(entry.key)!;
      markers.add(
        MapMarkerDto(
          householdId: entry.key,
          city: household.city,
          latitude: household.latitude!,
          longitude: household.longitude!,
          isApproximate: !household.hasExactAddress,
          residents: entry.value,
        ),
      );
    }
    return markers;
  }

  List<BirthdayDto> birthdays(EgocentricView view) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <BirthdayDto>[];
    for (final p in view.persons) {
      if (p.isDeceased || p.birthDate == null) continue;
      var next = DateTime(now.year, p.birthDate!.month, p.birthDate!.day);
      if (next.isBefore(today)) next = DateTime(now.year + 1, p.birthDate!.month, p.birthDate!.day);
      final turningAge = next.year - p.birthDate!.year;
      result.add(
        BirthdayDto(
          person: PersonDto.fromDomain(p, view.householdById(p.householdId)),
          nextOccurrence: next,
          turningAge: turningAge,
          daysUntil: next.difference(today).inDays,
        ),
      );
    }
    result.sort((a, b) => a.daysUntil.compareTo(b.daysUntil));
    return result;
  }

  /// Arbre ego-centré (inclut les défunts). Générations calculées par BFS.
  List<TreeNodeDto> treeNodes(EgocentricView view) {
    final parentsOf = <String, List<String>>{};
    final childrenOf = <String, List<String>>{};
    for (final link in view.parentChild) {
      parentsOf.putIfAbsent(link.childId, () => []).add(link.parentId);
      childrenOf.putIfAbsent(link.parentId, () => []).add(link.childId);
    }
    final partnersOf = <String, List<String>>{};
    final partnerStatusOf = <String, Map<String, UnionStatus>>{};
    for (final u in view.unions) {
      partnersOf.putIfAbsent(u.personAId, () => []).add(u.personBId);
      partnersOf.putIfAbsent(u.personBId, () => []).add(u.personAId);
      partnerStatusOf.putIfAbsent(u.personAId, () => {})[u.personBId] = u.status;
      partnerStatusOf.putIfAbsent(u.personBId, () => {})[u.personAId] = u.status;
    }

    final generation = <String, int>{view.egoId: 0};
    final queue = <String>[view.egoId];
    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      final g = generation[current]!;
      for (final parent in parentsOf[current] ?? const []) {
        if (!generation.containsKey(parent)) {
          generation[parent] = g - 1;
          queue.add(parent);
        }
      }
      for (final child in childrenOf[current] ?? const []) {
        if (!generation.containsKey(child)) {
          generation[child] = g + 1;
          queue.add(child);
        }
      }
      for (final partner in partnersOf[current] ?? const []) {
        if (!generation.containsKey(partner)) {
          generation[partner] = g;
          queue.add(partner);
        }
      }
    }

    final nodes = view.persons
        .map(
          (p) => TreeNodeDto(
            person: PersonDto.fromDomain(p, view.householdById(p.householdId)),
            generation: generation[p.id] ?? 0,
            parentIds: parentsOf[p.id] ?? const [],
            partnerIds: partnersOf[p.id] ?? const [],
            partnerStatus: partnerStatusOf[p.id] ?? const {},
          ),
        )
        .toList()
      ..sort((a, b) {
        final byGen = a.generation.compareTo(b.generation);
        return byGen != 0 ? byGen : a.person.fullName.compareTo(b.person.fullName);
      });
    return nodes;
  }
}
