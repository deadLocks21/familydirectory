// « Ajouter un habitant » depuis la page d'un foyer : un geste d'admin, qui
// rattache une fiche existante à une adresse existante (BRIEF §5.3, §10.3).

import 'package:familydirectory/core/domain/model/self_person.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/connectivity/connectivity_plus.service.dart';
import 'package:familydirectory/infrastructure/connectivity/providers/connectivity.providers.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:familydirectory/ui/pages/household_detail/household_detail.page.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ouvre la page d'un foyer avec une session démo authentifiée (« Tim », super
/// admin — sauf si le test a rétrogradé l'ego avant d'appeler).
Future<ProviderContainer> _pumpHousehold(WidgetTester tester, String householdId) async {
  final container = ProviderContainer(
    overrides: [
      connectivityServiceProvider.overrideWithValue(const AlwaysOnlineConnectivityService()),
    ],
  );
  addTearDown(container.dispose);

  final ctrl = container.read(sessionControllerProvider.notifier);
  await ctrl.requestOtp(InMemoryBackend.demoPhone);
  await ctrl.verifyOtp('000000');

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppThemeData.buildLightTheme(),
        home: HouseholdDetailPage(householdId: householdId),
      ),
    ),
  );
  // `pump()` plutôt que `pumpAndSettle` : le thème google_fonts anime sans fin.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  return container;
}

/// Le foyer de Claire (Marseille) : elle y habite seule, ce qui rend les
/// exclusions de la liste des candidats faciles à lire.
String _claireHouseholdId() =>
    InMemoryBackend.instance.view.households.firstWhere((h) => h.city == 'Marseille').id;

/// Rétrograde l'ego avant la connexion : la session capture la fiche à ce
/// moment-là, la changer après ne changerait rien à l'écran.
void _demoteEgoToMember() {
  final backend = InMemoryBackend.instance;
  backend.me = SelfPerson.fromJson(backend.me.toJson()..['role'] = 'member');
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.text('Ajouter un habitant'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(() => InMemoryBackend.instance.reset());

  testWidgets('un membre ne voit pas le geste', (tester) async {
    _demoteEgoToMember();
    await _pumpHousehold(tester, _claireHouseholdId());

    // La page est bien là — c'est le geste, et lui seul, qui manque.
    expect(find.text('Claire Martin'), findsOneWidget);
    expect(find.text('Ajouter un habitant'), findsNothing);
  });

  testWidgets('la liste écarte les habitants du foyer et les défunts', (tester) async {
    await _pumpHousehold(tester, _claireHouseholdId());
    await _openSheet(tester);

    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);

    // Claire habite déjà là (elle reste visible sur la page, sous la feuille) ;
    // Robert est défunt — ni l'une ni l'autre n'a à figurer dans les candidats.
    expect(find.descendant(of: sheet, matching: find.text('Claire Martin')), findsNothing);
    expect(find.descendant(of: sheet, matching: find.text('Robert Martin')), findsNothing);
    expect(find.descendant(of: sheet, matching: find.text('Sophie Martin')), findsOneWidget);

    // Chacun porte son foyer actuel : c'est ce que l'ajout lui fera quitter.
    expect(find.descendant(of: sheet, matching: find.text('Paris')), findsWidgets);
  });

  testWidgets('la recherche filtre les candidats', (tester) async {
    await _pumpHousehold(tester, _claireHouseholdId());
    await _openSheet(tester);

    final sheet = find.byType(BottomSheet);
    await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), 'hugo');
    await tester.pump();

    expect(find.descendant(of: sheet, matching: find.text('Hugo Martin')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Sophie Martin')), findsNothing);
  });

  testWidgets('déplacer quelqu’un qui a déjà un foyer demande confirmation', (tester) async {
    final householdId = _claireHouseholdId();
    await _pumpHousehold(tester, householdId);
    await _openSheet(tester);

    await tester.tap(find.text('Hugo Martin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Déplacer Hugo ?'), findsOneWidget);

    // Annuler ne touche à rien : Hugo reste à Bordeaux.
    await tester.tap(find.text('Annuler'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final hugo = InMemoryBackend.instance.view.persons.firstWhere((p) => p.firstName == 'Hugo');
    expect(hugo.householdId, isNot(householdId));
  });

  testWidgets('confirmer rattache la personne au foyer', (tester) async {
    final householdId = _claireHouseholdId();
    await _pumpHousehold(tester, householdId);
    await _openSheet(tester);

    await tester.tap(find.text('Hugo Martin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Déplacer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final hugo = InMemoryBackend.instance.view.persons.firstWhere((p) => p.firstName == 'Hugo');
    expect(hugo.householdId, householdId);

    // La feuille se referme et la page reflète le nouvel habitant.
    expect(find.byType(BottomSheet), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2 HABITANTS'), findsOneWidget);
    expect(find.text('Hugo Martin'), findsOneWidget);
  });
}
