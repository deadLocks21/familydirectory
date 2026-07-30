import 'package:dio/dio.dart';
import 'package:familydirectory/core/domain/model/egocentric_view.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/services/links.repository.dart';
import 'package:familydirectory/infrastructure/http/error_mapper.dart';

class DioLinksRepository implements LinksRepository {
  final Dio _dio;
  const DioLinksRepository(this._dio);

  Map<String, dynamic>? _modeQuery(AdminMode mode) =>
      mode.queryParam == null ? null : {'mode': mode.queryParam};

  @override
  Future<void> linkParentChild({
    required String parentId,
    required String childId,
    ParentKind kind = ParentKind.biological,
    required AdminMode mode,
  }) async {
    try {
      await _dio.post<void>(
        '/links/parent-child',
        queryParameters: _modeQuery(mode),
        data: {'parent_id': parentId, 'child_id': childId, 'kind': kind.wire},
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> updateParentChild(
    String id,
    ParentKind kind, {
    required AdminMode mode,
  }) async {
    try {
      await _dio.patch<void>(
        '/links/parent-child/$id',
        queryParameters: _modeQuery(mode),
        data: {'kind': kind.wire},
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> linkUnion({
    required String personAId,
    required String personBId,
    required UnionStatus status,
    required AdminMode mode,
  }) async {
    try {
      await _dio.post<void>(
        '/links/union',
        queryParameters: _modeQuery(mode),
        data: {
          'person_a_id': personAId,
          'person_b_id': personBId,
          'status': status.wire,
        },
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> updateUnion(
    String id,
    UnionPatch patch, {
    required AdminMode mode,
  }) async {
    try {
      await _dio.patch<void>(
        '/links/union/$id',
        queryParameters: _modeQuery(mode),
        data: patch.toJson(),
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> deleteParentChild(String id, {required AdminMode mode}) async {
    try {
      await _dio.delete<void>(
        '/links/parent-child/$id',
        queryParameters: _modeQuery(mode),
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> deleteUnion(String id, {required AdminMode mode}) async {
    try {
      await _dio.delete<void>(
        '/links/union/$id',
        queryParameters: _modeQuery(mode),
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }
}
