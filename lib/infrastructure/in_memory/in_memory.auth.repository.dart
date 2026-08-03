import 'package:familydirectory/core/domain/exceptions/auth.exception.dart';
import 'package:familydirectory/core/domain/model/device.dart';
import 'package:familydirectory/core/domain/model/otp_challenge.dart';
import 'package:familydirectory/core/domain/model/otp_code.dart';
import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/session.dart';
import 'package:familydirectory/core/domain/services/auth.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';

/// Auth de démo : accepte le numéro de la famille démo et n'importe quel code à
/// 6 chiffres. Renvoie la session de l'ego pré-câblé.
class InMemoryAuthRepository implements AuthRepository {
  final InMemoryBackend _backend;
  InMemoryAuthRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<OtpChallenge> requestOtp(PhoneNumber phone) async {
    if (phone != PhoneNumber.parse(InMemoryBackend.demoPhone)) {
      throw const UnknownPhoneNumberException();
    }
    return _challenge();
  }

  @override
  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code, Device device) async {
    if (phone != PhoneNumber.parse(InMemoryBackend.demoPhone)) {
      throw const UnknownPhoneNumberException();
    }
    return Session(jwt: 'demo-jwt', device: device, person: _backend.me);
  }

  @override
  Future<Session> confirmClaim(Session session) async => session;

  @override
  Future<void> logout(Session session) async {}

  @override
  Future<OtpChallenge> requestAccountDeletionOtp(PhoneNumber phone) async {
    if (phone != PhoneNumber.parse(InMemoryBackend.demoPhone)) {
      throw const UnknownPhoneNumberException();
    }
    return _challenge();
  }

  /// Le même délai de renvoi qu'en production : le relecteur du store doit voir
  /// le décompte. Annoncé sans être imposé — la démo n'envoie aucun SMS, donc
  /// rien à protéger, et un renvoi anticipé ne casse rien.
  OtpChallenge _challenge() => OtpChallenge(
    expiresAt: DateTime.now().add(const Duration(minutes: 5)),
    resendAfter: OtpChallenge.defaultResendAfter,
  );

  @override
  Future<void> confirmAccountDeletion(PhoneNumber phone, OtpCode code) async {
    if (phone != PhoneNumber.parse(InMemoryBackend.demoPhone)) {
      throw const UnknownPhoneNumberException();
    }
    // Démo : tout code à 6 chiffres est accepté (comme verifyOtp).
  }
}
