import 'package:dio/dio.dart';
import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/core/domain/model/impersonation.dart';
import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/core/domain/model/session.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/auth/providers/impersonation.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/http/impersonation.interceptor.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:familydirectory/infrastructure/providers/app.providers.dart';
import 'package:familydirectory/ui/pages/settings/settings.page.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/impersonation_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Adaptateur qui note s'il a été atteint : sert à prouver qu'une requête a été
/// arrêtée *avant* le réseau.
class _SpyAdapter implements HttpClientAdapter {
  bool reached = false;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? stream, Future<void>? cancel) async {
    reached = true;
    return ResponseBody.fromString('{}', 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// Session démo authentifiée (le super admin « Tim »).
///
/// `unboundedBuild` simule le `--dart-define` qui ouvre l'observation sans
/// borne : le provider le lit à la compilation, un test ne peut que le surcharger.
Future<ProviderContainer> _authenticated({
  bool unboundedBuild = false,
  List<CandidateFamily>? candidates,
}) async {
  final container = ProviderContainer(
    overrides: [
      connectivityServiceProvider.overrideWithValue(const AlwaysOnlineConnectivityService()),
      if (unboundedBuild)
        unboundedImpersonationEnabledProvider.overrideWithValue(true),
      // Le jumeau démo refuse cette liste (il n'héberge qu'une famille figée) :
      // pour éprouver la feuille, on la lui fournit.
      if (candidates != null)
        impersonationCandidatesProvider.overrideWith((ref) async => candidates),
    ],
  );
  addTearDown(container.dispose);
  final ctrl = container.read(sessionControllerProvider.notifier);
  await ctrl.requestOtp(InMemoryBackend.demoPhone);
  await ctrl.verifyOtp('000000');
  expect(container.read(sessionControllerProvider), isA<Authenticated>());
  return container;
}

/// Démarre une observation en injectant directement l'état (le jumeau démo ne
/// sait pas délivrer de jeton — cf. `InMemoryAdminRepository.impersonate`).
Session _observe(ProviderContainer container, {required String personId}) {
  final real = container.read(realSessionProvider)!;
  final session = Session(
    jwt: 'jwt-observation',
    device: real.device,
    person: InMemoryBackend.instance.selfOf(personId),
  );
  container.read(impersonationProvider.notifier).begin(session);
  return session;
}

/// Quelqu'un d'autre que le super admin connecté.
String _someoneElse(ProviderContainer container) {
  final me = container.read(realSessionProvider)!.person.id;
  return InMemoryBackend.instance.administrablePersons().firstWhere((p) => p.id != me).id;
}

Future<void> _pump(WidgetTester tester, ProviderContainer container, Widget page) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppThemeData.buildLightTheme(),
        home: page,
        builder: (context, child) => Column(
          children: [const ImpersonationBanner(), Expanded(child: child!)],
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  setUp(() => InMemoryBackend.instance.reset());

  group('bascule de session', () {
    test('l’observation prend le pas sur la session réelle', () async {
      final container = await _authenticated();
      final moi = container.read(realSessionProvider)!;
      expect(container.read(currentSessionProvider)!.jwt, moi.jwt);
      expect(container.read(isImpersonatingProvider), isFalse);

      final observed = _observe(container, personId: _someoneElse(container));

      // Tout ce qui part sur le réseau utilise désormais le jeton emprunté…
      expect(container.read(currentSessionProvider)!.jwt, 'jwt-observation');
      expect(container.read(viewerPersonProvider)!.id, observed.person.id);
      expect(container.read(isImpersonatingProvider), isTrue);
      // …mais la session réelle reste intacte dessous.
      expect(container.read(realSessionProvider)!.jwt, moi.jwt);
      expect(container.read(sessionControllerProvider), isA<Authenticated>());
    });

    test('quitter rend la main au super admin', () async {
      final container = await _authenticated();
      final moi = container.read(realSessionProvider)!;
      _observe(container, personId: _someoneElse(container));

      container.read(impersonationProvider.notifier).end();

      expect(container.read(isImpersonatingProvider), isFalse);
      expect(container.read(currentSessionProvider)!.jwt, moi.jwt);
      expect(container.read(viewerPersonProvider)!.id, moi.person.id);
    });

    test('se déconnecter coupe d’abord l’observation', () async {
      final container = await _authenticated();
      _observe(container, personId: _someoneElse(container));

      await container.read(sessionControllerProvider.notifier).logout();

      expect(container.read(isImpersonatingProvider), isFalse);
      expect(container.read(currentSessionProvider), isNull);
      expect(container.read(sessionControllerProvider), isA<Anonymous>());
    });
  });

  group('lecture seule côté client', () {
    late Dio dio;
    late _SpyAdapter adapter;
    var impersonating = false;

    setUp(() {
      impersonating = false;
      adapter = _SpyAdapter();
      dio = Dio(BaseOptions(baseUrl: 'http://test'))
        ..httpClientAdapter = adapter
        ..interceptors.add(ImpersonationInterceptor(() => impersonating));
    });

    test('hors observation, les écritures passent', () async {
      await dio.post<dynamic>('/persons', data: {'x': 1});
      expect(adapter.reached, isTrue);
    });

    test('en observation, l’écriture est arrêtée avant le réseau', () async {
      impersonating = true;

      await expectLater(
        dio.post<dynamic>('/persons', data: {'x': 1}),
        throwsA(
          isA<DioException>().having(
            (e) => (e.response?.data as Map)['error']['code'],
            'code',
            'impersonation_read_only',
          ),
        ),
      );
      // Le point : rien n'est parti au nom de la personne observée.
      expect(adapter.reached, isFalse);
    });

    test('en observation, les lectures passent toujours', () async {
      impersonating = true;
      await dio.get<dynamic>('/persons');
      expect(adapter.reached, isTrue);
    });

    test('PATCH et DELETE sont bloqués comme POST', () async {
      impersonating = true;
      for (final call in [
        () => dio.patch<dynamic>('/persons/1'),
        () => dio.delete<dynamic>('/persons/1'),
      ]) {
        await expectLater(call(), throwsA(isA<DioException>()));
      }
      expect(adapter.reached, isFalse);
    });
  });

  group('à l’écran', () {
    testWidgets('le bandeau nomme la personne observée et permet d’en sortir', (tester) async {
      final container = await _authenticated();
      await _pump(tester, container, const SettingsPage());
      expect(find.byType(ImpersonationBanner), findsOneWidget);
      expect(find.textContaining('Tu vois l’app comme'), findsNothing);

      final observed = _observe(container, personId: _someoneElse(container));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('Tu vois l’app comme ${observed.person.fullName}'), findsOneWidget);
      expect(find.textContaining('lecture seule'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Quitter'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(container.read(isImpersonatingProvider), isFalse);
      expect(find.textContaining('Tu vois l’app comme'), findsNothing);
    });

    testWidgets('les réglages montrent la personne observée, sans geste engageant', (tester) async {
      final container = await _authenticated();
      await _pump(tester, container, const SettingsPage());

      expect(find.text('Administration'), findsOneWidget);
      expect(find.text('Se déconnecter'), findsOneWidget);
      expect(find.text('Supprimer mon compte'), findsOneWidget);

      final observed = _observe(container, personId: _someoneElse(container));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // L'identité affichée est celle de la personne observée…
      expect(find.text(observed.person.fullName), findsWidgets);
      // …et rien de ce qui écrirait, ou engagerait le compte réel, ne subsiste.
      expect(find.text('Administration'), findsNothing);
      expect(find.text('Mode super admin'), findsNothing);
      expect(find.text('Se déconnecter'), findsNothing);
      expect(find.text('Supprimer mon compte'), findsNothing);
      expect(find.textContaining('Quitter la vue'), findsOneWidget);
    });
  });

  // Observation sans borne — n'importe qui, dans n'importe quelle famille
  // (BRIEF §10.4) : deux verrous indépendants, et il faut les deux. Ces tests
  // couvrent le côté app, c'est-à-dire le build ; le refus par défaut du
  // serveur est couvert par `api/tests/impersonation.test.ts`.
  group('observation sans borne', () {
    /// Pose le droit sur la fiche du super admin connecté. Le jumeau démo n'a
    /// pas de geste pour ça (côté serveur, c'est de la ligne de commande) : on
    /// réécrit donc `me`, ce que `reset()` défait avant chaque test.
    void grantUnboundedRight() {
      final backend = InMemoryBackend.instance;
      backend.me = SelfPerson.fromJson({
        ...backend.me.toJson(),
        'can_impersonate_anyone': true,
      });
    }

    testWidgets('absente d’un build ordinaire, même avec le droit', (tester) async {
      grantUnboundedRight();
      final container = await _authenticated();
      await _pump(tester, container, const SettingsPage());

      // On est bien le super admin — c'est le build, et lui seul, qui manque.
      expect(find.text('Mode super admin'), findsOneWidget);
      expect(find.text('Observer quelqu’un'), findsNothing);
    });

    testWidgets('le build seul ne suffit pas : sans le droit, rien', (tester) async {
      final container = await _authenticated(unboundedBuild: true);
      await _pump(tester, container, const SettingsPage());

      expect(find.text('Observer quelqu’un'), findsNothing);
    });

    testWidgets('build + droit : la section paraît, et s’efface en observation', (tester) async {
      grantUnboundedRight();
      final container = await _authenticated(unboundedBuild: true);
      await _pump(tester, container, const SettingsPage());

      expect(find.text('Observer quelqu’un'), findsOneWidget);

      // Une fois dans la vue de quelqu'un d'autre, la section disparaît comme
      // tout ce qui engage le compte réel : c'est le super admin qui observe.
      _observe(container, personId: _someoneElse(container));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Observer quelqu’un'), findsNothing);
    });

    testWidgets('la recherche filtre par personne et par famille', (tester) async {
      grantUnboundedRight();
      final container = await _authenticated(
        unboundedBuild: true,
        candidates: const [
          CandidateFamily(
            id: 'f1',
            name: 'Famille Martin',
            persons: [
              ImpersonationCandidate(
                id: 'p1',
                firstName: 'Claire',
                lastName: 'Martin',
                role: Role.member,
                claimed: true,
              ),
            ],
          ),
          CandidateFamily(
            id: 'f2',
            name: 'Famille Durand',
            persons: [
              ImpersonationCandidate(
                id: 'p2',
                firstName: 'Nadia',
                lastName: 'Durand',
                role: Role.superAdmin,
                claimed: false,
              ),
            ],
          ),
        ],
      );
      await _pump(tester, container, const SettingsPage());

      await tester.tap(find.text('Observer quelqu’un'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Claire Martin'), findsOneWidget);
      expect(find.text('Nadia Durand'), findsOneWidget);

      // Un prénom ne garde que sa fiche…
      await tester.enterText(find.byType(TextField), 'nadia');
      await tester.pump();
      expect(find.text('Claire Martin'), findsNothing);
      expect(find.text('Nadia Durand'), findsOneWidget);

      // …tandis qu'un nom de tribu garde toute la famille, sans le chercher
      // personne par personne.
      await tester.enterText(find.byType(TextField), 'martin');
      await tester.pump();
      expect(find.text('Claire Martin'), findsOneWidget);
      expect(find.text('Nadia Durand'), findsNothing);

      // Sans correspondance, on le dit — une feuille vide se lirait comme un
      // chargement qui n'a pas abouti.
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      expect(find.textContaining('Personne ne correspond'), findsOneWidget);
    });
  });
}
