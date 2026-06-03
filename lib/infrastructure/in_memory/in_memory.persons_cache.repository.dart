import 'package:family_directory/core/domain/model/egocentric_view.dart';
import 'package:family_directory/core/domain/services/persons_cache.repository.dart';

/// Cache en mémoire (mode démo / web où drift n'est pas initialisé).
class InMemoryPersonsCacheRepository implements PersonsCacheRepository {
  EgocentricView? _view;

  @override
  Future<void> replaceView(EgocentricView view) async => _view = view;

  @override
  Future<EgocentricView?> readView() async => _view;

  @override
  Future<void> clear() async => _view = null;
}
