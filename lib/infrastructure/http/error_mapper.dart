import 'package:dio/dio.dart';
import 'package:familydirectory/core/domain/exceptions/api.exception.dart';
import 'package:familydirectory/core/domain/exceptions/auth.exception.dart';
import 'package:familydirectory/core/domain/model/otp_challenge.dart';

String? _code(DioException e) {
  final data = e.response?.data;
  if (data is Map) return data['error']?['code'] as String?;
  return null;
}

/// `retry_after` (secondes) porté par un 429 daté, à défaut l'en-tête standard.
Duration _retryAfter(DioException e) {
  final data = e.response?.data;
  final error = data is Map ? data['error'] : null;
  final body = error is Map ? error['retry_after'] : null;
  final header = e.response?.headers.value('retry-after');
  final seconds = switch (body) {
    final num n => n.round(),
    _ => int.tryParse(header ?? ''),
  };
  return Duration(seconds: seconds ?? OtpChallenge.defaultResendAfter.inSeconds);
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
    'resend_too_soon' => ResendTooSoonException(_retryAfter(e)),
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
