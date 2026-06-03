import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/household.dart';
import 'package:family_directory/core/domain/model/links.dart';
import 'package:family_directory/core/domain/model/person.dart';
import 'package:family_directory/core/domain/model/self_person.dart';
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

  static const demoPhone = '+33612345678';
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

  SelfPerson createPerson(NewPerson draft) {
    final id = _uuid.v4();
    final category = switch (draft.link?.type) {
      'parent' => LinkCategory.parent,
      'child' => LinkCategory.child,
      'spouse' => LinkCategory.spouse,
      _ => LinkCategory.extended,
    };
    final label = switch (draft.link?.type) {
      'parent' => 'Parent',
      'child' => 'Enfant',
      'spouse' => 'Conjoint·e',
      _ => 'Famille',
    };
    _persons.add(
      Person(
        id: id,
        firstName: draft.firstName,
        lastName: draft.lastName,
        maidenName: draft.maidenName,
        gender: Gender.fromWire(draft.gender),
        birthDate: draft.birthDate,
        role: Role.member,
        claimed: false,
        householdId: draft.householdId,
        phoneNumber: draft.phoneNumber,
        relationLabel: label,
        relationCategory: category,
        tier: VisibilityTier.closeCircle,
        isDeceased: false,
        canEdit: true,
      ),
    );
    if (draft.link != null) {
      final anchor = draft.link!.anchorId;
      switch (draft.link!.type) {
        case 'parent':
          _parentChild.add(ParentChild(parentId: id, childId: anchor));
        case 'child':
          _parentChild.add(ParentChild(parentId: anchor, childId: id));
        case 'spouse':
          final sorted = [anchor, id]..sort();
          _unions.add(
            FamilyUnion(personAId: sorted.first, personBId: sorted.last, status: UnionStatus.partners),
          );
      }
    }
    return _selfFromPersonId(id) ?? me;
  }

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

  void deletePerson(String id) {
    _persons.removeWhere((p) => p.id == id);
    _parentChild.removeWhere((l) => l.parentId == id || l.childId == id);
    _unions.removeWhere((u) => u.personAId == id || u.personBId == id);
  }

  void addParentChild(ParentChild link) => _parentChild.add(link);

  void linkUnion(String a, String b, UnionStatus status) {
    final sorted = [a, b]..sort();
    _unions.add(FamilyUnion(personAId: sorted.first, personBId: sorted.last, status: status));
  }

  Household createHousehold(NewHousehold draft) {
    final household = Household(
      id: _uuid.v4(),
      label: draft.label,
      addressLine1: draft.addressLine1,
      addressLine2: draft.addressLine2,
      postalCode: draft.postalCode,
      city: draft.city,
      region: draft.region,
      country: draft.country,
      latitude: 48.8566,
      longitude: 2.3522,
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
      region: draft.region,
      country: draft.country,
      latitude: index == -1 ? 48.8566 : _households[index].latitude,
      longitude: index == -1 ? 2.3522 : _households[index].longitude,
    );
    if (index == -1) {
      _households.add(household);
    } else {
      _households[index] = household;
    }
    return household;
  }

  String calendarToken() => _calendarToken ??= _uuid.v4().replaceAll('-', '');
  String rotateCalendarToken() => _calendarToken = _uuid.v4().replaceAll('-', '');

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
      bio: p.bio,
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
    final yvette = _uuid.v4(); // grand-tante (tier B)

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
      p(egoId, 'Tim', 'Martin', Gender.male, 'Moi', LinkCategory.self,
          birth: DateTime(1990, 5, 12), household: hTim, role: Role.superAdmin, claimed: true),
      p(sophie, 'Sophie', 'Martin', Gender.female, 'Conjointe', LinkCategory.spouse,
          birth: DateTime(1991, 8, 3), household: hTim, claimed: true),
      p(leo, 'Léo', 'Martin', Gender.male, 'Fils', LinkCategory.child,
          birth: DateTime(2018, 2, 20), household: hTim),
      p(jean, 'Jean', 'Martin', Gender.male, 'Père', LinkCategory.parent,
          birth: DateTime(1962, 11, 5), household: hParents, claimed: true),
      p(marie, 'Marie', 'Martin', Gender.female, 'Mère', LinkCategory.parent,
          birth: DateTime(1964, 6, 18), household: hParents, claimed: true),
      p(claire, 'Claire', 'Martin', Gender.female, 'Sœur', LinkCategory.sibling,
          birth: DateTime(1993, 1, 9), household: hClaire),
      p(robert, 'Robert', 'Martin', Gender.male, 'Grand-père', LinkCategory.parent,
          birth: DateTime(1935, 3, 1), death: DateTime(2015, 9, 12)),
      p(paul, 'Paul', 'Martin', Gender.male, 'Oncle', LinkCategory.extended,
          birth: DateTime(1966, 4, 22), household: hParents),
      p(hugo, 'Hugo', 'Martin', Gender.male, 'Cousin germain', LinkCategory.extended,
          birth: DateTime(1995, 12, 30), household: hHugo),
      p(yvette, 'Yvette', 'Roux', Gender.female, 'Grand-tante', LinkCategory.extended,
          tier: VisibilityTier.extended, birth: DateTime(1948, 7, 14), household: hHugo),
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
      ParentChild(parentId: jean, childId: egoId),
      ParentChild(parentId: marie, childId: egoId),
      ParentChild(parentId: jean, childId: claire),
      ParentChild(parentId: marie, childId: claire),
      ParentChild(parentId: robert, childId: jean),
      ParentChild(parentId: robert, childId: paul),
      ParentChild(parentId: paul, childId: hugo),
      ParentChild(parentId: egoId, childId: leo),
      ParentChild(parentId: sophie, childId: leo),
    ]);

    _unions.addAll([
      FamilyUnion(
        personAId: ([egoId, sophie]..sort()).first,
        personBId: ([egoId, sophie]..sort()).last,
        status: UnionStatus.married,
      ),
      FamilyUnion(
        personAId: ([jean, marie]..sort()).first,
        personBId: ([jean, marie]..sort()).last,
        status: UnionStatus.married,
      ),
    ]);
  }
}
