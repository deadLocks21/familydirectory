import 'package:family_directory/core/domain/model/egocentric_view.dart';

/// Cache local de lecture (drift) : stocke la dernière vue égocentrée filtrée
/// pour un démarrage et une consultation hors-ligne (BRIEF §9.3).
abstract interface class PersonsCacheRepository {
  Future<void> replaceView(EgocentricView view);
  Future<EgocentricView?> readView();
  Future<void> clear();
}
