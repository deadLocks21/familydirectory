import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/application/services/auth.service.dart';
import 'package:familydirectory/core/domain/exceptions/auth.exception.dart';
import 'package:familydirectory/core/domain/model/otp_code.dart';
import 'package:familydirectory/core/domain/model/phone_number.dart';
import 'package:familydirectory/core/domain/model/session.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.auth.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.persons_cache.repository.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory.session_store.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:familydirectory/ui/pages/settings/delete_account.page.dart';
import 'package:familydirectory/ui/pages/settings/settings.page.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AuthService auth;
  late InMemorySessionStore store;

  setUp(() {
    InMemoryBackend.instance.reset();
    store = InMemorySessionStore();
    auth = AuthService(
      InMemoryAuthRepository(),
      store,
      InMemoryPersonsCacheRepository(),
    );
  });

  final demoPhone = PhoneNumber.parse(InMemoryBackend.demoPhone);

  test('requestAccountDeletionOtp renvoie une expiration future et un délai de renvoi', () async {
    final challenge = await auth.requestAccountDeletionOtp(demoPhone);
    expect(challenge.expiresAt.isAfter(DateTime.now()), isTrue);
    expect(challenge.resendAfter, const Duration(seconds: 60));
  });

  test('requestAccountDeletionOtp refuse un numéro inconnu', () async {
    expect(
      () => auth.requestAccountDeletionOtp(PhoneNumber.parse('+33700000000')),
      throwsA(isA<UnknownPhoneNumberException>()),
    );
  });

  test('deleteAccount efface la session locale (déconnexion)', () async {
    final device = await store.readOrCreateDevice();
    await store.write(
      Session(jwt: 'demo-jwt', device: device, person: InMemoryBackend.instance.me),
    );
    expect(await store.read(), isNotNull);

    await auth.deleteAccount(demoPhone, OtpCode.parse('000000'));

    // Le compte est supprimé côté serveur → la session locale est effacée.
    expect(await store.read(), isNull);
  });

  testWidgets('page : recevoir un code → confirmer → déconnecté', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Authentifie la personne démo (claimed) → état Authenticated.
    final ctrl = container.read(sessionControllerProvider.notifier);
    await ctrl.requestOtp(InMemoryBackend.demoPhone);
    await ctrl.verifyOtp('000000');
    expect(container.read(sessionControllerProvider), isA<Authenticated>());

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppThemeData.buildLightTheme(),
          home: const DeleteAccountPage(),
        ),
      ),
    );
    // `pump()` (pas `pumpAndSettle`) : le thème google_fonts anime indéfiniment.
    await tester.pump();

    // Étape 1 : le bouton destructif n'est pas encore là ; on demande un code.
    expect(find.text('Supprimer définitivement mon compte'), findsNothing);
    // Contenu centré horizontalement (régression : la colonne max-420 était
    // collée à gauche d'une fenêtre large) — centre ≈ milieu de la fenêtre (800/2).
    expect(
      tester.getRect(find.text('Recevoir un code par SMS')).center.dx,
      closeTo(400, 80),
    );
    await tester.tap(find.text('Recevoir un code par SMS'));
    await tester.pump(); // lance la requête (spinner)
    await tester.pump(const Duration(milliseconds: 100)); // future résolue → étape 2

    // Étape 2 : champ code + bouton destructif apparaissent.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Supprimer définitivement mon compte'), findsOneWidget);

    // Saisir le code démo et confirmer.
    await tester.enterText(find.byType(TextField), '000000');
    await tester.tap(find.text('Supprimer définitivement mon compte'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Compte supprimé → session déconnectée (retour à l'accueil).
    expect(container.read(sessionControllerProvider), isA<Anonymous>());
  });

  testWidgets('réglages : corps affiché ET lien de suppression en bas (non écrasé)', (
    tester,
  ) async {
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
        child: MaterialApp(
          theme: AppThemeData.buildLightTheme(),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Le lien de suppression (épinglé en bas) est présent...
    expect(find.text('Supprimer mon compte'), findsOneWidget);
    // ...et le corps n'est PAS écrasé : la déconnexion est visible et la liste a
    // une vraie hauteur (régression : un Center dans bottomNavigationBar la réduisait à 0).
    expect(find.text('Se déconnecter'), findsOneWidget);
    expect(tester.getSize(find.byType(ListView)).height, greaterThan(100));
  });
}
