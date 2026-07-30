import 'package:familydirectory/core/application/services/admin.service.dart';
import 'package:familydirectory/core/application/services/life_event.service.dart';
import 'package:familydirectory/core/domain/exceptions/api.exception.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/services/connectivity.service.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.admin.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.households.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.links.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.persons.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:flutter_test/flutter_test.dart';

/// Connectivité pilotée par le test (l'écriture est verrouillée hors ligne).
class _Connectivity implements ConnectivityService {
  @override
  bool isOnline = true;

  @override
  Stream<bool> watch() => Stream.value(isOnline);
}

void main() {
  late InMemoryBackend backend;
  late LifeEventService life;
  late AdminService admin;
  late _Connectivity connectivity;

  const mode = AdminMode.superView;

  setUp(() {
    backend = InMemoryBackend.instance..reset();
    connectivity = _Connectivity();
    life = LifeEventService(
      InMemoryPersonsRepository(backend),
      InMemoryHouseholdsRepository(backend),
      InMemoryLinksRepository(backend),
      connectivity,
    );
    admin = AdminService(
      InMemoryAdminRepository(backend),
      InMemoryPersonsRepository(backend),
      InMemoryLinksRepository(backend),
      connectivity,
    );
  });

  group('naissance', () {
    test('rattache l’enfant à ses deux parents en un seul geste', () async {
      final me = backend.me;
      final union = backend.view.unions.firstWhere((u) => u.partnerOf(me.id) != null);
      final conjoint = union.partnerOf(me.id)!;

      final child = await life.recordBirth(
        parentId: me.id,
        coParentId: conjoint,
        firstName: 'Nouveau',
        lastName: 'Martin',
        birthDate: DateTime(2026, 3, 1),
        gender: Gender.female,
        mode: mode,
      );

      final parents = backend.view.parentChild
          .where((l) => l.childId == child.id)
          .map((l) => l.parentId)
          .toSet();
      expect(parents, {me.id, conjoint});
    });

    test('sans co-parent, une seule filiation', () async {
      final child = await life.recordBirth(
        parentId: backend.me.id,
        firstName: 'Solo',
        lastName: 'Martin',
        mode: mode,
      );
      final parents = backend.view.parentChild.where((l) => l.childId == child.id);
      expect(parents, hasLength(1));
    });

    test('l’écriture est refusée hors connexion', () async {
      connectivity.isOnline = false;
      expect(
        () => life.recordBirth(
          parentId: backend.me.id,
          firstName: 'Hors',
          lastName: 'Ligne',
          mode: mode,
        ),
        throwsA(isA<ApiException>().having((e) => e.isOffline, 'isOffline', isTrue)),
      );
    });
  });

  group('couple', () {
    test('l’union évolue sans changer d’identité ni perdre le couple', () async {
      final me = backend.me;
      final before = backend.view.unions.firstWhere((u) => u.partnerOf(me.id) != null);
      expect(before.status, UnionStatus.married);

      await life.updateUnion(
        before.id,
        status: UnionStatus.divorced,
        endedOn: DateTime(2026, 6, 1),
        mode: mode,
      );

      final after = backend.view.unions.firstWhere((u) => u.id == before.id);
      expect(after.status, UnionStatus.divorced);
      expect(after.endedOn, DateTime(2026, 6, 1));
      expect(after.personAId, before.personAId);
      expect(after.personBId, before.personBId);
    });

    test('une réconciliation efface la date de fin', () async {
      final union = backend.view.unions.first;
      await life.updateUnion(
        union.id,
        status: UnionStatus.separated,
        endedOn: DateTime(2026, 1, 1),
        mode: mode,
      );
      await life.updateUnion(union.id, status: UnionStatus.married, mode: mode);

      final after = backend.view.unions.firstWhere((u) => u.id == union.id);
      expect(after.status, UnionStatus.married);
      expect(after.endedOn, isNull);
    });

    test('un nouveau conjoint entre dans la tribu par son union', () async {
      final leo = backend.view.persons.firstWhere((p) => p.firstName == 'Léo');
      final partner = await life.addPartner(
        anchorId: leo.id,
        firstName: 'Nina',
        lastName: 'Roux',
        status: UnionStatus.partners,
        mode: mode,
      );

      final union = backend.view.unions.firstWhere((u) => u.partnerOf(leo.id) == partner.id);
      expect(union.status, UnionStatus.partners);
    });
  });

  group('foyer', () {
    test('prendre son propre logement détache la personne du foyer partagé', () async {
      final leo = backend.view.persons.firstWhere((p) => p.firstName == 'Léo');
      final before = leo.householdId;

      final household = await life.moveToOwnHousehold(
        leo.id,
        const NewHousehold(
          addressLine1: '12 rue Neuve',
          postalCode: '69001',
          city: 'Lyon',
          country: 'France',
        ),
        mode: mode,
      );

      final after = backend.view.persons.firstWhere((p) => p.id == leo.id);
      expect(after.householdId, household.id);
      expect(after.householdId, isNot(before));
    });

    test('le déménagement collectif garde le même foyer', () async {
      final me = backend.me;
      final household = backend.view.householdById(me.householdId)!;

      final moved = await life.moveHousehold(
        household.id,
        const NewHousehold(
          addressLine1: '5 rue des Fleurs',
          postalCode: '33000',
          city: 'Bordeaux',
          country: 'France',
        ),
        mode: mode,
      );

      expect(moved.id, household.id);
      expect(backend.view.householdById(household.id)!.city, 'Bordeaux');
    });
  });

  group('décès', () {
    test('la personne reste dans l’arbre, marquée défunte', () async {
      final robert = backend.view.persons.firstWhere((p) => p.firstName == 'Robert');
      await life.recordDeath(robert.id, DateTime(2020, 4, 2), mode: mode);

      final after = backend.view.persons.firstWhere((p) => p.id == robert.id);
      expect(after.isDeceased, isTrue);
      expect(after.deathDate, DateTime(2020, 4, 2));
    });
  });

  group('administration', () {
    test('la fusion repointe les liens du doublon sur la fiche conservée', () async {
      final claire = backend.view.persons.firstWhere((p) => p.firstName == 'Claire');
      final doublon = await admin.createPerson(
        const NewPerson(firstName: 'Claire', lastName: 'Martin'),
        mode: mode,
      );
      final enfant = await life.recordBirth(
        parentId: doublon.id,
        firstName: 'Enfant',
        lastName: 'Doublon',
        mode: mode,
      );

      await admin.merge(sourceId: doublon.id, targetId: claire.id, mode: mode);

      expect(backend.view.persons.any((p) => p.id == doublon.id), isFalse);
      final parents = backend.view.parentChild
          .where((l) => l.childId == enfant.id)
          .map((l) => l.parentId);
      expect(parents, contains(claire.id));
    });

    test('la suppression retire la fiche et toutes ses arêtes', () async {
      final hugo = backend.view.persons.firstWhere((p) => p.firstName == 'Hugo');
      await admin.deletePerson(hugo.id, mode: mode);

      expect(backend.view.persons.any((p) => p.id == hugo.id), isFalse);
      final dangling = backend.view.parentChild
          .where((l) => l.parentId == hugo.id || l.childId == hugo.id);
      expect(dangling, isEmpty);
    });

    test('un lien détaché disparaît de la vue', () async {
      final me = backend.me;
      final link = backend.view.parentChild.firstWhere((l) => l.childId == me.id);
      await admin.unlinkParentChild(link.id, mode: mode);
      expect(backend.view.parentChild.any((l) => l.id == link.id), isFalse);
    });

    test('la nature d’une filiation se corrige sans casser le lien', () async {
      final me = backend.me;
      final link = backend.view.parentChild.firstWhere((l) => l.childId == me.id);
      expect(link.kind, ParentKind.biological);

      await admin.updateParentChild(link.id, ParentKind.adoptive, mode: mode);

      final after = backend.view.parentChild.firstWhere((l) => l.id == link.id);
      expect(after.kind, ParentKind.adoptive);
      // Les extrémités ne bougent pas : c'est une correction, pas un repointage.
      expect(after.parentId, link.parentId);
      expect(after.childId, link.childId);
    });

    test('la nature choisie à la pose est conservée', () async {
      final me = backend.me;
      final beauFils = await admin.createPerson(
        const NewPerson(firstName: 'Beau-fils', lastName: 'Martin'),
        mode: mode,
      );

      await admin.linkParentChild(
        parentId: me.id,
        childId: beauFils.id,
        kind: ParentKind.step,
        mode: mode,
      );

      final link = backend.view.parentChild.firstWhere((l) => l.childId == beauFils.id);
      expect(link.kind, ParentKind.step);
    });

    test('le rôle se met à jour', () async {
      final claire = backend.view.persons.firstWhere((p) => p.firstName == 'Claire');
      final updated = await admin.setRole(
        personId: claire.id,
        role: Role.admin,
        mode: mode,
      );
      expect(updated.role, Role.admin);
    });
  });
}
