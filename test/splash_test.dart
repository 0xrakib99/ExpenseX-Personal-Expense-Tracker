import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/core/localization/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:expensex/presentation/views/dashboard/dashboard_view.dart';
import 'package:expensex/presentation/views/splash/splash_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  for (final locale in [const Locale('bn', 'BD'), const Locale('en', 'US')]) {
    testWidgets('splash goes straight to home ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      Get.reset();
      final c = AppController(MemoryStore());
      Get.put<AppController>(c, permanent: true);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) => GetMaterialApp(
            translations: AppTranslations(),
            locale: locale,
            fallbackLocale: const Locale('bn', 'BD'),
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: const SplashView(),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(SplashView), findsOneWidget);
      expect(find.byKey(const Key('splashLogo')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      final logo = tester.widget<Image>(find.byKey(const Key('splashLogo')));
      expect(logo.fit, BoxFit.contain);
      final logoSize = tester.getSize(find.byKey(const Key('splashLogo')));
      expect(logoSize.width, lessThan(360));
      expect(logoSize.height, lessThan(640));
      expect(logoSize.width, closeTo(240 * 360 / 390, 1));
      expect(logoSize.height, closeTo(logoSize.width, 1));
      expect(
        tester.getCenter(find.byKey(const Key('splashLogo'))).dx,
        closeTo(180, 1),
      );
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SplashView), findsNothing);
      expect(find.byType(MainView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
