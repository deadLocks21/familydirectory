import 'package:dio/dio.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/impersonation.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/services/admin.repository.dart';
import 'package:familydirectory/infrastructure/http/error_mapper.dart';

class DioAdminRepository implements AdminRepository {
  final Dio _dio;
  const DioAdminRepository(this._dio);

  Map<String, dynamic>? _modeQuery(AdminMode mode) =>
      mode.queryParam == null ? null : {'mode': mode.queryParam};

  @override
  Future<List<SelfPerson>> fetchPersons({required AdminMode mode}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/admin/persons',
        queryParameters: _modeQuery(mode),
      );
      final rows = (res.data!['persons'] as List<dynamic>?) ?? const [];
      return rows.map((e) => SelfPerson.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> merge({
    required String sourceId,
    required String targetId,
    required AdminMode mode,
  }) async {
    try {
      await _dio.post<void>(
        '/admin/merge',
        queryParameters: _modeQuery(mode),
        data: {'source_id': sourceId, 'target_id': targetId},
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<SelfPerson> transfer({
    required String personId,
    required String toPersonId,
    required AdminMode mode,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/admin/persons/$personId/transfer',
        queryParameters: _modeQuery(mode),
        data: {'to_person_id': toPersonId},
      );
      return SelfPerson.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<SelfPerson> setRole({
    required String personId,
    required Role role,
    required AdminMode mode,
  }) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/admin/persons/$personId/role',
        queryParameters: _modeQuery(mode),
        data: {'role': role.wire},
      );
      return SelfPerson.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<ImpersonationGrant> impersonate({required String personId}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/admin/impersonate',
        data: {'person_id': personId},
      );
      return ImpersonationGrant.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<List<CandidateFamily>> fetchImpersonationCandidates() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/admin/impersonation/candidates');
      final rows = (res.data!['families'] as List<dynamic>?) ?? const [];
      return rows.map((e) => CandidateFamily.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }
}
