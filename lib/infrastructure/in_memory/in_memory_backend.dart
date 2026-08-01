import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/household.dart';
import 'package:familydirectory/core/domain/model/links.dart';
import 'package:familydirectory/core/domain/model/person.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:uuid/uuid.dart';

/// Backend en mémoire partagé : alimente le **mode démo** (et les tests) avec une
/// famille pré-calculée et cohérente, du point de vue d'un ego fixe. Les libellés
/// de parenté et les tiers sont déjà posés (la parenté est « calculée serveur » —
/// ici on simule ce serveur). Les mutations (ajout/édition) sont prises en compte
/// localement avec des valeurs par défaut raisonnables.
class InMemoryBackend {
  InMemoryBackend._() {
    _seed();
  }
  static final InMemoryBackend instance = InMemoryBackend._();

  /// Le numéro de la démo — pris dans la plage `06 39 98 XX XX` que l'ARCEP
  /// réserve à la fiction. Aucun abonné ne peut le porter : le saisir dans un
  /// build de production bascule l'app en mémoire (cf. `DemoMode`) sans risquer
  /// de détourner la connexion d'un vrai membre de la famille.
  static const demoPhone = '0639980000';
  static const _uuid = Uuid();

  late SelfPerson me;
  final List<Person> _persons = [];
  final List<Household> _households = [];
  final List<ParentChild> _parentChild = [];
  final List<FamilyUnion> _unions = [];
  String? _calendarToken;

  void reset() {
    _persons.clear();
    _households.clear();
    _parentChild.clear();
    _unions.clear();
    _calendarToken = null;
    _seed();
  }

  EgocentricView get view => EgocentricView(
    egoId: me.id,
    persons: List.unmodifiable(_persons),
    households: List.unmodifiable(_households),
    parentChild: List.unmodifiable(_parentChild),
    unions: List.unmodifiable(_unions),
  );

  SelfPerson updatePerson(String id, PersonPatch patch) {
    final index = _persons.indexWhere((p) => p.id == id);
    if (index == -1) return me;
    final p = _persons[index];
    final json = p.toJson();
    final updates = patch.toJson();
    json.addAll(updates);
    if (updates.containsKey('death_date')) {
      json['is_deceased'] = updates['death_date'] != null;
    }
    _persons[index] = Person.fromJson(json);
    if (id == me.id) {
      final meJson = me.toJson()..addAll(updates);
      me = SelfPerson.fromJson(meJson);
    }
    return _selfFromPersonId(id) ?? me;
  }

  /// Filiation avec son identité, comme le ferait le serveur.
  static ParentChild _pc(String parent, String child) =>
      ParentChild(id: _uuid.v4(), parentId: parent, childId: child);

  /// Union en ordre canonique (a < b), avec son identité.
  static FamilyUnion _union(String a, String b, UnionStatus status) {
    final sorted = [a, b]..sort();
    return FamilyUnion(
      id: _uuid.v4(),
      personAId: sorted.first,
      personBId: sorted.last,
      status: status,
    );
  }

  void addParentChild(ParentChild link) => _parentChild.add(link);

  void linkUnion(String a, String b, UnionStatus status) =>
      _unions.add(_union(a, b, status));

  void updateUnion(String id, UnionPatch patch) {
    final index = _unions.indexWhere((u) => u.id == id);
    if (index == -1) return;
    final current = _unions[index];
    _unions[index] = FamilyUnion(
      id: current.id,
      personAId: current.personAId,
      personBId: current.personBId,
      status: patch.status ?? current.status,
      startedOn: patch.startedOnProvided ? patch.startedOn : current.startedOn,
      endedOn: patch.endedOnProvided ? patch.endedOn : current.endedOn,
    );
  }

  void updateParentChild(String id, ParentKind kind) {
    final index = _parentChild.indexWhere((l) => l.id == id);
    if (index == -1) return;
    final current = _parentChild[index];
    _parentChild[index] = ParentChild(
      id: current.id,
      parentId: current.parentId,
      childId: current.childId,
      kind: kind,
    );
  }

  void deleteParentChild(String id) =>
      _parentChild.removeWhere((l) => l.id == id);

  void deleteUnion(String id) => _unions.removeWhere((u) => u.id == id);

  /// Crée une personne et pose son lien, comme `POST /persons` côté serveur.
  /// Le jumeau ne recalcule pas la parenté (moteur serveur) : la nouvelle fiche
  /// reçoit un libellé neutre, elle prendra le bon au prochain aller-retour.
  SelfPerson createPerson(NewPerson draft) {
    final id = _uuid.v4();
    final person = Person(
      id: id,
      firstName: draft.firstName,
      lastName: draft.lastName,
      maidenName: draft.maidenName,
      gender: draft.gender ?? Gender.unknown,
      birthDate: draft.birthDate,
      deathDate: draft.deathDate,
      phoneNumber: draft.phoneNumber,
      role: Role.member,
      claimed: false,
      householdId: draft.householdId,
      relationLabel: draft.link?.type.label ?? 'Proche',
      relationCategory: switch (draft.link?.type) {
        LinkType.parent => LinkCategory.parent,
        LinkType.child => LinkCategory.child,
        LinkType.spouse => LinkCategory.spouse,
        null => LinkCategory.extended,
      },
      tier: VisibilityTier.closeCircle,
      isDeceased: draft.deathDate != null,
      canEdit: true,
    );
    _persons.add(person);

    final link = draft.link;
    if (link != null) {
      switch (link.type) {
        case LinkType.parent:
          _parentChild.add(_pc(id, link.anchorId));
        case LinkType.child:
          _parentChild.add(_pc(link.anchorId, id));
          final coParent = draft.coParent;
          if (coParent != null) _parentChild.add(_pc(coParent.personId, id));
        case LinkType.spouse:
          _unions.add(
            _union(link.anchorId, id, link.unionStatus ?? UnionStatus.partners),
          );
      }
    }
    return _selfFromPersonId(id)!;
  }

  /// Les fiches administrables — dans le jumeau, toute la tribu.
  List<SelfPerson> administrablePersons() =>
      _persons.map((p) => _selfFromPersonId(p.id)!).toList();

  SelfPerson selfOf(String id) => _selfFromPersonId(id) ?? me;

  SelfPerson setRole(String id, Role role) {
    final index = _persons.indexWhere((p) => p.id == id);
    if (index == -1) return me;
    final json = _persons[index].toJson()..['role'] = role.wire;
    _persons[index] = Person.fromJson(json);
    return _selfFromPersonId(id)!;
  }

  /// Fusion d'un doublon : les liens de la source sont repointés sur la cible,
  /// puis la source disparaît.
  void merge(String sourceId, String targetId) {
    for (var i = 0; i < _parentChild.length; i++) {
      final l = _parentChild[i];
      if (l.parentId == sourceId) {
        _parentChild[i] = ParentChild(
          id: l.id,
          parentId: targetId,
          childId: l.childId,
          kind: l.kind,
        );
      } else if (l.childId == sourceId) {
        _parentChild[i] = ParentChild(
          id: l.id,
          parentId: l.parentId,
          childId: targetId,
          kind: l.kind,
        );
      }
    }
    // Les liens devenus réflexifs ou en double n'ont plus de sens.
    final seen = <String>{};
    _parentChild.removeWhere((l) {
      if (l.parentId == l.childId) return true;
      return !seen.add('${l.parentId}>${l.childId}');
    });
    _unions.removeWhere(
      (u) => u.personAId == sourceId || u.personBId == sourceId,
    );
    _persons.removeWhere((p) => p.id == sourceId);
  }

  void deletePerson(String id) {
    _persons.removeWhere((p) => p.id == id);
    _parentChild.removeWhere((l) => l.parentId == id || l.childId == id);
    _unions.removeWhere((u) => u.personAId == id || u.personBId == id);
  }

  Household createHousehold(NewHousehold draft) {
    final household = Household(
      id: _uuid.v4(),
      label: draft.label,
      addressLine1: draft.addressLine1,
      addressLine2: draft.addressLine2,
      postalCode: draft.postalCode,
      city: draft.city,
      country: draft.country,
      latitude: draft.latitude ?? 48.8566,
      longitude: draft.longitude ?? 2.3522,
    );
    _households.add(household);
    if (draft.assignPersonId != null) {
      final index = _persons.indexWhere((p) => p.id == draft.assignPersonId);
      if (index != -1) {
        final json = _persons[index].toJson()..['household_id'] = household.id;
        _persons[index] = Person.fromJson(json);
      }
    }
    return household;
  }

  Household updateHousehold(String id, NewHousehold draft) {
    final index = _households.indexWhere((h) => h.id == id);
    final household = Household(
      id: id,
      label: draft.label,
      addressLine1: draft.addressLine1,
      addressLine2: draft.addressLine2,
      postalCode: draft.postalCode,
      city: draft.city,
      country: draft.country,
      latitude:
          draft.latitude ??
          (index == -1 ? 48.8566 : _households[index].latitude),
      longitude:
          draft.longitude ??
          (index == -1 ? 2.3522 : _households[index].longitude),
    );
    if (index == -1) {
      _households.add(household);
    } else {
      _households[index] = household;
    }
    return household;
  }

  String calendarToken() => _calendarToken ??= _uuid.v4().replaceAll('-', '');
  String rotateCalendarToken() =>
      _calendarToken = _uuid.v4().replaceAll('-', '');

  SelfPerson? _selfFromPersonId(String id) {
    final p = _persons.where((x) => x.id == id).firstOrNull;
    if (p == null) return null;
    return SelfPerson(
      id: p.id,
      firstName: p.firstName,
      lastName: p.lastName,
      maidenName: p.maidenName,
      gender: p.gender,
      birthDate: p.birthDate,
      deathDate: p.deathDate,
      phoneNumber: p.phoneNumber,
      role: p.role,
      claimed: p.claimed,
      photoUrl: p.photoUrl,
      householdId: p.householdId,
    );
  }

  void _seed() {
    final hTim = _uuid.v4();
    final hParents = _uuid.v4();
    final hClaire = _uuid.v4();
    final hHugo = _uuid.v4();

    final egoId = _uuid.v4();
    final sophie = _uuid.v4();
    final leo = _uuid.v4();
    final jean = _uuid.v4();
    final marie = _uuid.v4();
    final claire = _uuid.v4();
    final robert = _uuid.v4(); // grand-père défunt
    final paul = _uuid.v4(); // oncle
    final hugo = _uuid.v4(); // cousin germain
    // final yvette = _uuid.v4(); // grand-tante (tier B)

    me = SelfPerson(
      id: egoId,
      firstName: 'Tim',
      lastName: 'Martin',
      gender: Gender.male,
      role: Role.superAdmin,
      claimed: true,
      birthDate: DateTime(1990, 5, 12),
      phoneNumber: demoPhone,
      householdId: hTim,
    );

    Person p(
      String id,
      String first,
      String last,
      Gender g,
      String label,
      LinkCategory cat, {
      VisibilityTier tier = VisibilityTier.closeCircle,
      DateTime? birth,
      DateTime? death,
      String? household,
      Role role = Role.member,
      bool claimed = false,
    }) => Person(
      id: id,
      firstName: first,
      lastName: last,
      gender: g,
      role: role,
      claimed: claimed,
      birthDate: birth,
      deathDate: death,
      householdId: household,
      relationLabel: label,
      relationCategory: cat,
      tier: tier,
      isDeceased: death != null,
      canEdit: true,
      phoneNumber: tier == VisibilityTier.closeCircle ? null : null,
    );

    _persons.addAll([
      p(
        egoId,
        'Tim',
        'Martin',
        Gender.male,
        'Moi',
        LinkCategory.self,
        birth: DateTime(1990, 5, 12),
        household: hTim,
        role: Role.superAdmin,
        claimed: true,
      ),
      p(
        sophie,
        'Sophie',
        'Martin',
        Gender.female,
        'Conjointe',
        LinkCategory.spouse,
        birth: DateTime(1991, 8, 3),
        household: hTim,
        claimed: true,
      ),
      p(
        leo,
        'Léo',
        'Martin',
        Gender.male,
        'Fils',
        LinkCategory.child,
        birth: DateTime(2018, 2, 20),
        household: hTim,
      ),
      p(
        jean,
        'Jean',
        'Martin',
        Gender.male,
        'Père',
        LinkCategory.parent,
        birth: DateTime(1962, 11, 5),
        household: hParents,
        claimed: true,
      ),
      p(
        marie,
        'Marie',
        'Martin',
        Gender.female,
        'Mère',
        LinkCategory.parent,
        birth: DateTime(1964, 6, 18),
        household: hParents,
        claimed: true,
      ),
      p(
        claire,
        'Claire',
        'Martin',
        Gender.female,
        'Sœur',
        LinkCategory.sibling,
        birth: DateTime(1993, 1, 9),
        household: hClaire,
      ),
      p(
        robert,
        'Robert',
        'Martin',
        Gender.male,
        'Grand-père',
        LinkCategory.parent,
        birth: DateTime(1935, 3, 1),
        death: DateTime(2015, 9, 12),
      ),
      p(
        paul,
        'Paul',
        'Martin',
        Gender.male,
        'Oncle',
        LinkCategory.extended,
        birth: DateTime(1966, 4, 22),
        household: hParents,
      ),
      p(
        hugo,
        'Hugo',
        'Martin',
        Gender.male,
        'Cousin germain',
        LinkCategory.extended,
        birth: DateTime(1995, 12, 30),
        household: hHugo,
      ),
      // p(yvette, 'Yvette', 'Roux', Gender.female, 'Grand-tante', LinkCategory.extended,
      //     tier: VisibilityTier.extended, birth: DateTime(1948, 7, 14), household: hHugo),
    ]);

    _households.addAll([
      Household(
        id: hTim,
        label: 'Chez Tim & Sophie',
        addressLine1: '12 rue des Lilas',
        postalCode: '75011',
        city: 'Paris',
        country: 'France',
        latitude: 48.8566,
        longitude: 2.3522,
      ),
      Household(
        id: hParents,
        label: 'Maison de famille',
        addressLine1: '3 chemin des Vignes',
        postalCode: '69005',
        city: 'Lyon',
        country: 'France',
        latitude: 45.7640,
        longitude: 4.8357,
      ),
      Household(
        id: hClaire,
        addressLine1: '8 quai du Port',
        postalCode: '13002',
        city: 'Marseille',
        country: 'France',
        latitude: 43.2965,
        longitude: 5.3698,
      ),
      // Foyer tier B : ville seulement, coordonnées centre-ville (arrondies).
      Household(
        id: hHugo,
        city: 'Bordeaux',
        country: 'France',
        latitude: 44.84,
        longitude: -0.58,
      ),
    ]);

    _parentChild.addAll([
      _pc(jean, egoId),
      _pc(marie, egoId),
      _pc(jean, claire),
      _pc(marie, claire),
      _pc(robert, jean),
      _pc(robert, paul),
      _pc(paul, hugo),
      _pc(egoId, leo),
      _pc(sophie, leo),
    ]);

    _unions.addAll([
      _union(egoId, sophie, UnionStatus.married),
      _union(jean, marie, UnionStatus.married),
    ]);
  }
}
