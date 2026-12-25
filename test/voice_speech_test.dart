import 'package:expensex/app/services/translations.dart';
import 'package:expensex/modules/voice/voice_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('voice locale candidates', () {
    test('Bangla: bn_BD first, then bn, system, English, default', () {
      final c = voiceLocaleCandidates(
        lang: 'bn',
        availableIds: ['en_US', 'bn_IN', 'bn_BD', 'hi_IN'],
        systemLocaleId: 'en_US',
      );
      expect(c, ['bn_BD', 'bn_IN', 'en_US', null]);
    });

    test('Bangla not listed: still asks bn_BD once, then system', () {
      final c = voiceLocaleCandidates(
        lang: 'bn',
        availableIds: ['en_US'],
        systemLocaleId: 'en_GB',
      );
      expect(c, ['bn_BD', 'en_GB', 'en_US', null]);
    });

    test('English: en_US first, then system, Bangla, default', () {
      final c = voiceLocaleCandidates(
        lang: 'en',
        availableIds: ['bn_BD', 'en_GB', 'en_US'],
        systemLocaleId: 'bn_BD',
      );
      expect(c, ['en_US', 'en_GB', 'bn_BD', null]);
    });

    test('no locales at all still gives a usable chain', () {
      final c = voiceLocaleCandidates(lang: 'bn', availableIds: const []);
      expect(c, ['bn_BD', null]);
    });
  });

  group('voice error mapping', () {
    test('specific messages per error code', () {
      expect(
        voiceErrorTranslationKey('error_permission'),
        'voicePermissionDenied',
      );
      expect(
        voiceErrorTranslationKey('error_insufficient_permissions'),
        'voicePermissionDenied',
      );
      expect(
        voiceErrorTranslationKey('error_language_not_supported'),
        'voiceLanguageUnavailable',
      );
      expect(
        voiceErrorTranslationKey('error_language_unavailable'),
        'voiceLanguageUnavailable',
      );
      expect(voiceErrorTranslationKey('error_network'), 'voiceNetworkError');
      expect(
        voiceErrorTranslationKey('error_network_timeout'),
        'voiceNetworkError',
      );
      expect(voiceErrorTranslationKey('error_recognizer_busy'), 'voiceMicBusy');
      expect(voiceErrorTranslationKey('error_audio'), 'voiceMicBusy');
      expect(voiceErrorTranslationKey('error_no_match'), 'voiceNoSpeech');
      expect(voiceErrorTranslationKey('error_speech_timeout'), 'voiceNoSpeech');
      expect(voiceErrorTranslationKey('error_client'), 'voiceUnavailable');
    });

    test('language errors try next locale, busy auto-retries', () {
      expect(
        voiceErrorShouldTryNextLocale('error_language_not_supported'),
        isTrue,
      );
      expect(voiceErrorShouldTryNextLocale('error_no_match'), isFalse);
      expect(voiceErrorShouldAutoRetry('error_recognizer_busy'), isTrue);
      expect(voiceErrorShouldAutoRetry('error_network'), isFalse);
    });

    test('new error keys exist in Bangla and English', () {
      final keys = AppTranslations().keys;
      for (final k in [
        'voiceNetworkError',
        'voiceLanguageUnavailable',
        'voiceMicBusy',
        'voicePermissionDenied',
        'voiceNoSpeech',
      ]) {
        expect(keys['bn_BD']![k], isNotEmpty, reason: 'bn $k');
        expect(keys['en_US']![k], isNotEmpty, reason: 'en $k');
      }
    });
  });
}
