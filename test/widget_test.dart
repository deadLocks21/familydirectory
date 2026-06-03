// Smoke test : l'app démarre et affiche le nom de la tribu.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_directory/main.dart';

void main() {
  testWidgets('affiche le nom de l\'app au démarrage', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MaTribuApp()));

    expect(find.text('Ma Tribu'), findsOneWidget);
    expect(
      find.text("L'annuaire géolocalisé de toute la famille"),
      findsOneWidget,
    );
  });
}
