import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/tribu_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Régression : une feuille au contenu long devenait impossible à fermer —
/// elle occupait tout l'écran (plus de scrim à taper) et la zone défilante
/// captait le glissement vers le bas, ne laissant que la poignée collée à la
/// barre d'état.
void main() {
  Future<void> pumpSheet(WidgetTester tester, {required int rows}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemeData.buildLightTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => TribuSheet.show<void>(
                  context,
                  title: 'Liens de Albert',
                  subtitle: 'beaucoup de liens',
                  builder: (_) => [
                    for (var i = 0; i < rows; i++) ListTile(title: Text('Lien $i')),
                  ],
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('une feuille très longue reste fermable par la croix', (tester) async {
    await pumpSheet(tester, rows: 60);

    expect(find.text('Liens de Albert'), findsOneWidget);
    final close = find.byTooltip('Fermer');
    expect(close, findsOneWidget);

    await tester.tap(close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Liens de Albert'), findsNothing);
  });

  testWidgets('la feuille ne mange jamais tout l’écran (il reste un scrim)', (tester) async {
    await pumpSheet(tester, rows: 60);

    final screen = tester.getSize(find.byType(MaterialApp)).height;
    final sheet = tester.getSize(find.byType(TribuSheet)).height;
    expect(sheet, lessThan(screen));
  });

  testWidgets('le dernier élément passe au-dessus de la barre système du bas', (tester) async {
    // Android en trois boutons : ~48 dp d'inset en bas. La feuille est ancrée
    // au bas de l'écran et dessine dessous — sans marge, la barre recouvrait
    // le bouton de validation.
    const navBar = 48.0;
    tester.view.padding = FakeViewPadding(
      bottom: navBar * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.reset);

    await pumpSheet(tester, rows: 2);

    final screen = tester.getSize(find.byType(MaterialApp)).height;
    expect(
      tester.getBottomLeft(find.text('Lien 1')).dy,
      lessThanOrEqualTo(screen - navBar),
    );
  });

  testWidgets('l’en-tête reste visible quand on défile dans le contenu', (tester) async {
    await pumpSheet(tester, rows: 60);

    final titleBefore = tester.getTopLeft(find.text('Liens de Albert')).dy;
    final rowBefore = tester.getTopLeft(find.text('Lien 2')).dy;

    await tester.drag(find.text('Lien 2'), const Offset(0, -400));
    await tester.pump();

    // Le contenu a bien défilé sous l'en-tête...
    expect(tester.getTopLeft(find.text('Lien 2')).dy, lessThan(rowBefore));
    // ...et l'en-tête n'a pas bougé : la croix reste au même endroit.
    expect(tester.getTopLeft(find.text('Liens de Albert')).dy, titleBefore);
    expect(find.byTooltip('Fermer'), findsOneWidget);
  });
}
