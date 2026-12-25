import 'dart:io';
import 'package:expensex/app/controllers/app_controller.dart';
import 'package:expensex/app/models/models.dart';
import 'package:expensex/app/services/translations.dart';
import 'package:expensex/app/services/voice_parser.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/repositories/repositories.dart';
import 'package:expensex/modules/dashboard/dashboard_view.dart';
import 'package:expensex/modules/transactions/transactions_view.dart';
import 'package:expensex/modules/voice/voice_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  group('voice parser fixtures (hand-computed)', () {
    test('আলু ৫০ টাকা -> expense 50.00 Food, title আলু', () {
      final r = parseVoiceExpense('আলু ৫০ টাকা');
      expect(r.type, TxType.expense);
      expect(r.amountMinor, 5000);
      expect(r.categoryId, 'food');
      expect(r.title, 'আলু');
    });
    test('bus fare 30 taka -> expense 30.00 Transport', () {
      final r = parseVoiceExpense('bus fare 30 taka');
      expect(r.type, TxType.expense);
      expect(r.amountMinor, 3000);
      expect(r.categoryId, 'transport');
      expect(r.title, 'bus fare');
    });
    test('salary 5000 -> income 5000.00 Salary', () {
      final r = parseVoiceExpense('salary 5000');
      expect(r.type, TxType.income);
      expect(r.amountMinor, 500000);
      expect(r.categoryId, 'salary');
      expect(r.title, 'salary');
    });
    test('বেতন ৫০০০ টাকা পেলাম -> income 5000.00 Salary, title বেতন', () {
      final r = parseVoiceExpense('বেতন ৫০০০ টাকা পেলাম');
      expect(r.type, TxType.income);
      expect(r.amountMinor, 500000);
      expect(r.categoryId, 'salary');
      expect(r.title, 'বেতন');
    });
    test('multipliers: ৫ হাজার / 2 lakh / তিন শত / five thousand', () {
      expect(parseVoiceExpense('বাজার ৫ হাজার টাকা').amountMinor, 500000);
      expect(parseVoiceExpense('বাজার ৫ হাজার টাকা').categoryId, 'food');
      expect(parseVoiceExpense('business 2 lakh taka').amountMinor, 20000000);
      expect(parseVoiceExpense('ওষুধ তিন শত টাকা').amountMinor, 30000);
      expect(parseVoiceExpense('ওষুধ তিন শত টাকা').categoryId, 'health');
      expect(parseVoiceExpense('salary five thousand').amountMinor, 500000);
      expect(parseVoiceExpense('salary five thousand').type, TxType.income);
    });
    test('decimals and commas', () {
      expect(parseVoiceExpense('চা 12.50 taka').amountMinor, 1250);
      expect(parseVoiceExpense('rent bill 1,500 taka').amountMinor, 150000);
      expect(parseVoiceExpense('rent bill 1,500 taka').categoryId, 'bills');
    });
    test('category keywords Bangla + English', () {
      expect(parseVoiceExpense('রিকশা ভাড়া ৪০').categoryId, 'transport');
      expect(parseVoiceExpense('কেনাকাটা ৮০০ টাকা').categoryId, 'shopping');
      expect(parseVoiceExpense('shopping 800').categoryId, 'shopping');
      expect(parseVoiceExpense('বই ৩৫০ টাকা').categoryId, 'education');
      expect(parseVoiceExpense('বিদ্যুৎ বিল ৯০০').categoryId, 'bills');
      expect(parseVoiceExpense('ব্যবসা ২০০০').categoryId, 'business');
      expect(parseVoiceExpense('সিনেমা ৩০০ টাকা').categoryId, 'entertainment');
      expect(parseVoiceExpense('কিছু একটা ১০০').categoryId, 'other');
    });
    test('income words vs expense default', () {
      expect(parseVoiceExpense('আয় ১০০০ টাকা').type, TxType.income);
      expect(parseVoiceExpense('income 1000').type, TxType.income);
      expect(parseVoiceExpense('বাজার ১০০০ টাকা').type, TxType.expense);
    });
    test('no amount -> amountMinor null, title kept for manual edit', () {
      final r = parseVoiceExpense('আলু কিনলাম');
      expect(r.amountMinor, isNull);
      expect(r.hasAmount, isFalse);
      expect(r.title, 'আলু');
      expect(r.categoryId, 'food');
    });
    test('currency-adjacent amount wins over quantity', () {
      final r = parseVoiceExpense('2 kg আলু 50 taka');
      expect(r.amountMinor, 5000);
      expect(r.categoryId, 'food');
    });
  });

  group('voice widgets', () {
    setUpAll(() async {
      await initializeDateFormatting('bn');
      await initializeDateFormatting('en');
    });

    Future<AppController> setup(String lang) async {
      Get.reset();
      final c = AppController(MemoryStore());
      Get.put<AppController>(c, permanent: true);
      await c.load();
      c.lang.value = lang;
      return c;
    }

    Widget app(Widget home, String lang) => GetMaterialApp(
      translations: AppTranslations(),
      locale: lang == 'bn'
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      fallbackLocale: const Locale('bn', 'BD'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: home,
    );

    for (final lang in ['bn', 'en']) {
      testWidgets('mic button on Home and Activity ($lang)', (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await setup(lang);
        await tester.pumpWidget(app(const DashboardView(), lang));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('homeVoiceBtn')), findsOneWidget);
        expect(find.byIcon(Icons.mic_rounded), findsWidgets);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(app(const TransactionsView(), lang));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('activityVoiceBtn')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    Future<void> presentConfirm(
      WidgetTester tester,
      VoiceParseResult parsed,
      String lang,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  key: const Key('openConfirm'),
                  onPressed: () => showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => VoiceConfirmSheet(parsed: parsed),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          lang,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('openConfirm')));
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('confirm sheet saves through controller, totals update', (
      tester,
    ) async {
      final c = await setup('bn');
      final parsed = parseVoiceExpense('আলু ৫০ টাকা');
      await presentConfirm(tester, parsed, 'bn');
      expect(find.byKey(const Key('voiceConfirmHeard')), findsOneWidget);
      expect(find.text('আলু ৫০ টাকা'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('voiceConfirmSave')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('voiceConfirmSave')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.aliveTxs.length, 1);
      expect(c.aliveTxs.single.title, 'আলু');
      expect(c.aliveTxs.single.amountMinor, 5000);
      expect(c.aliveTxs.single.categoryId, 'food');
      expect(c.totals.expense, 5000);
      expect(c.totals.balance, -5000);
      // Let the saved snackbar finish so no ticker leaks past the test.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    });

    testWidgets('confirm sheet blocks save without amount, then manual save', (
      tester,
    ) async {
      final c = await setup('en');
      final parsed = parseVoiceExpense('potato');
      await presentConfirm(tester, parsed, 'en');
      expect(find.byKey(const Key('voiceNoAmountHint')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('voiceConfirmSave')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('voiceConfirmSave')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.aliveTxs, isEmpty, reason: 'no auto/invalid save');
      await tester.ensureVisible(find.byKey(const Key('voiceAmountField')));
      await tester.enterText(find.byKey(const Key('voiceAmountField')), '75');
      await tester.ensureVisible(find.byKey(const Key('voiceConfirmSave')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('voiceConfirmSave')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.aliveTxs.single.amountMinor, 7500);
      expect(c.aliveTxs.single.title, 'potato');
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    });
  });

  group('voice recognizer guards (v16 deep fix)', () {
    final src = File('lib/modules/voice/voice_entry.dart').readAsStringSync();
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    test('manifest has RECORD_AUDIO and RecognitionService query', () {
      expect(manifest, contains('android.permission.RECORD_AUDIO'));
      expect(manifest, contains('android.speech.RecognitionService'));
    });
    test('locales() is time-boxed so the mic cannot hang on starting', () {
      expect(src, contains('.locales().timeout('));
      expect(src, isNot(contains('systemLocale()')));
    });
    test('no bluetooth permission request, cancelOnError false', () {
      expect(src, contains('SpeechToText.androidNoBluetooth'));
      expect(src, contains('cancelOnError: false'));
      expect(src, contains('partialResults: true'));
    });
    test('locale candidates fall back bn -> system -> en -> default', () {
      final c = voiceLocaleCandidates(
        lang: 'bn',
        availableIds: const [],
        systemLocaleId: 'en_US',
      );
      expect(c.first, 'bn_BD');
      expect(c, contains('en_US'));
      expect(c.last, isNull);
    });
  });
}
