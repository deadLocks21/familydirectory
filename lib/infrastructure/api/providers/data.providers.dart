import 'package:familydirectory/core/application/services/admin.service.dart';
import 'package:familydirectory/core/application/services/calendar.service.dart';
import 'package:familydirectory/core/application/services/directory.service.dart';
import 'package:familydirectory/core/application/services/household.service.dart';
import 'package:familydirectory/core/application/services/life_event.service.dart';
import 'package:familydirectory/core/application/services/person_edit.service.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/services/admin.repository.dart';
import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:familydirectory/core/domain/services/households.repository.dart';
import 'package:familydirectory/core/domain/services/links.repository.dart';
import 'package:familydirectory/core/domain/services/persons.repository.dart';
import 'package:familydirectory/infrastructure/api/dio.admin.repository.dart';
import 'package:familydirectory/infrastructure/api/dio.calendar.repository.dart';
import 'package:familydirectory/infrastructure/api/dio.households.repository.dart';
import 'package:familydirectory/infrastructure/api/dio.links.repository.dart';
import 'package:familydirectory/infrastructure/api/dio.persons.repository.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/impersonation.providers.dart';
import 'package:familydirectory/infrastructure/cache/providers/cache.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.admin.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.calendar.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.households.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.links.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.persons.repository.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'data.providers.g.dart';

@riverpod
PersonsRepository personsRepository(Ref ref) {
  if (ref.watch(demoModeProvider)) {
    ref.keepAlive();
    return InMemoryPersonsRepository();
  }
  return DioPersonsRepository(ref.watch(dioProvider));
}

@riverpod
HouseholdsRepository householdsRepository(Ref ref) {
  if (ref.watch(demoModeProvider)) {
    ref.keepAlive();
    return InMemoryHouseholdsRepository();
  }
  return DioHouseholdsRepository(ref.watch(dioProvider));
}

@riverpod
LinksRepository linksRepository(Ref ref) {
  if (ref.watch(demoModeProvider)) {
    ref.keepAlive();
    return InMemoryLinksRepository();
  }
  return DioLinksRepository(ref.watch(dioProvider));
}

@riverpod
AdminRepository adminRepository(Ref ref) {
  if (ref.watch(demoModeProvider)) {
    ref.keepAlive();
    return InMemoryAdminRepository();
  }
  return DioAdminRepository(ref.watch(dioProvider));
}

@riverpod
CalendarRepository calendarRepository(Ref ref) {
  if (ref.watch(demoModeProvider)) {
    ref.keepAlive();
    return InMemoryCalendarRepository();
  }
  return DioCalendarRepository(ref.watch(dioProvider));
}

@riverpod
DirectoryService directoryService(Ref ref) => DirectoryService(
  ref.watch(personsRepositoryProvider),
  ref.watch(personsCacheRepositoryProvider),
  ref.watch(connectivityServiceProvider),
);

@riverpod
PersonEditService personEditService(Ref ref) => PersonEditService(
  ref.watch(personsRepositoryProvider),
  ref.watch(connectivityServiceProvider),
);

@riverpod
HouseholdService householdService(Ref ref) => HouseholdService(
  ref.watch(householdsRepositoryProvider),
  ref.watch(personsRepositoryProvider),
  ref.watch(connectivityServiceProvider),
);

/// Les gestes de la vie courante (naissance, déménagement, union, décès).
@riverpod
LifeEventService lifeEventService(Ref ref) => LifeEventService(
  ref.watch(personsRepositoryProvider),
  ref.watch(householdsRepositoryProvider),
  ref.watch(linksRepositoryProvider),
  ref.watch(connectivityServiceProvider),
);

/// La console de maintenance (doublons, transfert, rôles, liens arbitraires).
@riverpod
AdminService adminService(Ref ref) => AdminService(
  ref.watch(adminRepositoryProvider),
  ref.watch(personsRepositoryProvider),
  ref.watch(linksRepositoryProvider),
  ref.watch(connectivityServiceProvider),
);

/// Liste à plat des fiches administrables. Se recharge avec le mode admin,
/// et à l'entrée/sortie d'une observation (la console suit alors le rôle de la
/// personne observée — un membre n'y a pas accès).
@riverpod
Future<List<SelfPerson>> adminPersons(Ref ref) {
  ref.watch(impersonationProvider);
  final mode = ref.watch(adminModeControllerProvider);
  return ref.watch(adminServiceProvider).loadPersons(mode: mode);
}

/// Les **pairs** super admins observables (BRIEF §10.4), soi excepté.
///
/// Toujours chargés en mode `super`, quel que soit le mode courant : un pair
/// peut très bien se trouver hors du voisinage, et le mode « normal » ne fait
/// que prévisualiser une vue bornée — il ne doit pas amputer la liste.
///
/// Ne sert qu'au geste de mise au point des réglages, qui n'apparaît que si le
/// build le permet et si le serveur en a donné le droit.
@riverpod
Future<List<SelfPerson>> superAdminPeers(Ref ref) async {
  final me = ref.watch(viewerPersonProvider);
  final persons = await ref
      .watch(adminServiceProvider)
      .loadPersons(mode: AdminMode.superView);
  return persons
      .where((p) => p.role == Role.superAdmin && p.id != me?.id)
      .toList();
}

@riverpod
CalendarService calendarService(Ref ref) =>
    CalendarService(ref.watch(calendarRepositoryProvider));

/// LA vue égocentrée filtrée : source unique d'Annuaire / Carte / Arbre / Anniv.
/// Se recharge quand le mode admin change, et à l'entrée/sortie d'une
/// observation — sans quoi on garderait à l'écran un mélange des deux vues.
@riverpod
Future<EgocentricView> egocentricView(Ref ref) {
  final impersonating = ref.watch(isImpersonatingProvider);
  // Le mode admin est sans objet en observation : c'est le rôle de la personne
  // observée qui borne sa vue, et un pair super admin n'est pas observable.
  final mode = impersonating ? AdminMode.normal : ref.watch(adminModeControllerProvider);
  return ref
      .watch(directoryServiceProvider)
      .loadView(mode: mode, useCache: !impersonating);
}
