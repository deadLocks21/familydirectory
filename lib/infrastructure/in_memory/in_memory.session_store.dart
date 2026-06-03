import 'package:family_directory/core/domain/model/device.dart';
import 'package:family_directory/core/domain/model/session.dart';
import 'package:family_directory/core/domain/services/session_store.dart';
import 'package:uuid/uuid.dart';

/// SessionStore en mémoire (tests + démo). Ne persiste rien entre lancements.
class InMemorySessionStore implements SessionStore {
  Session? _session;
  Device? _device;

  @override
  Future<Session?> read() async => _session;

  @override
  Future<void> write(Session session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;

  @override
  Future<Device> readOrCreateDevice() async =>
      _device ??= Device(id: const Uuid().v4(), name: 'Démo');
}
