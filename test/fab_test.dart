import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/core/localization/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/presentation/widgets/common_widgets.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:expensex/presentation/views/categories/categories_view.dart';
import 'package:expensex/presentation/views/dashboard/dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> setup(String lang) async {
  Get.reset();
  final c = AppController(MemoryStore());
  Get.put<AppController>(c, permanent: true);
  await c.load();
  c.lang.value = lang;
}

Widget app(Widget home, String lang) => GetMaterialApp(
  translations: AppTranslations(),
  locale: lang == 'bn' ? const Locale('bn', 'BD') : const Locale('en', 'US'),
  fallbackLocale: const Locale('bn', 'BD'),
  theme: AppTheme.light(),
  darkTheme: AppTheme.dark(),
  home: home,
);

void expectInside(Rect outer, Rect inner, String what) {
  final o = outer.inflate(0.5);
  expect(
    o.contains(inner.topLeft),
    isTrue,
    reason: '$what top-left outside FAB',
  );
  expect(
    o.contains(inner.bottomRight),
    isTrue,
    reason: '$what bottom-right outside FAB',
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });
  test('FAB theme shape is a pill, never a circle', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final shape = theme.floatingActionButtonTheme.shape;
      expect(shape, isA<StadiumBorder>());
      expect(shape, isNot(isA<CircleBorder>()));
    }
  });

  for (final (lang, label) in [
    ('en', 'Add category'),
    ('bn', 'ক্যাটাগরি যোগ করুন'),
  ]) {
    testWidgets('Categories extended FAB label inside pill at 320px ($lang)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await setup(lang);
      await tester.pumpWidget(app(const CategoriesView(), lang));
      await tester.pump(const Duration(milliseconds: 300));

      final fabFinder = find.byKey(const Key('limeExtendedFab'));
      expect(fabFinder, findsOneWidget);
      final fab = tester.widget<FloatingActionButton>(fabFinder);
      expect(fab.isExtended, isTrue);
      expect(fab.shape, isA<StadiumBorder>());

      final fabRect = tester.getRect(fabFinder);
      // Pill, not circle: clearly wider than tall.
      expect(fabRect.width, greaterThan(fabRect.height * 1.8));
      expect(fabRect.right, lessThanOrEqualTo(320));
      expect(fabRect.left, greaterThanOrEqualTo(0));

      final labelFinder = find.descendant(
        of: fabFinder,
        matching: find.text(label),
      );
      expect(labelFinder, findsOneWidget);
      expectInside(fabRect, tester.getRect(labelFinder), 'label');

      final iconFinder = find.descendant(
        of: fabFinder,
        matching: find.byIcon(Icons.add),
      );
      expect(iconFinder, findsOneWidget);
      expectInside(fabRect, tester.getRect(iconFinder), 'icon');
      // Icon sits left of the label, both inside the pill.
      expect(
        tester.getRect(iconFinder).right,
        lessThanOrEqualTo(tester.getRect(labelFinder).left),
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('icon-only LimeFab stays circular with icon inside', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(floatingActionButton: LimeFab(onPressed: () {})),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final fabFinder = find.byKey(const Key('limeFab'));
    final fab = tester.widget<FloatingActionButton>(fabFinder);
    expect(fab.isExtended, isFalse);
    expect(fab.shape, isA<CircleBorder>());
    final fabRect = tester.getRect(fabFinder);
    expect(fabRect.width, fabRect.height);
    expectInside(
      fabRect,
      tester.getRect(
        find.descendant(of: fabFinder, matching: find.byIcon(Icons.add)),
      ),
      'icon',
    );
    expect(tester.takeException(), isNull);
  });

  for (final (lang, title) in [
    ('en', 'YOUR TOTAL BALANCE'),
    ('bn', 'আপনার মোট ব্যালান্স'),
  ]) {
    testWidgets('Home total-balance title smaller, no overflow 320px ($lang)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await setup(lang);
      await tester.pumpWidget(app(const DashboardView(), lang));
      await tester.pump(const Duration(milliseconds: 300));
      final titleFinder = find.byKey(const Key('totalBalanceTitle'));
      expect(titleFinder, findsOneWidget);
      expect(find.text(title), findsOneWidget);
      final text = tester.widget<Text>(titleFinder);
      expect(text.style?.fontSize, 19); // was 26
      expect(text.maxLines, 1);
      final rect = tester.getRect(titleFinder);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
      expect(rect.height, lessThan(26)); // single smaller line
      expect(tester.takeException(), isNull);
    });
  }
}
