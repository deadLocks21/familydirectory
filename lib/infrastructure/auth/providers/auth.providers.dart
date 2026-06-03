import 'package:dio/dio.dart';
import 'package:family_directory/core/application/dtos/session_state.dart';
import 'package:family_directory/core/application/services/auth.service.dart';
import 'package:family_directory/core/domain/exceptions/auth.exception.dart';
import 'package:family_directory/core/domain/model/otp_code.dart';
import 'package:family_directory/core/domain/model/phone_number.dart';
import 'package:family_directory/core/domain/model/session.dart';
import 'package:family_directory/core/domain/services/auth.repository.dart';
import 'package:family_directory/core/domain/services/session_store.dart';
import 'package:family_directory/infrastructure/api/dio.auth.repository.dart';
import 'package:family_directory/infrastructure/auth/shared_preferences.session_store.dart';
import 'package:family_directory/infrastructure/cache/providers/cache.providers.dart';
import 'package:family_directory/infrastructure/http/auth.interceptor.dart';
import 'package:family_directory/infrastructure/http/version.interceptor.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory.auth.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory.session_store.dart';
import 'package:family_directory/infrastructure/providers/app.providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth.providers.g.dart';

/// Session courante (pour l'intercepteur Dio). Null si non authentifié.
@Riverpod(keepAlive: true)
Session? currentSession(Ref ref) => switch (ref.watch(sessionControllerProvider)) {
  Claiming(:final session) || Authenticated(:final session) => session,
  _ => null,
};

@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ref.watch(apiBaseUrlProvider),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      contentType: 'application/json',
    ),
  );
  dio.interceptors.add(VersionInterceptor(ref.watch(appVersionProvider)));
  dio.interceptors.add(
    AuthInterceptor(
      () => ref.read(currentSessionProvider),
      onUnauthorized: () => ref.read(sessionControllerProvider.notifier).onUnauthorized(),
    ),
  );
  return dio;
}

@Riverpod(keepAlive: true)
SessionStore sessionStore(Ref ref) {
  if (ref.watch(demoModeProvider)) return InMemorySessionStore();
  return SharedPreferencesSessionStore();
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  if (ref.watch(demoModeProvider)) return InMemoryAuthRepository();
  return DioAuthRepository(ref.watch(dioProvider));
}

@Riverpod(keepAlive: true)
AuthService authService(Ref ref) => AuthService(
  ref.watch(authRepositoryProvider),
  ref.watch(sessionStoreProvider),
  ref.watch(personsCacheRepositoryProvider),
);

/// Pilote unique des transitions de session (ARCHITECTURE §8.2).
@Riverpod(keepAlive: true)
class SessionController extends _$SessionController {
  @override
  SessionState build() => const SessionRestoring();

  AuthService get _auth => ref.read(authServiceProvider);

  Future<void> restore() async {
    final session = await _auth.restore();
    state = session == null ? const Anonymous() : Authenticated(session);
  }

  /// Demande un OTP. Renvoie un message d'erreur ou null en cas de succès.
  Future<String?> requestOtp(String rawPhone) async {
    final PhoneNumber phone;
    try {
      phone = PhoneNumber.parse(rawPhone);
    } on AuthException catch (e) {
      return e.message;
    }
    try {
      final expiresAt = await _auth.requestOtp(phone);
      state = OtpRequested(phone: phone, expiresAt: expiresAt);
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  /// Vérifie l'OTP. Renvoie un message d'erreur ou null en cas de succès.
  Future<String?> verifyOtp(String rawCode) async {
    final current = state;
    if (current is! OtpRequested) return 'Demande d’abord un code.';
    final OtpCode code;
    try {
      code = OtpCode.parse(rawCode);
    } on AuthException catch (e) {
      return e.message;
    }
    try {
      final session = await _auth.verifyOtp(current.phone, code);
      state = session.person.claimed ? Authenticated(session) : Claiming(session);
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  Future<String?> confirmClaim() async {
    final current = state;
    if (current is! Claiming) return null;
    try {
      final session = await _auth.confirmClaim(current.session);
      state = Authenticated(session);
      return null;
    } catch (_) {
      return 'Impossible de confirmer. Réessaie.';
    }
  }

  void backToPhone() => state = const Anonymous();

  Future<void> logout() async {
    final current = state;
    final session = switch (current) {
      Authenticated(:final session) => session,
      Claiming(:final session) => session,
      _ => null,
    };
    if (session != null) await _auth.logout(session);
    state = const Anonymous();
  }

  /// Appelé par l'intercepteur quand le JWT/device est invalidé côté serveur.
  void onUnauthorized() {
    ref.read(sessionStoreProvider).clear();
    state = const Anonymous();
  }
}
