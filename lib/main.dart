import 'package:familydirectory/core/application/services/logger_application.service.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/device/providers/device_identity.service_provider.dart';
import 'package:familydirectory/infrastructure/logger/providers/logger_providers.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/impersonation_banner.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  final logger = container.read(loggerProvider);
  _installErrorHandlers(logger);

  // Résout l'id d'appareil persisté et l'estampille sur le contexte de log,
  // pour que chaque ligne de cette installation porte le même `device.id`.
  try {
    final deviceId =
        await container.read(deviceIdentityServiceProvider).getDeviceId();
    container.read(logContextProvider).deviceId = deviceId;
  } catch (_) {
    // getDeviceId se dégrade déjà gracieusement ; on ignore ici aussi.
  }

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

void _installErrorHandlers(LoggerApplicationService logger) {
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

class MaTribuApp extends ConsumerStatefulWidget {
  const MaTribuApp({super.key});

  @override
  ConsumerState<MaTribuApp> createState() => _MaTribuAppState();
}

class _MaTribuAppState extends ConsumerState<MaTribuApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final logger = ref.read(loggerProvider);
    switch (state) {
      case AppLifecycleState.resumed:
        logger.info('app.resumed');
      case AppLifecycleState.paused:
        // Vide le tampon Signoz avant que l'OS ne suspende le processus.
        logger.info('app.paused');
        logger.flush();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Ma Tribu',
      debugShowCheckedModeBanner: false,
      theme: AppThemeData.buildLightTheme(),
      darkTheme: AppThemeData.buildDarkTheme(),
      routerConfig: ref.watch(appRouterProvider),
      // Au-dessus du routeur, donc au-dessus de TOUS les écrans : une
      // observation ne doit pas pouvoir se faire oublier en changeant de page.
      builder: (context, child) => Column(
        children: [
          const ImpersonationBanner(),
          Expanded(child: child ?? const SizedBox.shrink()),
        ],
      ),
    );
  }
}
