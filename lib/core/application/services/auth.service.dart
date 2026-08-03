import 'package:familydirectory/core/domain/model/device.dart';
import 'package:familydirectory/core/domain/model/otp_challenge.dart';
import 'package:familydirectory/core/domain/model/otp_code.dart';
import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/session.dart';
import 'package:familydirectory/core/domain/services/auth.repository.dart';
import 'package:familydirectory/core/domain/services/persons_cache.repository.dart';
import 'package:familydirectory/core/domain/services/session_store.dart';

/// Orchestration de l'authentification (ARCHITECTURE §5, §8). Le `SessionController`
/// (infrastructure) appelle ce service ; il ne touche jamais directement le repo.
class AuthService {
  final AuthRepository _auth;
  final SessionStore _store;
  final PersonsCacheRepository _cache;

  const AuthService(this._auth, this._store, this._cache);

  Future<Session?> restore() => _store.read();

  Future<OtpChallenge> requestOtp(PhoneNumber phone) => _auth.requestOtp(phone);

  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code) async {
    final device = await _store.readOrCreateDevice();
    final session = await _auth.verifyOtp(phone, code, device);
    await _store.write(session);
    return session;
  }

  Future<Session> confirmClaim(Session session) async {
    final claimed = await _auth.confirmClaim(session);
    await _store.write(claimed);
    return claimed;
  }

  Future<void> logout(Session session) async {
    try {
      await _auth.logout(session);
    } finally {
      await _store.clear();
      await _cache.clear();
    }
  }

  Future<Device> currentDevice() => _store.readOrCreateDevice();

  Future<OtpChallenge> requestAccountDeletionOtp(PhoneNumber phone) =>
      _auth.requestAccountDeletionOtp(phone);

  /// Supprime le compte côté serveur (retire le numéro, garde la fiche), puis
  /// efface session et cache locaux — le device est déjà supprimé côté serveur.
  Future<void> deleteAccount(PhoneNumber phone, OtpCode code) async {
    await _auth.confirmAccountDeletion(phone, code);
    await _store.clear();
    await _cache.clear();
  }
}
