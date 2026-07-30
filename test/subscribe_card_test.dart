import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:familydirectory/ui/pages/birthdays/birthdays.page.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => InMemoryBackend.instance.reset());

  /// Intercepte le presse-papier : sans ça, `Clipboard.setData` part sur un
  /// canal de plateforme absent en test.
  List<String> captureClipboard(WidgetTester tester) {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return copied;
  }

  Future<void> pumpCard(WidgetTester tester, {Size? surface}) async {
    if (surface != null) {
      await tester.binding.setSurfaceSize(surface);
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppThemeData.buildLightTheme(),
          home: const BirthdaysPage(),
        ),
      ),
    );
    // `pump()` et non `pumpAndSettle` : le thème google_fonts anime sans fin.
    await tester.pump();
    await tester.tap(find.text('Obtenir le lien'));
    await tester.pump();
  }

  testWidgets('les deux gestes tiennent sur une ligne, sans débordement',
      (tester) async {
    await pumpCard(tester);

    final subscribe = find.byType(FilledButton).first;
    final email = find.byType(OutlinedButton).first;
    // Même ligne : les deux boutons partagent leur ordonnée.
    expect(tester.getTopLeft(subscribe).dy, tester.getTopLeft(email).dy);
    expect(tester.takeException(), isNull);
  });

  testWidgets('en test (Android), le mail est le geste mis en avant',
      (tester) async {
    await pumpCard(tester);
    // `defaultTargetPlatform` vaut android sous flutter_test : le bouton plein
    // doit donc porter l'envoi par mail, pas la page d'aide.
    expect(find.widgetWithText(FilledButton, 'Par mail'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Aide'), findsOneWidget);
  });

  // Les icônes ne tiennent qu'à condition que la largeur soit répartie selon le
  // besoin de chaque libellé. La contrainte se vérifie, elle ne s'estime pas.
  for (final width in [320.0, 360.0, 375.0, 393.0, 412.0]) {
    testWidgets('la ligne d\'actions tient à ${width.toInt()} px', (tester) async {
      await pumpCard(tester, surface: Size(width, 900));

      expect(find.byIcon(Icons.mail_outline), findsOneWidget);
      expect(find.byIcon(Icons.help_outline), findsOneWidget);
      // Un débordement de `Row` lève en debug : c'est le filet de sécurité, et
      // il doit tenir jusqu'aux écrans les plus étroits.
      expect(tester.takeException(), isNull);

      // À 320 px (iPhone SE d'origine) le libellé s'abrège proprement — c'est
      // la dégradation prévue. Au-delà, il doit s'afficher en entier.
      if (width < 360) return;
      for (final label in ['Par mail', 'Aide']) {
        final finder = find.text(label);
        final rendered = tester.getSize(finder).width;
        final intrinsic =
            (tester.renderObject(finder) as RenderBox).getMaxIntrinsicWidth(double.infinity);
        expect(rendered, greaterThanOrEqualTo(intrinsic - 0.5), reason: '$label à $width px');
      }
    });
  }

  testWidgets('les gestes passent avant le lien brut', (tester) async {
    await pumpCard(tester);

    // Le lien est un détail technique : il vient après les actions, pas avant.
    // Par le type, pas par le libellé : celui-ci dépend de la plateforme.
    final actionY = tester.getTopLeft(find.byType(FilledButton).first).dy;
    final linkY = tester.getTopLeft(find.textContaining('webcal://').first).dy;
    expect(actionY, lessThan(linkY));
  });

  testWidgets('taper le lien le copie, sans bouton dédié', (tester) async {
    final copied = captureClipboard(tester);
    await pumpCard(tester);

    // Le bouton « Copier » a disparu : c'est le lien lui-même qui porte l'action.
    expect(find.widgetWithText(OutlinedButton, 'Copier'), findsNothing);

    await tester.tap(find.textContaining('webcal://').first);
    await tester.pump();

    expect(copied, hasLength(1));
    expect(copied.single, startsWith('webcal://'));
  });

  testWidgets('régénérer demande confirmation et annuler ne change rien',
      (tester) async {
    await pumpCard(tester);
    final before = tester.widget<Text>(find.textContaining('webcal://').first).data;

    await tester.tap(find.textContaining('Il a fuité ?'));
    await tester.pump();
    expect(find.text('Régénérer le lien ?'), findsOneWidget);
    // La conséquence est énoncée, pas seulement « es-tu sûr ? ».
    expect(find.textContaining('arrêteront de se mettre à jour'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pump();

    expect(find.text('Régénérer le lien ?'), findsNothing);
    expect(tester.widget<Text>(find.textContaining('webcal://').first).data, before);
  });

  testWidgets('confirmer régénère bien le lien', (tester) async {
    await pumpCard(tester);
    final before = tester.widget<Text>(find.textContaining('webcal://').first).data;

    await tester.tap(find.textContaining('Il a fuité ?'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Régénérer'));
    await tester.pump();
    await tester.pump();

    expect(tester.widget<Text>(find.textContaining('webcal://').first).data, isNot(before));
  });
}
