import 'dart:convert';

import 'package:family_directory/core/domain/model/device.dart';
import 'package:family_directory/core/domain/model/self_person.dart';
import 'package:family_directory/core/domain/model/session.dart';
import 'package:family_directory/core/domain/services/session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Stockage du JWT + device via SharedPreferences (ARCHITECTURE §6.3).
class SharedPreferencesSessionStore implements SessionStore {
  static const _kSession = 'tribu.session';
  static const _kDeviceId = 'tribu.device_id';
  static const _kDeviceName = 'tribu.device_name';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<Session?> read() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kSession);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return Session(
        jwt: json['jwt'] as String,
        device: Device(
          id: json['device_id'] as String,
          name: json['device_name'] as String?,
        ),
        person: SelfPerson.fromJson(json['person'] as Map<String, dynamic>),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(Session session) async {
    final prefs = await _prefs;
    await prefs.setString(
      _kSession,
      jsonEncode({
        'jwt': session.jwt,
        'device_id': session.device.id,
        'device_name': session.device.name,
        'person': session.person.toJson(),
      }),
    );
  }

  @override
  Future<void> clear() async {
    final prefs = await _prefs;
    await prefs.remove(_kSession); // on garde le device id
  }

  @override
  Future<Device> readOrCreateDevice() async {
    final prefs = await _prefs;
    final existing = prefs.getString(_kDeviceId);
    if (existing != null) {
      return Device(id: existing, name: prefs.getString(_kDeviceName));
    }
    final created = const Uuid().v4();
    await prefs.setString(_kDeviceId, created);
    return Device(id: created);
  }
}
