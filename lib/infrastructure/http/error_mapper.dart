import 'package:dio/dio.dart';
import 'package:family_directory/core/domain/exceptions/api.exception.dart';
import 'package:family_directory/core/domain/exceptions/auth.exception.dart';

String? _code(DioException e) {
  final data = e.response?.data;
  if (data is Map) return data['error']?['code'] as String?;
  return null;
}

/// Traduit une erreur Dio en `ApiException` (jamais de `DioException` vers l'UI).
ApiException mapApiError(DioException e) {
  if (e.response == null) return ApiException.offline();
  final code = _code(e) ?? 'internal_error';
  return ApiException(
    code: code,
    status: e.response?.statusCode,
    message: ApiException.messageForCode(code),
  );
}

/// Traduit une erreur Dio d'authentification en `AuthException`.
AuthException mapAuthError(DioException e) {
  final status = e.response?.statusCode;
  final code = _code(e);
  if (e.response == null) return const AuthNetworkException();
  return switch (code) {
    'unknown_phone_number' => const UnknownPhoneNumberException(),
    'invalid_otp' => const InvalidOtpException(),
    'otp_expired' => const OtpExpiredException(),
    'rate_limited' => const RateLimitedException(),
    'device_already_registered' => const DeviceAlreadyRegisteredException(),
    'sms_failed' => const SmsFailedException(),
    _ => switch (status) {
      404 => const UnknownPhoneNumberException(),
      401 => const InvalidOtpException(),
      410 => const OtpExpiredException(),
      429 => const RateLimitedException(),
      _ => const AuthNetworkException(),
    },
  };
}
