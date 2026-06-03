/// État en ligne / hors-ligne (BRIEF §9.3, modèle motorz).
abstract interface class ConnectivityService {
  bool get isOnline;
  Stream<bool> watch(); // émet l'état courant immédiatement, puis à chaque changement
}
