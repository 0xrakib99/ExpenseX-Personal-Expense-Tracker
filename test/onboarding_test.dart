import 'package:expensex/app/controllers/app_controller.dart';
import 'package:expensex/app/services/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/repositories/repositories.dart';
import 'package:expensex/modules/onboarding/onboarding_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<AppController> setup(Locale locale) async {
  Get.reset();
  final c = AppController(MemoryStore());
  Get.put<AppController>(c, permanent: true);
  await c.load();
  c.lang.value = locale.languageCode;
  return c;
}

Widget app(Widget home, Locale locale) => GetMaterialApp(
  translations: AppTranslations(),
  locale: locale,
  fallbackLocale: const Locale('bn', 'BD'),
  theme: AppTheme.light(),
  darkTheme: AppTheme.dark(),
  home: home,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  for (final locale in [const Locale('bn', 'BD'), const Locale('en', 'US')]) {
    testWidgets(
      'onboarding pages ${locale.languageCode} narrow, next to get started',
      (tester) async {
        tester.view.physicalSize = const Size(320, 560);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final c = await setup(locale);
        expect(c.onboarded.value, isFalse);
        await tester.pumpWidget(app(const OnboardingView(), locale));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('onboard1Title'.tr), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('next'.tr));
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 5),
        );
        expect(find.text('onboard2Title'.tr), findsOneWidget);
        expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('next'.tr));
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 5),
        );
        expect(find.text('onboard3Title'.tr), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.enterText(find.byType(TextField), 'Rakib');
        await tester.tap(find.text('getStarted'.tr));
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 5),
        );
        expect(c.onboarded.value, isTrue);
        expect(c.profileName.value, 'Rakib');
        expect(find.byType(OnboardingView), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('skip finishes onboarding right away', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await setup(const Locale('en', 'US'));
    await tester.pumpWidget(
      app(const OnboardingView(), const Locale('en', 'US')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    expect(c.onboarded.value, isTrue);
    expect(find.byType(OnboardingView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('replay from settings goes back without resetting', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await setup(const Locale('bn', 'BD'));
    await c.completeOnboarding('Rakib');
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Get.to(() => const OnboardingView(replay: true)),
              child: const Text('open-intro'),
            ),
          ),
        ),
        const Locale('bn', 'BD'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('open-intro'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    expect(find.byType(OnboardingView), findsOneWidget);
    await tester.tap(find.text('skip'.tr));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    expect(find.byType(OnboardingView), findsNothing);
    expect(find.text('open-intro'), findsOneWidget);
    expect(c.onboarded.value, isTrue);
    expect(c.profileName.value, 'Rakib');
    expect(tester.takeException(), isNull);
  });
}
