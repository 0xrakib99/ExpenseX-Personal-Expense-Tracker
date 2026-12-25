import 'package:expensex/app/controllers/app_controller.dart';
import 'package:expensex/app/services/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/repositories/repositories.dart';
import 'package:expensex/modules/dashboard/dashboard_view.dart';
import 'package:expensex/modules/splash/splash_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  for (final locale in [const Locale('bn', 'BD'), const Locale('en', 'US')]) {
    testWidgets(
      'splash goes straight to home ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        Get.reset();
        final c = AppController(MemoryStore());
        Get.put<AppController>(c, permanent: true);
        await tester.pumpWidget(GetMaterialApp(
          translations: AppTranslations(),
          locale: locale,
          fallbackLocale: const Locale('bn', 'BD'),
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: const SplashView(),
        ));
        await tester.pump();
        expect(find.byType(SplashView), findsOneWidget);
        expect(find.byKey(const Key('splashLogo')), findsOneWidget);
        expect(find.byType(AppBar), findsNothing);
        final logo = tester.widget<Image>(find.byKey(const Key('splashLogo')));
        expect(logo.fit, BoxFit.cover);
        expect(tester.getSize(find.byKey(const Key('splashLogo'))),
            const Size(360, 640));
        await tester.pump(const Duration(milliseconds: 1300));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SplashView), findsNothing);
        expect(find.byType(MainView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
