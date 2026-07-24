// Le sheet des habitants (tap sur un marqueur de la carte) doit tenir sans
// overflow, même pour un foyer nombreux ou sur un écran court.

import 'package:familydirectory/core/application/dtos/map_marker.dto.dart';
import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/ui/pages/map/residents_sheet.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

PersonDto _person(int i) => PersonDto(
  id: 'p$i',
  fullName: 'Personne Numéro $i',
  firstName: 'Personne',
  lastName: 'Numéro $i',
  gender: Gender.female,
  relationLabel: 'Cousine germaine',
  category: LinkCategory.extended,
  tier: VisibilityTier.closeCircle,
  isSelf: false,
  isDeceased: false,
  canEdit: false,
);

MapMarkerDto _marker(int residents) => MapMarkerDto(
  householdId: 'h1',
  city: 'Marseille',
  latitude: 43.2965,
  longitude: 5.3698,
  isApproximate: true,
  residents: [for (var i = 0; i < residents; i++) _person(i)],
);

Future<void> _openSheet(WidgetTester tester, MapMarkerDto marker) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppThemeData.buildLightTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showResidentsSheet(context, marker),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('un foyer nombreux ne déborde pas', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openSheet(tester, _marker(12));

    expect(tester.takeException(), isNull);
    expect(find.text('Marseille'), findsOneWidget);

    // Le dernier habitant est hors écran mais reste atteignable au défilement,
    // et la ville reste visible pendant qu'on fait défiler.
    expect(find.text('Personne Numéro 11'), findsNothing);
    await tester.dragUntilVisible(
      find.text('Personne Numéro 11'),
      find.byType(ListView),
      const Offset(0, -80),
    );
    await tester.pumpAndSettle();
    expect(find.text('Personne Numéro 11'), findsOneWidget);
    expect(find.text('Marseille'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reste lisible sur un écran court (paysage)', (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openSheet(tester, _marker(6));

    expect(tester.takeException(), isNull);
  });

  testWidgets('un foyer court affiche tous ses habitants', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openSheet(tester, _marker(2));

    expect(tester.takeException(), isNull);
    expect(find.text('Personne Numéro 0'), findsOneWidget);
    expect(find.text('Personne Numéro 1'), findsOneWidget);
    expect(find.text('Position approximative (centre-ville).'), findsOneWidget);
  });

  testWidgets('la feuille reste basse pour un petit foyer', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openSheet(tester, _marker(2));

    // Deux lignes de hauteur normale, pas une feuille qui monte à mi-écran.
    expect(tester.getSize(find.byType(ListView)).height, lessThan(844 * 0.25));
  });

  testWidgets('un libellé de lien long n’écrase pas le nom', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openSheet(tester, _marker(2));

    // La pastille cède la place : le nom garde une ligne lisible et la rangée
    // reste à hauteur de tuile, au lieu de s'étirer en colonne.
    expect(tester.getSize(find.text('Personne Numéro 0')).width, greaterThan(120));
    for (final tile in find.byType(ListTile).evaluate()) {
      expect((tile.renderObject! as RenderBox).size.height, lessThan(100));
    }
  });
}
