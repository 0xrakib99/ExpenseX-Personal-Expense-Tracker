import 'dart:io';
import 'package:expensex/core/localization/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/domain/services/finance_service.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/presentation/views/settings/settings_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  test('clean architecture layers exist, old modules gone, domain pure', () {
    for (final d in [
      'lib/presentation/controllers',
      'lib/presentation/views',
      'lib/presentation/widgets',
      'lib/domain/entities',
      'lib/domain/services',
      'lib/domain/repositories',
      'lib/data/local',
      'lib/data/services',
      'lib/core',
      'lib/app',
    ]) {
      expect(Directory(d).existsSync(), isTrue, reason: d);
    }
    expect(Directory('lib/modules').existsSync(), isFalse);
    expect(Directory('lib/app/controllers').existsSync(), isFalse);
    expect(Directory('lib/app/models').existsSync(), isFalse);
    expect(Directory('lib/app/services').existsSync(), isFalse);
    // Domain must not depend on Flutter, GetX, Hive or outer layers.
    for (final f in Directory('lib/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((e) => e.path.endsWith('.dart'))) {
      final imports = f
          .readAsLinesSync()
          .where((l) => l.trimLeft().startsWith('import '))
          .join('\n');
      expect(imports, isNot(contains('package:flutter')), reason: f.path);
      expect(imports, isNot(contains('package:get')), reason: f.path);
      expect(imports, isNot(contains('package:hive')), reason: f.path);
      expect(imports, isNot(contains('presentation/')), reason: f.path);
      expect(imports, isNot(contains('data/')), reason: f.path);
    }
    // Hive box names unchanged from v20: existing data loads as-is.
    final hive = File('lib/data/local/hive_store.dart').readAsStringSync();
    for (final box in ['transactions', 'categories', 'budgets', 'settings']) {
      expect(hive, contains("'$box'"), reason: box);
    }
  });

  test('no voice, no onboarding anywhere in lib', () {
    final banned = [
      'speech_to_text',
      'SpeechToText',
      'RECORD_AUDIO',
      'homeVoiceBtn',
      'activityVoiceBtn',
      'voiceLangSetting',
      'OnboardingView',
      'onboarding',
    ];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((e) => e.path.endsWith('.dart'))) {
      final src = f.readAsStringSync();
      for (final b in banned) {
        expect(src.toLowerCase(), isNot(contains(b.toLowerCase())),
            reason: '${f.path} contains $b');
      }
    }
    expect(File('pubspec.yaml').readAsStringSync(),
        isNot(contains('speech_to_text')));
  });

  test('money fixture: manual income/expense, edit and delete reconcile',
      () async {
    // Hand-computed: income 30000.00, expense 450.50 + 49.50 = 500.00,
    // balance 29500.00. Deleted 999.00 expense ignored.
    Tx t(String id, TxType type, int minor, {bool deleted = false}) => Tx(
        id: id,
        type: type,
        amountMinor: minor,
        categoryId: 'food',
        title: id,
        date: DateTime(2026, 12, 10),
        updatedAt: DateTime(2026, 12, 10),
        deleted: deleted);
    final list = [
      t('i1', TxType.income, 3000000),
      t('e1', TxType.expense, 45050),
      t('e2', TxType.expense, 4950),
      t('e3', TxType.expense, 99900, deleted: true),
    ];
    final totals = FinanceService.totals(list);
    expect(totals.income, 3000000);
    expect(totals.expense, 50000);
    expect(totals.balance, 2950000);
    final c = AppController(MemoryStore());
    await c.load();
    for (final x in list) {
      await c.saveTx(x);
    }
    expect(c.totals.balance, 2950000);
    await c.deleteTx(c.txs.firstWhere((e) => e.id == 'e1'));
    expect(c.totals.expense, 4950);
    expect(c.totals.balance, 2995050);
  });

  testWidgets('settings simple choices: language, theme, hide balance, '
      'currency persist and restore', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    Get.reset();
    final store = MemoryStore();
    final c = AppController(store);
    Get.put<AppController>(c, permanent: true);
    await c.load();
    // Mirror main.dart: root Obx rebuilds the shell on lang/dark change.
    await tester.pumpWidget(Obx(() => GetMaterialApp(
          translations: AppTranslations(),
          locale: c.lang.value == 'en'
              ? const Locale('en', 'US')
              : const Locale('bn', 'BD'),
          fallbackLocale: const Locale('bn', 'BD'),
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: c.dark.value ? ThemeMode.dark : ThemeMode.light,
          home: const SettingsView(),
        )));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('languageChoice')), findsOneWidget);
    expect(find.byKey(const Key('themeChoice')), findsOneWidget);
    expect(find.byKey(const Key('hideBalanceSetting')), findsOneWidget);
    expect(find.byKey(const Key('currencyChoice')), findsOneWidget);
    expect(find.text('বাংলা'), findsWidgets);
    expect(find.text('English'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Language: Bangla -> English, persisted under the same settings key.
    await tester.tap(find.text('English'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.lang.value, 'en');
    expect(store.settings['lang'], 'en');
    expect(find.text('Settings'), findsWidgets);
    // And back to Bangla.
    await tester.tap(find.text('বাংলা'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.lang.value, 'bn');
    expect(store.settings['lang'], 'bn');

    // Theme: Light -> Dark, persisted.
    await tester.tap(find.text('ডার্ক'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.dark.value, isTrue);
    expect(store.settings['dark'], isTrue);

    // Hide balance switch, persisted.
    await tester.ensureVisible(find.byKey(const Key('hideBalanceSetting')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('hideBalanceSetting')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.hideBalance.value, isTrue);
    expect(store.settings['hideBalance'], isTrue);
    expect(tester.takeException(), isNull);

    // Currency choice persists (same key as v20).
    await c.setCurrency('USD');
    expect(store.settings['currency'], 'USD');
    await c.setCurrency('BDT');

    // A fresh controller over the same store restores every choice.
    final c2 = AppController(store);
    await c2.load();
    expect(c2.lang.value, 'bn');
    expect(c2.dark.value, isTrue);
    expect(c2.hideBalance.value, isTrue);
    expect(c2.currency.value, 'BDT');
  });
}
