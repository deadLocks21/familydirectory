import 'package:dio/dio.dart';
import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/model/enums.dart';
import 'package:family_directory/core/domain/model/household.dart';
import 'package:family_directory/core/domain/services/households.repository.dart';
import 'package:family_directory/infrastructure/http/error_mapper.dart';

class DioHouseholdsRepository implements HouseholdsRepository {
  final Dio _dio;
  const DioHouseholdsRepository(this._dio);

  Map<String, dynamic>? _modeQuery(AdminMode mode) =>
      mode.queryParam == null ? null : {'mode': mode.queryParam};

  @override
  Future<Household> createHousehold(NewHousehold draft, {required AdminMode mode}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/households',
        queryParameters: _modeQuery(mode),
        data: draft.toJson(),
      );
      return Household.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<Household> updateHousehold(String id, NewHousehold draft, {required AdminMode mode}) async {
    try {
      final data = Map<String, dynamic>.from(draft.toJson())..remove('assign_person_id');
      final res = await _dio.patch<Map<String, dynamic>>(
        '/households/$id',
        queryParameters: _modeQuery(mode),
        data: data,
      );
      return Household.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }
}
