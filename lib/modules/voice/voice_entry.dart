import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/models/models.dart';
import '../../app/services/voice_parser.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common_widgets.dart';
import '../transactions/transactions_view.dart';

/// Clear pill mic button used on Home and Activity. Sits in the page body,
/// never overlapping the FAB or the bottom navigation.
class VoiceMicButton extends StatelessWidget {
  const VoiceMicButton({super.key, required this.buttonKey, this.dark = false});
  final Key buttonKey;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    // Read an observable synchronously so language switches rebuild us.
    Get.find<AppController>().lang.value;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        key: buttonKey,
        onPressed: () {
          HapticFeedback.mediumImpact();
          startVoiceEntry(context);
        },
        icon: const Icon(Icons.mic_rounded, size: 22),
        label: Text(
          'voiceAdd'.tr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.lime,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}

/// Full flow: listen -> parse -> confirm/edit sheet -> save through the
/// existing controller path. Never auto-saves.
Future<void> startVoiceEntry(BuildContext context) async {
  _VoiceOutcome? result;
  try {
    result = await showModalBottomSheet<_VoiceOutcome>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _VoiceListeningSheet(),
    );
  } catch (e) {
    // Never fail silently: the tap must always produce visible feedback.
    Get.snackbar('ExpenseX', '${'voiceUnavailable'.tr} ($e)');
    return;
  }
  if (result == null || !context.mounted) return;
  if (result.manual) {
    await Get.to(() => const TxFormView());
    return;
  }
  final heard = result.text?.trim() ?? '';
  final parsed = parseVoiceExpense(heard);
  await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => VoiceConfirmSheet(parsed: parsed),
  );
}

class _VoiceOutcome {
  const _VoiceOutcome({this.text, this.manual = false});
  final String? text;
  final bool manual;
}

/// Locale candidates in the order they should be tried. Bangla first
/// (bn_BD, then any bn*), then the phone system locale, then English,
/// then null (device default). If the recognizer rejects one language
/// (missing voice pack), the next candidate is tried automatically
/// instead of showing an error straight away.
List<String?> voiceLocaleCandidates({
  required String lang,
  required List<String> availableIds,
  String? systemLocaleId,
}) {
  String norm(String id) => id.toLowerCase().replaceAll('-', '_');
  final out = <String?>[];
  final seen = <String>{};
  void add(String? id) {
    final key = id == null ? '<default>' : norm(id);
    if (seen.add(key)) out.add(id);
  }

  void addExact(String wanted) {
    for (final id in availableIds) {
      if (norm(id) == wanted) add(id);
    }
  }

  void addPrefix(String prefix) {
    for (final id in availableIds) {
      if (norm(id).startsWith(prefix)) add(id);
    }
  }

  // Always ask for bn_BD and en_US explicitly, listed or not: when
  // locales() times out the list is empty, and the old chain was just
  // [bn_BD, null] -- English was never tried, so a phone without a
  // Bangla voice pack dead-ended with "language not found" (v16 bug).
  void bangla() {
    addExact('bn_bd');
    add('bn_BD');
    addPrefix('bn');
  }

  void english() {
    addExact('en_us');
    add('en_US');
    addPrefix('en');
  }

  if (lang == 'en') {
    english();
    bangla();
  } else {
    // 'bn' and 'auto' (app language Bangla) both try Bangla first,
    // then fall back to English automatically.
    bangla();
    english();
  }
  add(systemLocaleId);
  add(null);
  return out;
}

/// Specific, honest error message per recognizer error code.
String voiceErrorTranslationKey(String errorMsg) {
  final e = errorMsg.toLowerCase();
  if (e.contains('permission') || e.contains('insufficient')) {
    return 'voicePermissionDenied';
  }
  if (e.contains('language')) return 'voiceLanguageUnavailable';
  if (e.contains('network')) return 'voiceNetworkError';
  if (e.contains('busy') || e.contains('audio')) return 'voiceMicBusy';
  if (e.contains('no_match') || e.contains('speech_timeout')) {
    return 'voiceNoSpeech';
  }
  return 'voiceUnavailable';
}

/// Language-pack errors mean: try the next locale candidate.
bool voiceErrorShouldTryNextLocale(String errorMsg) {
  final e = errorMsg.toLowerCase();
  // Some OEM recognizers report a missing language pack as a generic
  // client error; trying the next locale is harmless either way.
  return e.contains('language') || e.contains('client');
}

/// Busy recognizer usually clears after a short wait: retry once.
bool voiceErrorShouldAutoRetry(String errorMsg) =>
    errorMsg.toLowerCase().contains('busy');

/// Language tag for the native Android RecognizerIntent fallback
/// (Google voice dialog), which bypasses the speech plugin entirely.
String nativeVoiceLanguage(String pref, String appLang) {
  final lang = pref == 'auto' ? appLang : pref;
  return lang == 'en' ? 'en-US' : 'bn-BD';
}

enum _ListenState { starting, listening, error }

class _VoiceListeningSheet extends StatefulWidget {
  const _VoiceListeningSheet();
  @override
  State<_VoiceListeningSheet> createState() => _VoiceListeningSheetState();
}

class _VoiceListeningSheetState extends State<_VoiceListeningSheet> {
  SpeechToText _speech = SpeechToText();
  _ListenState _state = _ListenState.starting;
  String _heard = '';
  String _errorKey = 'voiceUnavailable';
  String _errorDetail = '';
  List<String?> _candidates = const [null];
  int _attempt = 0;
  bool _autoRetried = false;
  bool _finished = false;
  bool _transitioning = false;
  double _soundLevel = 0;
  DateTime? _listenStartedAt;
  String _debug = 'sheet_opened';
  bool _nativeRunning = false;
  bool _nativeTried = false;
  bool _onDevicePass = true;
  bool _nativeOnlineTried = false;

  void _setDebug(String step) {
    _debug = step;
    if (mounted) setState(() {});
  }

  bool get _localeFallback => _attempt > 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  Future<void> _start({bool fresh = false}) async {
    if (!mounted) return;
    if (fresh) {
      // A brand-new recognizer instance re-requests microphone
      // permission and clears a stuck/busy recognizer on retry.
      await _speech.cancel();
      _speech = SpeechToText();
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
    }
    setState(() {
      _state = _ListenState.starting;
      _heard = '';
      _errorDetail = '';
      _finished = false;
      _attempt = 0;
      _autoRetried = false;
      _onDevicePass = true;
      _nativeOnlineTried = false;
      _soundLevel = 0;
    });
    _setDebug('initializing_recognizer');
    bool available = false;
    try {
      // Timeout: on Rakib's phone initialize() can hang forever, which
      // looked like "mic tap does nothing" (v17 report).
      available = await _speech
          .initialize(
            onError: _onError,
            onStatus: _onStatus,
            // No Bluetooth headset support: without this the plugin also
            // requests BLUETOOTH_CONNECT, which is not in the manifest.
            options: [SpeechToText.androidNoBluetooth],
            finalTimeout: const Duration(seconds: 3),
          )
          .timeout(const Duration(seconds: 4));
    } catch (e) {
      available = false;
      _setDebug('initialize_failed: $e');
    }
    if (!mounted) return;
    if (!available) {
      var hasPermission = true;
      try {
        hasPermission = await _speech.hasPermission.timeout(
          const Duration(seconds: 2),
        );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _state = _ListenState.error;
        _errorKey = hasPermission
            ? 'voiceUnavailable'
            : 'voicePermissionDenied';
        _errorDetail = hasPermission
            ? 'recognizer_not_available'
            : 'microphone_permission_denied';
      });
      // Plugin path is dead on this phone: go straight to the native
      // Google voice dialog instead of leaving a dead sheet.
      if (!_nativeTried) await _nativeVoice(auto: true);
      return;
    }
    _setDebug('recognizer_ready_loading_locales');
    _candidates = await _loadCandidates();
    if (!mounted) return;
    await _listenAttempt();
  }

  Future<List<String?>> _loadCandidates() async {
    final c = Get.find<AppController>();
    final pref = c.voiceLang.value;
    final lang = pref == 'auto' ? c.lang.value : pref;
    List<String> ids = const [];
    // Do NOT await locales() without a timeout: on Android 13+ the
    // plugin's locales() can never answer (on-device check with no
    // result callback), which left the sheet stuck on "starting"
    // and the mic never listened. Time out fast and fall back to
    // asking the recognizer for bn_BD / en_US directly.
    try {
      ids = (await _speech.locales().timeout(
        const Duration(milliseconds: 700),
      )).map((l) => l.localeId).toList();
    } catch (_) {}
    final systemId = WidgetsBinding.instance.platformDispatcher.locale
        .toLanguageTag()
        .replaceAll('-', '_');
    return voiceLocaleCandidates(
      lang: lang,
      availableIds: ids,
      systemLocaleId: systemId,
    );
  }

  Future<void> _listenAttempt() async {
    if (!mounted || _finished) return;
    setState(() {
      _state = _ListenState.listening;
      _soundLevel = 0;
    });
    _listenStartedAt = DateTime.now();
    _setDebug(
      'listening_${_onDevicePass ? 'offline' : 'online'}_attempt_${_attempt + 1}:${_candidates[_attempt] ?? 'default'}',
    );
    try {
      final started = await _speech
          .listen(
            onResult: _onResult,
            onSoundLevelChange: (level) {
              if (!mounted || _state != _ListenState.listening) return;
              final v = ((level + 2) / 12).clamp(0.0, 1.0);
              if ((v - _soundLevel).abs() > 0.04) {
                setState(() => _soundLevel = v);
              }
            },
            listenOptions: SpeechListenOptions(
              partialResults: true,
              cancelOnError: false,
              // Offline first: on-device recognition, no internet needed
              // (needs the Bangla/English voice pack on the phone).
              onDevice: _onDevicePass,
              listenMode: ListenMode.dictation,
              localeId: _candidates[_attempt],
              listenFor: const Duration(seconds: 30),
              pauseFor: const Duration(seconds: 6),
            ),
          )
          .timeout(const Duration(seconds: 6));
      if (!started && mounted && !_finished && _heard.isEmpty) {
        await _tryNextLocaleOrError('voiceMicBusy', 'listen_not_started');
      }
    } catch (e) {
      _setDebug('listen_failed: $e');
      if (mounted && _heard.isEmpty) {
        await _tryNextLocaleOrError('voiceUnavailable', 'listen_failed');
      }
    }
  }

  /// Move to the next locale candidate, or show the error when no
  /// candidate is left.
  Future<void> _tryNextLocaleOrError(String key, String detail) async {
    // onError and onStatus(done) can both fire for one failure; only
    // the first may move to the next locale.
    if (_transitioning || _finished) return;
    _transitioning = true;
    // cancelOnError is false, so clear the recognizer ourselves
    // before the next attempt or it stays "busy".
    try {
      await _speech.cancel();
    } catch (_) {}
    if (_attempt + 1 < _candidates.length) {
      _attempt++;
      if (!mounted) return;
      setState(() => _state = _ListenState.starting);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      _transitioning = false;
      if (!mounted || _finished) return;
      await _listenAttempt();
    } else if (mounted && _onDevicePass && !_finished) {
      // Offline/on-device failed for every locale (voice pack may be
      // missing): one online pass before the native dialog.
      _onDevicePass = false;
      _attempt = 0;
      _transitioning = false;
      _setDebug('offline_failed_trying_online');
      setState(() => _state = _ListenState.starting);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (mounted && !_finished) await _listenAttempt();
    } else if (mounted) {
      _transitioning = false;
      setState(() {
        _state = _ListenState.error;
        _errorKey = key;
        _errorDetail = detail;
      });
      if (!_nativeTried && !_finished) await _nativeVoice(auto: true);
    }
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted || _finished) return;
    setState(() => _heard = result.recognizedWords);
    if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
      _finish(result.recognizedWords);
    }
  }

  void _onStatus(String status) {
    if (!mounted || _finished) return;
    _setDebug('recognizer_status: $status');
    if ((status == 'done' || status == 'notListening') &&
        _state == _ListenState.listening) {
      if (_heard.trim().isNotEmpty) {
        _finish(_heard);
      } else if (status == 'done') {
        // Recognizer ended almost immediately with nothing heard:
        // usually the locale was rejected, so try the next one.
        final started = _listenStartedAt;
        final quick =
            started != null &&
            DateTime.now().difference(started) <
                const Duration(milliseconds: 1800);
        if (quick && _attempt + 1 < _candidates.length) {
          _tryNextLocaleOrError('voiceNoSpeech', 'ended_immediately');
        } else {
          setState(() {
            _state = _ListenState.error;
            _errorKey = 'voiceNoSpeech';
            _errorDetail = '';
          });
        }
      }
    }
  }

  void _onError(SpeechRecognitionError error) {
    if (!mounted || _finished) return;
    if (_heard.trim().isNotEmpty) {
      _finish(_heard);
      return;
    }
    final msg = error.errorMsg;
    _setDebug('recognizer_error: $msg');
    if (voiceErrorShouldTryNextLocale(msg)) {
      _tryNextLocaleOrError(voiceErrorTranslationKey(msg), msg);
      return;
    }
    if (voiceErrorShouldAutoRetry(msg) && !_autoRetried) {
      _autoRetried = true;
      setState(() => _state = _ListenState.starting);
      Future<void>.delayed(const Duration(milliseconds: 800), () {
        if (mounted && !_finished) _listenAttempt();
      });
      return;
    }
    _speech.cancel();
    setState(() {
      _state = _ListenState.error;
      _errorKey = voiceErrorTranslationKey(msg);
      _errorDetail = msg;
    });
  }

  void _finish(String text) {
    if (_finished || !mounted) return;
    _finished = true;
    _speech.stop();
    Navigator.of(context).pop(_VoiceOutcome(text: text));
  }

  /// Native Android RecognizerIntent (Google voice dialog) via
  /// MainActivity. Bypasses the speech plugin, so it still works when
  /// the plugin hangs or the Bangla pack is missing in-app.
  Future<void> _nativeVoice({
    bool auto = false,
    bool preferOffline = true,
  }) async {
    if (_nativeRunning || _finished || !mounted) return;
    _nativeRunning = true;
    _nativeTried = true;
    try {
      await _speech.cancel();
    } catch (_) {}
    final c = Get.find<AppController>();
    final language = nativeVoiceLanguage(c.voiceLang.value, c.lang.value);
    _setDebug(
      'native_voice_${preferOffline ? 'offline' : 'online'}_launching:$language',
    );
    setState(() => _state = _ListenState.starting);
    try {
      final res = await const MethodChannel('expensex/voice')
          .invokeMapMethod<String, dynamic>('recognize', {
            'language': language,
            'prompt': 'voiceHint'.tr,
            'preferOffline': preferOffline,
          });
      if (!mounted || _finished) return;
      final text = (res?['text'] as String?)?.trim() ?? '';
      final status = res?['status'] as String? ?? 'unknown';
      _setDebug('native_voice_result:$status');
      if (text.isNotEmpty) {
        _finish(text);
        return;
      }
      // Offline pack missing/no match: one online native retry.
      // 'cancelled' means the user closed it - never relaunch then.
      if (preferOffline &&
          !_nativeOnlineTried &&
          (status == 'no_match' ||
              status == 'unavailable' ||
              status == 'error')) {
        _nativeOnlineTried = true;
        _nativeRunning = false;
        await _nativeVoice(auto: auto, preferOffline: false);
        return;
      }
      setState(() {
        _state = _ListenState.error;
        _errorKey = status == 'unavailable'
            ? 'voiceUnavailable'
            : 'voiceNoSpeech';
        _errorDetail = 'native_$status';
      });
    } catch (e) {
      if (!mounted || _finished) return;
      _setDebug('native_voice_failed: $e');
      setState(() {
        _state = _ListenState.error;
        _errorKey = 'voiceUnavailable';
        _errorDetail = 'native_failed';
      });
    } finally {
      _nativeRunning = false;
    }
  }

  Future<void> _openAppSettings() async {
    try {
      await const MethodChannel(
        'expensex/settings',
      ).invokeMethod<void>('openAppSettings');
    } catch (_) {}
  }

  Future<void> _stopAndUse() async {
    await _speech.stop();
    if (_heard.trim().isNotEmpty) {
      _finish(_heard);
    } else if (mounted) {
      setState(() {
        _state = _ListenState.error;
        _errorKey = 'voiceNoSpeech';
        _errorDetail = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: const Key('voiceMicCircle'),
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _state == _ListenState.error
                    ? scheme.errorContainer
                    : AppTheme.lime.withValues(alpha: .25),
              ),
              child: Icon(
                _state == _ListenState.error
                    ? Icons.mic_off_rounded
                    : Icons.mic_rounded,
                size: 38,
                color: _state == _ListenState.error
                    ? scheme.onErrorContainer
                    : scheme.onSurface,
              ),
            ),
            const SizedBox(height: 14),
            Obx(() {
              final pref = c.voiceLang.value;
              c.lang.value;
              return SegmentedButton<String>(
                key: const Key('voiceLangSelector'),
                segments: [
                  ButtonSegment(value: 'auto', label: Text('voiceLangAuto'.tr)),
                  const ButtonSegment(value: 'bn', label: Text('বাংলা')),
                  const ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {pref},
                onSelectionChanged: (s) async {
                  await c.setVoiceLang(s.first);
                  if (mounted) _start(fresh: true);
                },
              );
            }),
            const SizedBox(height: 16),
            Text(
              _state == _ListenState.error
                  ? _errorKey.tr
                  : (_state == _ListenState.starting
                        ? 'voiceStarting'.tr
                        : 'voiceListening'.tr),
              key: const Key('voiceStatusText'),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (_state == _ListenState.listening) ...[
              const SizedBox(height: 12),
              // Live mic level so it is clear the phone can hear.
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  key: const Key('voiceSoundLevel'),
                  value: _soundLevel,
                  minHeight: 8,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: AppTheme.lime,
                ),
              ),
            ],
            if (_state == _ListenState.error && _errorDetail.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                _errorDetail,
                key: const Key('voiceErrorDetail'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurface.withValues(alpha: .5),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Obx(() {
              // Read observables synchronously BEFORE the ternary: while
              // nothing has been heard yet the hint branch must still track
              // hideBalance/lang, otherwise GetX throws "improper use of a
              // GetX" the moment the mic is tapped (v13 bug).
              final hidden = c.hideBalance.value;
              c.lang.value;
              return Text(
                _heard.isEmpty
                    ? 'voiceHint'.tr
                    : maskDigitsInText(_heard, hidden),
                key: const Key('voiceHeardText'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: _heard.isEmpty ? 13.5 : 17,
                  color: scheme.onSurface.withValues(alpha: .65),
                ),
              );
            }),
            if (_localeFallback && _state != _ListenState.error) ...[
              const SizedBox(height: 8),
              Text(
                'voiceLocaleFallback'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurface.withValues(alpha: .55),
                ),
              ),
            ],
            const SizedBox(height: 22),
            if (_state == _ListenState.listening) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('voiceStopBtn'),
                  onPressed: _stopAndUse,
                  icon: const Icon(Icons.stop_rounded),
                  label: Text('voiceStop'.tr),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_state == _ListenState.error) ...[
              if (_errorKey == 'voicePermissionDenied') ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('voiceOpenSettingsBtn'),
                    onPressed: _openAppSettings,
                    icon: const Icon(Icons.settings_rounded),
                    label: Text('voiceOpenSettings'.tr),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('voiceRetryBtn'),
                  onPressed: () => _start(fresh: true),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text('voiceTryAgain'.tr),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('voiceManualBtn'),
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(const _VoiceOutcome(manual: true)),
                  icon: const Icon(Icons.edit_rounded),
                  label: Text('voiceManualAdd'.tr),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('voiceNativeBtn'),
                onPressed: _nativeRunning ? null : () => _nativeVoice(),
                icon: const Icon(Icons.record_voice_over_rounded),
                label: Text('voiceNative'.tr),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _debug,
              key: const Key('voiceDebugStatus'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                color: scheme.onSurface.withValues(alpha: .45),
              ),
            ),
            TextButton(
              key: const Key('voiceCancelBtn'),
              onPressed: () {
                _speech.cancel();
                Navigator.of(context).pop();
              },
              child: Text('cancel'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirm / edit sheet shown after recognition. Nothing is saved until the
/// user taps Save; every field stays editable, including when no amount was
/// heard (manual fallback with the heard text kept on screen).
class VoiceConfirmSheet extends StatefulWidget {
  const VoiceConfirmSheet({super.key, required this.parsed});
  final VoiceParseResult parsed;
  @override
  State<VoiceConfirmSheet> createState() => _VoiceConfirmSheetState();
}

class _VoiceConfirmSheetState extends State<VoiceConfirmSheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.parsed.title);
  late final _amount = TextEditingController(
    text: widget.parsed.amountMinor == null
        ? ''
        : _trimAmount(widget.parsed.amountMinor!),
  );
  late TxType _type = widget.parsed.type;
  late String _category = widget.parsed.categoryId;
  bool _saving = false;

  static String _trimAmount(int minor) {
    final v = minor / 100;
    return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final c = Get.find<AppController>();
    final now = DateTime.now();
    await c.saveTx(
      Tx(
        id: newId('tx'),
        type: _type,
        amountMinor: parseAmountMinor(_amount.text)!,
        categoryId: _category,
        title: _title.text.trim(),
        date: now,
        updatedAt: now,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
    Get.snackbar('ExpenseX', 'saved'.tr);
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.92,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'voiceConfirmTitle'.tr,
                    key: const Key('voiceConfirmTitle'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: .55,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.mic_rounded, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Obx(() {
                            // Same guard as the listening sheet: read the
                            // observables before the ternary so an empty
                            // heard text cannot trigger GetX improper use.
                            final hidden = c.hideBalance.value;
                            c.lang.value;
                            return Text(
                              widget.parsed.heardText.isEmpty
                                  ? 'voiceNoSpeech'.tr
                                  : maskDigitsInText(
                                      widget.parsed.heardText,
                                      hidden,
                                    ),
                              key: const Key('voiceConfirmHeard'),
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  if (!widget.parsed.hasAmount) ...[
                    const SizedBox(height: 10),
                    Text(
                      'voiceNoAmount'.tr,
                      key: const Key('voiceNoAmountHint'),
                      style: TextStyle(color: scheme.error, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SegmentedButton<TxType>(
                    key: const Key('voiceTypeToggle'),
                    segments: [
                      ButtonSegment(
                        value: TxType.expense,
                        label: Text('expense'.tr),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      ButtonSegment(
                        value: TxType.income,
                        label: Text('income'.tr),
                        icon: const Icon(Icons.arrow_downward),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (s) => setState(() => _type = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('voiceTitleField'),
                    controller: _title,
                    decoration: InputDecoration(
                      labelText: 'title'.tr,
                      prefixIcon: const Icon(Icons.title),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'titleRequired'.tr
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('voiceAmountField'),
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'amount'.tr,
                      prefixIcon: const Icon(Icons.payments_outlined),
                    ),
                    validator: (v) => parseAmountMinor(v ?? '') == null
                        ? 'amountInvalid'.tr
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Obx(() {
                    final cats = c.aliveCategories;
                    final lang = c.lang.value;
                    if (!cats.any((e) => e.id == _category) &&
                        cats.isNotEmpty) {
                      _category = cats.any((e) => e.id == 'other')
                          ? 'other'
                          : cats.first.id;
                    }
                    return DropdownButtonFormField<String>(
                      key: const Key('voiceCategoryDropdown'),
                      initialValue: _category,
                      decoration: InputDecoration(labelText: 'category'.tr),
                      items: cats
                          .map(
                            (cat) => DropdownMenuItem(
                              value: cat.id,
                              child: Row(
                                children: [
                                  Icon(
                                    categoryIcon(cat.iconKey),
                                    color: Color(cat.colorValue),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(cat.name(lang)),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _category = v!),
                    );
                  }),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('voiceConfirmCancel'),
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(false),
                          child: Text('cancel'.tr),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          key: const Key('voiceConfirmSave'),
                          onPressed: _saving ? null : _save,
                          icon: const Icon(Icons.check_rounded),
                          label: Text('save'.tr),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
