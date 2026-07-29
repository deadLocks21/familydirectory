import 'package:dio/dio.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/services/persons.repository.dart';
import 'package:familydirectory/infrastructure/http/error_mapper.dart';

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
  Future<SelfPerson> createPerson(NewPerson draft, {required AdminMode mode}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/persons',
        queryParameters: _modeQuery(mode),
        data: draft.toJson(),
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
