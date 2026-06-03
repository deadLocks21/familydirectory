import 'package:dio/dio.dart';
import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/self_person.dart';
import 'package:family_directory/core/domain/services/persons.repository.dart';
import 'package:family_directory/infrastructure/http/error_mapper.dart';

class DioPersonsRepository implements PersonsRepository {
  final Dio _dio;
  const DioPersonsRepository(this._dio);

  Map<String, dynamic>? _modeQuery(AdminMode mode) =>
      mode.queryParam == null ? null : {'mode': mode.queryParam};

  @override
  Future<EgocentricView> fetchView({required AdminMode mode}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/persons',
        queryParameters: _modeQuery(mode),
      );
      return EgocentricView.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<SelfPerson> fetchMe() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/me');
      return SelfPerson.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<SelfPerson> createPerson(NewPerson draft, {required AdminMode mode}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/persons',
        queryParameters: _modeQuery(mode),
        data: {
          'first_name': draft.firstName,
          'last_name': draft.lastName,
          if (draft.maidenName != null) 'maiden_name': draft.maidenName,
          'gender': draft.gender,
          if (draft.birthDate != null)
            'birth_date': draft.birthDate!.toIso8601String().substring(0, 10),
          if (draft.phoneNumber != null && draft.phoneNumber!.isNotEmpty)
            'phone_number': draft.phoneNumber,
          if (draft.householdId != null) 'household_id': draft.householdId,
          if (draft.link != null)
            'link': {'anchor_id': draft.link!.anchorId, 'type': draft.link!.type},
        },
      );
      return SelfPerson.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<SelfPerson> updatePerson(String id, PersonPatch patch, {required AdminMode mode}) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/persons/$id',
        queryParameters: _modeQuery(mode),
        data: patch.toJson(),
      );
      return SelfPerson.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> deletePerson(String id, {required AdminMode mode}) async {
    try {
      await _dio.delete<void>('/persons/$id', queryParameters: _modeQuery(mode));
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }
}
