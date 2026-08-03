import 'package:familydirectory/core/domain/exceptions/api.exception.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/impersonation.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/services/admin.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';

class InMemoryAdminRepository implements AdminRepository {
  final InMemoryBackend _backend;
  InMemoryAdminRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<List<SelfPerson>> fetchPersons({required AdminMode mode}) async =>
      _backend.administrablePersons();

  @override
  Future<void> merge({
    required String sourceId,
    required String targetId,
    required AdminMode mode,
  }) async => _backend.merge(sourceId, targetId);

  @override
  Future<SelfPerson> transfer({
    required String personId,
    required String toPersonId,
    required AdminMode mode,
  }) async => _backend.selfOf(personId);

  @override
  Future<SelfPerson> setRole({
    required String personId,
    required Role role,
    required AdminMode mode,
  }) async => _backend.setRole(personId, role);

  /// Indisponible en démo : le jumeau sert une vue égocentrée pré-calculée pour
  /// une seule personne (le moteur de parenté vit côté serveur). Il ne saurait
  /// pas montrer celle d'un autre — et une observation qui ne change rien à
  /// l'écran serait pire qu'un refus.
  @override
  Future<ImpersonationGrant> impersonate({required String personId}) async =>
      throw const ApiException(
        code: 'demo_unsupported',
        message: 'Indisponible en mode démo — il faut une vraie API.',
      );

  /// Idem : la démo n'héberge qu'une famille, figée. Il n'y a pas d'autre tribu
  /// à proposer, et prétendre le contraire tromperait sur ce que fait le geste.
  @override
  Future<List<CandidateFamily>> fetchImpersonationCandidates() async =>
      throw const ApiException(
        code: 'demo_unsupported',
        message: 'Indisponible en mode démo — il faut une vraie API.',
      );
}
