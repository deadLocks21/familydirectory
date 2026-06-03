// Smoke test : l'app démarre sur l'écran de connexion (mode démo).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_directory/main.dart';

void main() {
  testWidgets('affiche le nom de l\'app au démarrage', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaTribuApp()));
    await tester.pump();

    expect(find.text('Ma Tribu'), findsWidgets);
  });
}
