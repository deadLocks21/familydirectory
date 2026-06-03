import 'package:family_directory/infrastructure/auth/providers/auth.providers.dart';
import 'package:family_directory/infrastructure/providers/app.providers.dart';
import 'package:family_directory/ui/router/app_router.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  final logger = container.read(loggerProvider);
  _installErrorHandlers(logger);

  // Token Mapbox (--dart-define MAPBOX_TOKEN) — pour les tuiles de la carte.
  final token = container.read(mapboxTokenProvider);
  if (token.isNotEmpty) {
    try {
      mb.MapboxOptions.setAccessToken(token);
    } catch (_) {}
  }

  // Restaure la session (JWT depuis SharedPreferences) avant d'afficher le routeur.
  try {
    await container.read(sessionControllerProvider.notifier).restore();
  } catch (e, s) {
    logger.error('session.restore_failed', error: e, stack: s);
  }

  logger.info('app.started');
  runApp(UncontrolledProviderScope(container: container, child: const MaTribuApp()));
}

void _installErrorHandlers(dynamic logger) {
  final defaultOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    logger.error('flutter.error', error: details.exception, stack: details.stack);
    defaultOnError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logger.error('dart.uncaught', error: error, stack: stack);
    return true;
  };
}

class MaTribuApp extends ConsumerWidget {
  const MaTribuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Ma Tribu',
      debugShowCheckedModeBanner: false,
      theme: AppThemeData.buildLightTheme(),
      darkTheme: AppThemeData.buildDarkTheme(),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
