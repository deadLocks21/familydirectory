import 'package:dio/dio.dart';
import 'package:familydirectory/core/domain/services/calendar.repository.dart';
import 'package:familydirectory/infrastructure/http/error_mapper.dart';

class DioCalendarRepository implements CalendarRepository {
  final Dio _dio;
  const DioCalendarRepository(this._dio);

  @override
  Future<CalendarFeed> fetchFeed() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/calendar/feed');
      return CalendarFeed.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<CalendarFeed> rotateFeed() async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/calendar/feed/rotate');
      return CalendarFeed.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> emailInstructions(String email) async {
    try {
      await _dio.post<void>('/calendar/feed/email', data: {'email': email});
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }
}
