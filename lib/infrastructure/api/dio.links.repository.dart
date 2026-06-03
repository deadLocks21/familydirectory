import 'package:dio/dio.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/services/links.repository.dart';
import 'package:family_directory/infrastructure/http/error_mapper.dart';

class DioLinksRepository implements LinksRepository {
  final Dio _dio;
  const DioLinksRepository(this._dio);

  Map<String, dynamic>? _modeQuery(AdminMode mode) =>
      mode.queryParam == null ? null : {'mode': mode.queryParam};

  @override
  Future<void> linkParentChild({
    required String parentId,
    required String childId,
    required AdminMode mode,
  }) async {
    try {
      await _dio.post<void>(
        '/links/parent-child',
        queryParameters: _modeQuery(mode),
        data: {'parent_id': parentId, 'child_id': childId},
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
        data: {'person_a_id': personAId, 'person_b_id': personBId, 'status': status.wire},
      );
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }
}
