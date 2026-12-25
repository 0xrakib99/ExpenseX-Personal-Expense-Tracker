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

    test('Bangla not listed: bn_BD, then English, system, default', () {
      final c = voiceLocaleCandidates(
        lang: 'bn',
        availableIds: ['en_US'],
        systemLocaleId: 'en_GB',
      );
      expect(c, ['bn_BD', 'en_US', 'en_GB', null]);
    });

    test('English: en_US first, then Bangla, system, default', () {
      final c = voiceLocaleCandidates(
        lang: 'en',
        availableIds: ['bn_BD', 'en_GB', 'en_US'],
        systemLocaleId: 'bn_BD',
      );
      expect(c, ['en_US', 'en_GB', 'bn_BD', null]);
    });

    test('no locales listed: explicit bn_BD then en_US then default', () {
      // v16 bug: this chain was [bn_BD, null], so a phone without a
      // Bangla voice pack never tried English and dead-ended.
      final c = voiceLocaleCandidates(lang: 'bn', availableIds: const []);
      expect(c, ['bn_BD', 'en_US', null]);
      final e = voiceLocaleCandidates(lang: 'en', availableIds: const []);
      expect(e, ['en_US', 'bn_BD', null]);
      final a = voiceLocaleCandidates(
        lang: 'bn',
        availableIds: const [],
        systemLocaleId: 'bn_BD',
      );
      expect(a, ['bn_BD', 'en_US', null]);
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
      expect(voiceErrorShouldTryNextLocale('error_client'), isTrue);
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
        'voiceLangAuto',
        'voiceLangLabel',
        'voiceLocaleFallback',
        'voiceNative',
      ]) {
        expect(keys['bn_BD']![k], isNotEmpty, reason: 'bn $k');
        expect(keys['en_US']![k], isNotEmpty, reason: 'en $k');
      }
    });
  });

  group('native voice fallback language', () {
    test('auto follows app language', () {
      expect(nativeVoiceLanguage('auto', 'bn'), 'bn-BD');
      expect(nativeVoiceLanguage('auto', 'en'), 'en-US');
    });
    test('explicit preference wins', () {
      expect(nativeVoiceLanguage('en', 'bn'), 'en-US');
      expect(nativeVoiceLanguage('bn', 'en'), 'bn-BD');
    });
  });
}
