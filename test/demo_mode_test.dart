// Le numéro de démonstration bascule un build branché sur l'API en
// tout-en-mémoire : c'est le compte que reçoivent les relecteurs Apple et
// Google (BRIEF §12), et la seule façon de leur montrer une app prévisible
// alors que la connexion passe par un SMS qu'ils ne recevront jamais.

import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/infrastructure/api/dio.auth.repository.dart';
import 'package:familydirectory/infrastructure/api/dio.persons.repository.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.auth.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.persons.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.session_store.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/auth/phone_entry.page.dart';
import 'package:familydirectory/ui/pages/directory/directory.page.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un conteneur qui se croit compilé avec `API_BASE_URL` : le cas des builds
/// publiés sur les stores, seul cas où la bascule a quelque chose à faire.
ProviderContainer _connected() {
  final container = ProviderContainer(
    overrides: [
      compiledDemoModeProvider.overrideWithValue(false),
      connectivityServiceProvider.overrideWithValue(
        const AlwaysOnlineConnectivityService(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  setUp(() => InMemoryBackend.instance.reset());

  test('un build branché sur l’API parle à l’API', () {
    final container = _connected();

    expect(container.read(demoModeProvider), isFalse);
    expect(container.read(authRepositoryProvider), isA<DioAuthRepository>());
    expect(container.read(personsRepositoryProvider), isA<DioPersonsRepository>());
  });

  test('le numéro de démonstration bascule toute l’app en mémoire', () async {
    final container = _connected();
    final ctrl = container.read(sessionControllerProvider.notifier);

    expect(await ctrl.requestOtp(InMemoryBackend.demoPhone), isNull);

    expect(container.read(demoModeProvider), isTrue);
    expect(container.read(sessionControllerProvider), isA<OtpRequested>());
    // Toute la chaîne suit, pas seulement l'auth : aucune requête ne partira.
    expect(container.read(authRepositoryProvider), isA<InMemoryAuthRepository>());
    expect(
      container.read(personsRepositoryProvider),
      isA<InMemoryPersonsRepository>(),
    );
    // Session non persistée : la démo ne survit pas au redémarrage.
    expect(container.read(sessionStoreProvider), isA<InMemorySessionStore>());

    expect(await ctrl.verifyOtp('000000'), isNull);
    expect(container.read(sessionControllerProvider), isA<Authenticated>());
    expect(container.read(viewerPersonProvider)?.phoneNumber, InMemoryBackend.demoPhone);
  });

  test('le format international ouvre la même porte', () async {
    final container = _connected();

    expect(await container.read(sessionControllerProvider.notifier).requestOtp('+33 6 39 98 00 00'), isNull);
    expect(container.read(demoModeProvider), isTrue);
  });

  test('le retour à l’écran de connexion défait la bascule', () async {
    // Le numéro tapé par erreur ne doit pas enfermer dans la démo : le vrai
    // numéro y serait « inconnu » jusqu'au redémarrage.
    final container = _connected();
    final ctrl = container.read(sessionControllerProvider.notifier);
    await ctrl.requestOtp(InMemoryBackend.demoPhone);

    ctrl.backToPhone();

    expect(container.read(demoModeProvider), isFalse);
    expect(container.read(authRepositoryProvider), isA<DioAuthRepository>());
  });

  test('la déconnexion rend l’app au vrai backend', () async {
    final container = _connected();
    final ctrl = container.read(sessionControllerProvider.notifier);
    await ctrl.requestOtp(InMemoryBackend.demoPhone);
    await ctrl.verifyOtp('000000');

    await ctrl.logout();

    expect(container.read(demoModeProvider), isFalse);
    expect(container.read(sessionControllerProvider), isA<Anonymous>());
    expect(container.read(authRepositoryProvider), isA<DioAuthRepository>());
  });

  testWidgets('bout en bout : le relecteur saisit le numéro et voit la tribu', (
    tester,
  ) async {
    final container = _connected();
    Future<void> pump(Widget page) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppThemeData.buildLightTheme(),
            home: Scaffold(body: page),
          ),
        ),
      );
      // `pump()` plutôt que `pumpAndSettle` : le thème google_fonts anime sans fin.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
    }

    await pump(const PhoneEntryPage());
    await tester.enterText(find.byType(TextField), InMemoryBackend.demoPhone);
    await tester.tap(find.text('Recevoir un code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(container.read(sessionControllerProvider), isA<OtpRequested>());
    await container.read(sessionControllerProvider.notifier).verifyOtp('000000');

    // La vue égocentrée est servie par le jumeau : ni API, ni cache drift.
    final view = await container.read(egocentricViewProvider.future);
    expect(view.persons, isNotEmpty);

    await pump(const DirectoryPage());
    expect(find.text('Chez Tim & Sophie'), findsOneWidget);
    expect(find.text('Aucun résultat.'), findsNothing);
  });

  test('la suppression du compte de démo rend aussi l’app au vrai backend', () async {
    final container = _connected();
    final ctrl = container.read(sessionControllerProvider.notifier);
    await ctrl.requestOtp(InMemoryBackend.demoPhone);
    await ctrl.verifyOtp('000000');

    expect((await ctrl.requestAccountDeletionOtp()).ok, isTrue);
    expect(await ctrl.confirmAccountDeletion('000000'), isNull);

    expect(container.read(sessionControllerProvider), isA<Anonymous>());
    expect(container.read(demoModeProvider), isFalse);
  });
}
