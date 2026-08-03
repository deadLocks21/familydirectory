import 'package:dio/dio.dart';
import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/core/domain/exceptions/auth.exception.dart';
import 'package:familydirectory/core/domain/model/otp_challenge.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/infrastructure/http/error_mapper.dart';
import 'package:familydirectory/infrastructure/in_memory/in_memory_backend.dart';
import 'package:familydirectory/ui/pages/auth/otp.page.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/resend_code_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renvoi d'un code au bout de 60 s (BRIEF §6.1) : le délai vient du serveur,
/// l'app le décompte et refuse le geste tant qu'il court.
void main() {
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

  group('OtpChallenge', () {
    test('lit le délai de renvoi servi par l’API', () {
      final challenge = OtpChallenge.fromJson({
        'expires_at': '2026-08-03T10:05:00.000Z',
        'resend_after': 60,
      });
      expect(challenge.resendAfter, const Duration(seconds: 60));
      expect(challenge.resendAvailableAt().isAfter(DateTime.now()), isTrue);
    });

    test('sans délai servi, retient quand même le bouton une minute', () {
      final challenge = OtpChallenge.fromJson({'expires_at': '2026-08-03T10:05:00.000Z'});
      expect(challenge.resendAfter, OtpChallenge.defaultResendAfter);
    });
  });

  test('un 429 resend_too_soon porte le temps d’attente restant', () {
    final options = RequestOptions(path: '/auth/request-otp');
    final error = mapAuthError(
      DioException(
        requestOptions: options,
        response: Response<Map<String, dynamic>>(
          requestOptions: options,
          statusCode: 429,
          data: {
            'error': {'code': 'resend_too_soon', 'retry_after': 42},
          },
        ),
      ),
    );
    expect(
      error,
      isA<ResendTooSoonException>().having(
        (e) => e.retryAfter,
        'retryAfter',
        const Duration(seconds: 42),
      ),
    );
  });

  group('ResendCodeButton', () {
    testWidgets('attend l’échéance avant de redevenir cliquable', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          ResendCodeButton(
            availableAt: DateTime.now().add(const Duration(seconds: 1)),
            onResend: () => taps++,
          ),
        ),
      );

      // Tant que le délai court : le bouton dit l'attente et ne répond pas.
      expect(find.textContaining('Renvoyer le code ('), findsOneWidget);
      await tester.tap(find.byType(ResendCodeButton));
      expect(taps, 0);

      // Le temps réel avance (l'échéance est une heure réelle), puis le battement
      // du décompte refait le calcul.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Renvoyer le code'), findsOneWidget);
      await tester.tap(find.byType(ResendCodeButton));
      expect(taps, 1);
    });

    testWidgets('sans échéance, cliquable tout de suite', (tester) async {
      var taps = 0;
      await tester.pumpWidget(host(ResendCodeButton(availableAt: null, onResend: () => taps++)));
      await tester.tap(find.byType(ResendCodeButton));
      expect(taps, 1);
    });
  });

  group('SessionController', () {
    test('demander un code pose l’échéance du renvoi', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(sessionControllerProvider.notifier);
      expect(await ctrl.requestOtp(InMemoryBackend.demoPhone), isNull);

      final state = container.read(sessionControllerProvider) as OtpRequested;
      final wait = state.resendAvailableAt.difference(DateTime.now());
      expect(wait.inSeconds, inInclusiveRange(55, 60));
    });

    test('renvoyer sans avoir demandé de code n’a pas de sens', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(sessionControllerProvider.notifier);
      expect(await ctrl.resendOtp(), isNotNull);
    });

    test('un renvoi repousse l’échéance sans changer de numéro', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(sessionControllerProvider.notifier);
      await ctrl.requestOtp(InMemoryBackend.demoPhone);
      final before = container.read(sessionControllerProvider) as OtpRequested;

      expect(await ctrl.resendOtp(), isNull);

      final after = container.read(sessionControllerProvider) as OtpRequested;
      expect(after.phone, before.phone);
      expect(after.resendAvailableAt.isAfter(before.resendAvailableAt), isTrue);
    });
  });

  testWidgets('écran OTP : le renvoi est proposé, en attente', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(sessionControllerProvider.notifier).requestOtp(InMemoryBackend.demoPhone);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppThemeData.buildLightTheme(), home: const OtpPage()),
      ),
    );
    // `pump()` (pas `pumpAndSettle`) : le thème google_fonts anime indéfiniment.
    await tester.pump();

    expect(find.byType(ResendCodeButton), findsOneWidget);
    expect(find.textContaining('Renvoyer le code ('), findsOneWidget);
  });
}
