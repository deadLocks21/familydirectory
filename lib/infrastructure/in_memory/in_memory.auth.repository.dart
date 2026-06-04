import 'package:family_directory/core/domain/exceptions/auth.exception.dart';
import 'package:family_directory/core/domain/model/device.dart';
import 'package:family_directory/core/domain/model/otp_code.dart';
import 'package:family_directory/core/domain/model/phone_number.dart';
import 'package:family_directory/core/domain/model/session.dart';
import 'package:family_directory/core/domain/services/auth.repository.dart';
import 'package:family_directory/infrastructure/in_memory/in_memory_backend.dart';

/// Auth de démo : accepte le numéro de la famille démo et n'importe quel code à
/// 6 chiffres. Renvoie la session de l'ego pré-câblé.
class InMemoryAuthRepository implements AuthRepository {
  final InMemoryBackend _backend;
  InMemoryAuthRepository([InMemoryBackend? backend])
    : _backend = backend ?? InMemoryBackend.instance;

  @override
  Future<DateTime> requestOtp(PhoneNumber phone) async {
    if (phone != PhoneNumber.parse(InMemoryBackend.demoPhone)) {
      throw const UnknownPhoneNumberException();
    }
    return DateTime.now().add(const Duration(minutes: 5));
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
}
