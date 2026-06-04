import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/services/logger.service.dart';
import 'package:familydirectory/infrastructure/geocoding/mapbox_geocoding.service.dart';
import 'package:familydirectory/infrastructure/logger/console_logger.service.dart';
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

@Riverpod(keepAlive: true)
LoggerService logger(Ref ref) => const ConsoleLoggerService();

/// Mode du super admin (normal ↔ super), piloté depuis Réglages (BRIEF §8.4).
@Riverpod(keepAlive: true)
class AdminModeController extends _$AdminModeController {
  @override
  AdminMode build() => AdminMode.normal;

  void toggle() =>
      state = state == AdminMode.normal ? AdminMode.superView : AdminMode.normal;
}
