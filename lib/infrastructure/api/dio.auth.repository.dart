import 'package:dio/dio.dart';
import 'package:familydirectory/core/domain/model/device.dart';
import 'package:familydirectory/core/domain/model/otp_challenge.dart';
import 'package:familydirectory/core/domain/model/otp_code.dart';
import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/model/session.dart';
import 'package:familydirectory/core/domain/services/auth.repository.dart';
import 'package:familydirectory/infrastructure/http/error_mapper.dart';

class DioAuthRepository implements AuthRepository {
  final Dio _dio;
  const DioAuthRepository(this._dio);

  @override
  Future<OtpChallenge> requestOtp(PhoneNumber phone) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/request-otp',
        data: {'phone_number': phone.e164},
      );
      return OtpChallenge.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code, Device device) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/verify-otp',
        data: {
          'phone_number': phone.e164,
          'code': code.value,
          'device_id': device.id,
          if (device.name != null) 'device_name': device.name,
        },
      );
      final data = res.data!;
      final deviceJson = data['device'] as Map<String, dynamic>;
      return Session(
        jwt: data['jwt'] as String,
        device: Device(id: deviceJson['id'] as String, name: deviceJson['name'] as String?),
        person: SelfPerson.fromJson(data['person'] as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<Session> confirmClaim(Session session) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/me/claim');
      return session.copyWith(person: SelfPerson.fromJson(res.data!));
    } on DioException catch (e) {
      throw mapApiError(e);
    }
  }

  @override
  Future<void> logout(Session session) async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException catch (_) {
      // Logout best-effort : on efface localement quoi qu'il arrive.
    }
  }

  @override
  Future<OtpChallenge> requestAccountDeletionOtp(PhoneNumber phone) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/account/delete/request-otp',
        data: {'phone_number': phone.e164},
      );
      return OtpChallenge.fromJson(res.data!);
    } on DioException catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> confirmAccountDeletion(PhoneNumber phone, OtpCode code) async {
    try {
      await _dio.post<void>(
        '/account/delete/confirm',
        data: {'phone_number': phone.e164, 'code': code.value},
      );
    } on DioException catch (e) {
      throw mapAuthError(e);
    }
  }
}
