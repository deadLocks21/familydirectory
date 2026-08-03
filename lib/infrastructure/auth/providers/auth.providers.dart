import 'package:dio/dio.dart';
import 'package:familydirectory/core/application/dtos/otp_request_outcome.dart';
import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/application/services/auth.service.dart';
import 'package:familydirectory/core/domain/exceptions/auth.exception.dart';
import 'package:familydirectory/core/domain/model/otp_challenge.dart';
import 'package:familydirectory/core/domain/model/otp_code.dart';
import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/model/session.dart';
import 'package:familydirectory/core/domain/services/auth.repository.dart';
import 'package:familydirectory/core/domain/services/session_store.dart';
import 'package:familydirectory/infrastructure/api/dio.auth.repository.dart';
import 'package:familydirectory/infrastructure/auth/providers/impersonation.providers.dart';
import 'package:familydirectory/infrastructure/auth/shared_preferences.session_store.dart';
import 'package:familydirectory/infrastructure/cache/providers/cache.providers.dart';
import 'package:familydirectory/infrastructure/http/auth.interceptor.dart';
import 'package:familydirectory/infrastructure/http/impersonation.interceptor.dart';
import 'package:familydirectory/infrastructure/http/version.interceptor.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.auth.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.session_store.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth.providers.g.dart';

/// Session **réelle** : celle obtenue par OTP, la seule persistée.
@Riverpod(keepAlive: true)
Session? realSession(Ref ref) => switch (ref.watch(sessionControllerProvider)) {
  Claiming(:final session) || Authenticated(:final session) => session,
  _ => null,
};

/// Session courante (pour l'intercepteur Dio). Null si non authentifié.
///
/// L'observation prend le pas sur la session réelle : c'est LE point de bascule
/// de toute l'app. Aucun dépôt, aucun écran n'a à connaître l'observation — ils
/// parlent tous au serveur avec le jeton servi ici, et reçoivent la vue de la
/// personne observée (BRIEF §10.4).
@Riverpod(keepAlive: true)
Session? currentSession(Ref ref) =>
    ref.watch(impersonationProvider) ?? ref.watch(realSessionProvider);

/// La personne dont on regarde l'app : la personne observée, ou soi-même.
/// C'est ce que les écrans doivent afficher comme « moi ».
@Riverpod(keepAlive: true)
SelfPerson? viewerPerson(Ref ref) => ref.watch(currentSessionProvider)?.person;

/// Une observation est-elle en cours ? (Raccourci de lecture pour l'UI.)
@Riverpod(keepAlive: true)
bool isImpersonating(Ref ref) => ref.watch(impersonationProvider) != null;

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
  // Avant l'auth : inutile de signer une requête qu'on va refuser.
  dio.interceptors.add(
    ImpersonationInterceptor(() => ref.read(isImpersonatingProvider)),
  );
  dio.interceptors.add(
    AuthInterceptor(
      () => ref.read(currentSessionProvider),
      onUnauthorized: () {
        // Un 401 pendant une observation, c'est le jeton court qui a expiré —
        // pas la session réelle. On retombe sur soi-même au lieu de déconnecter.
        if (ref.read(isImpersonatingProvider)) {
          ref.read(impersonationProvider.notifier).end();
          return;
        }
        ref.read(sessionControllerProvider.notifier).onUnauthorized();
      },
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
    // Le numéro de démonstration bascule toute l'app en mémoire, même dans un
    // build branché sur l'API : c'est le compte que reçoivent les relecteurs
    // Apple et Google (BRIEF §12). Avant l'appel, puisque c'est cette bascule
    // qui choisit le dépôt — et le SMS — qui vont le servir.
    if (phone == PhoneNumber.parse(ref.read(demoPhoneProvider))) {
      ref.read(demoModeProvider.notifier).enable();
    }
    try {
      state = _otpRequested(phone, await _auth.requestOtp(phone));
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  /// Redemande un code pour le numéro en cours (BRIEF §6.1). C'est le même appel
  /// que la première demande : le serveur consomme le code précédent, et c'est lui
  /// qui arbitre le délai. Renvoie un message d'erreur ou null.
  Future<String?> resendOtp() async {
    final current = state;
    if (current is! OtpRequested) return 'Demande d’abord un code.';
    try {
      state = _otpRequested(current.phone, await _auth.requestOtp(current.phone));
      return null;
    } on ResendTooSoonException catch (e) {
      // Trop tôt : le serveur fait foi sur ce qu'il reste à attendre. On recale le
      // décompte de l'écran dessus plutôt que de tenir le nôtre pour vrai.
      state = OtpRequested(
        phone: current.phone,
        expiresAt: current.expiresAt,
        resendAvailableAt: DateTime.now().add(e.retryAfter),
      );
      return e.message;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  OtpRequested _otpRequested(PhoneNumber phone, OtpChallenge challenge) => OtpRequested(
    phone: phone,
    expiresAt: challenge.expiresAt,
    resendAvailableAt: challenge.resendAvailableAt(),
  );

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

  void backToPhone() {
    state = const Anonymous();
    // Revenir à l'écran de connexion, c'est revenir au vrai backend : sinon un
    // numéro de démo tapé par erreur enfermerait la personne dans la famille
    // fictive, où son propre numéro serait « inconnu ».
    _leaveDemoMode();
  }

  Future<void> logout() async {
    // Une observation en cours tombe d'abord : sinon la requête de déconnexion
    // partirait avec le jeton emprunté, et serait refusée (lecture seule).
    ref.read(impersonationProvider.notifier).end();
    final current = state;
    final session = switch (current) {
      Authenticated(:final session) => session,
      Claiming(:final session) => session,
      _ => null,
    };
    if (session != null) await _auth.logout(session);
    state = const Anonymous();
    // La démo meurt avec la session : le suivant qui se connecte retrouve le
    // vrai backend. Après coup seulement — la couper avant, ce serait envoyer
    // la déconnexion chez Dio avec un jeton de démo.
    _leaveDemoMode();
  }

  /// Rend l'app au backend prévu par la compilation. Sans effet sur un build démo.
  void _leaveDemoMode() => ref.read(demoModeProvider.notifier).reset();

  /// Numéro (identité de connexion) de la personne connectée, ou null.
  PhoneNumber? _currentSelfPhone() {
    final self = switch (state) {
      Authenticated(:final session) || Claiming(:final session) => session.person,
      _ => null,
    };
    final raw = self?.phoneNumber;
    if (raw == null) return null;
    try {
      return PhoneNumber.parse(raw);
    } on AuthException {
      return null;
    }
  }

  /// Demande (ou redemande) un code de suppression de compte, au numéro de la
  /// personne connectée. Renvoie l'erreur éventuelle et l'échéance du renvoi.
  Future<OtpRequestOutcome> requestAccountDeletionOtp() async {
    final phone = _currentSelfPhone();
    if (phone == null) {
      return const OtpRequestOutcome(error: 'Aucun numéro associé à ton compte.');
    }
    try {
      final challenge = await _auth.requestAccountDeletionOtp(phone);
      return OtpRequestOutcome(resendAvailableAt: challenge.resendAvailableAt());
    } on ResendTooSoonException catch (e) {
      return OtpRequestOutcome(
        error: e.message,
        resendAvailableAt: DateTime.now().add(e.retryAfter),
      );
    } on AuthException catch (e) {
      return OtpRequestOutcome(error: e.message);
    }
  }

  /// Confirme la suppression : retire le compte côté serveur (le numéro, en
  /// gardant la fiche) puis déconnecte → retour à l'accueil. Message d'erreur, ou null.
  Future<String?> confirmAccountDeletion(String rawCode) async {
    final phone = _currentSelfPhone();
    if (phone == null) return 'Aucun numéro associé à ton compte.';
    final OtpCode code;
    try {
      code = OtpCode.parse(rawCode);
    } on AuthException catch (e) {
      return e.message;
    }
    try {
      await _auth.deleteAccount(phone, code);
      state = const Anonymous();
      _leaveDemoMode();
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  /// Appelé par l'intercepteur quand le JWT/device est invalidé côté serveur.
  void onUnauthorized() {
    ref.read(impersonationProvider.notifier).end();
    ref.read(sessionStoreProvider).clear();
    state = const Anonymous();
  }
}
