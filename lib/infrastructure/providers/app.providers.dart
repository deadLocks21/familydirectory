import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app.providers.g.dart';

/// Mode démo : actif quand aucune `API_BASE_URL` n'est fournie (--dart-define).
/// Sélectionne les jumeaux `InMemory*` plutôt que Dio.
@Riverpod(keepAlive: true)
bool demoMode(Ref ref) => const String.fromEnvironment('API_BASE_URL').isEmpty;

@Riverpod(keepAlive: true)
String apiBaseUrl(Ref ref) =>
    const String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:3000');

@Riverpod(keepAlive: true)
String mapboxToken(Ref ref) => const String.fromEnvironment('MAPBOX_TOKEN');

@Riverpod(keepAlive: true)
MapboxGeocodingService mapboxGeocoding(Ref ref) =>
    MapboxGeocodingService(ref.watch(mapboxTokenProvider));

@Riverpod(keepAlive: true)
String appVersion(Ref ref) =>
    const String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

/// Mode du super admin (normal ↔ super), piloté depuis Réglages (BRIEF §8.4).
@Riverpod(keepAlive: true)
class AdminModeController extends _$AdminModeController {
  @override
  AdminMode build() => AdminMode.normal;

  void toggle() =>
      state = state == AdminMode.normal ? AdminMode.superView : AdminMode.normal;
}

/// Le bandeau qui rappelle au super admin que sa portée est bornée.
///
/// `keepAlive` pour que le renvoi survive à la navigation : le rouvrir à chaque
/// retour sur l'écran serait le vrai défaut. Il repart en revanche au
/// redémarrage de l'app — le rappel reste utile une fois par session, puisqu'il
/// explique les refus d'action hors voisinage.
@Riverpod(keepAlive: true)
class AdminBannerDismissed extends _$AdminBannerDismissed {
  @override
  bool build() => false;

  void dismiss() => state = true;
}
