import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';

/// Accès à la vue égocentrée + écriture des personnes (BRIEF §5.1, §8.5).
abstract interface class PersonsRepository {
  Future<EgocentricView> fetchView({required AdminMode mode});
  Future<SelfPerson> fetchMe();
  Future<SelfPerson> updatePerson(String id, PersonPatch patch, {required AdminMode mode});
}
