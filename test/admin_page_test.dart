import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/admin/admin.page.dart';
import 'package:familydirectory/ui/pages/settings/settings.page.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ouvre une page avec une session démo authentifiée (le super admin « Tim »).
Future<ProviderContainer> _pumpAuthenticated(WidgetTester tester, Widget page) async {
  final container = ProviderContainer(
    overrides: [
      connectivityServiceProvider.overrideWithValue(const AlwaysOnlineConnectivityService()),
    ],
  );
  addTearDown(container.dispose);

  final ctrl = container.read(sessionControllerProvider.notifier);
  await ctrl.requestOtp(InMemoryBackend.demoPhone);
  await ctrl.verifyOtp('000000');
  expect(container.read(sessionControllerProvider), isA<Authenticated>());

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppThemeData.buildLightTheme(), home: page),
    ),
  );
  // `pump()` plutôt que `pumpAndSettle` : le thème google_fonts anime sans fin.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  return container;
}

void main() {
  setUp(() => InMemoryBackend.instance.reset());

  testWidgets('l’écran liste toute la tribu et permet de la filtrer', (tester) async {
    await _pumpAuthenticated(tester, const AdminPage());

    expect(find.text('Administration'), findsOneWidget);
    expect(find.textContaining('Claire'), findsOneWidget);

    // La recherche va chercher jusqu'au grand-père défunt, que la liste ne
    // montrait pas encore (il est plus bas que le premier écran).
    await tester.enterText(find.byType(TextField).first, 'robert');
    await tester.pump();
    expect(find.textContaining('Robert'), findsOneWidget);
    expect(find.textContaining('Claire'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'claire');
    await tester.pump();
    expect(find.textContaining('Claire'), findsOneWidget);
    expect(find.textContaining('Robert'), findsNothing);
  });

  testWidgets('le super admin peut créer une fiche sans ancre', (tester) async {
    await _pumpAuthenticated(tester, const AdminPage());
    expect(find.text('Nouvelle fiche'), findsOneWidget);
  });

  testWidgets('en mode « normal », l’écran prévient que la portée est bornée', (tester) async {
    final container = await _pumpAuthenticated(tester, const AdminPage());

    // Par défaut le super admin prévisualise l'expérience bornée.
    expect(container.read(adminModeControllerProvider), AdminMode.normal);
    expect(find.textContaining('Mode « admin normal »'), findsOneWidget);

    container.read(adminModeControllerProvider.notifier).toggle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('Mode « admin normal »'), findsNothing);
  });

  testWidgets('le bandeau de portée se masque', (tester) async {
    await _pumpAuthenticated(tester, const AdminPage());

    expect(find.textContaining('Mode « admin normal »'), findsOneWidget);

    await tester.tap(find.byTooltip('Masquer ce rappel'));
    await tester.pump();

    expect(find.textContaining('Mode « admin normal »'), findsNothing);
    // Masqué veut dire masqué : pas de pastille de rappel dans l'en-tête.
    expect(find.byIcon(Icons.info_outline), findsNothing);
  });

  testWidgets('le renvoi du bandeau survit à la navigation', (tester) async {
    final container = await _pumpAuthenticated(tester, const AdminPage());
    await tester.tap(find.byTooltip('Masquer ce rappel'));
    await tester.pump();

    // On quitte l'écran et on y revient : le bandeau ne doit pas resurgir.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppThemeData.buildLightTheme(),
          home: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppThemeData.buildLightTheme(),
          home: const AdminPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('Mode « admin normal »'), findsNothing);
  });

  testWidgets('les actions par personne s’ouvrent depuis la liste', (tester) async {
    await _pumpAuthenticated(tester, const AdminPage());

    await tester.tap(find.textContaining('Claire').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Liens de parenté'), findsOneWidget);
    expect(find.text('Fusionner un doublon'), findsOneWidget);
    expect(find.text('Rôle'), findsOneWidget);
    expect(find.text('Supprimer la fiche'), findsOneWidget);
  });

  testWidgets('Réglages mène à l’Administration et aux gestes de vie courante', (tester) async {
    await _pumpAuthenticated(tester, const SettingsPage());

    expect(find.text('Administration'), findsOneWidget);
    expect(find.text('Ma situation'), findsOneWidget);
  });
}
