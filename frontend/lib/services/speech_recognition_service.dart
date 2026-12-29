import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Manages on-demand voice command recognition with explicit user activation
/// and graceful handling of mic permission denials or unsupported locales.
class SpeechRecognitionService {
  SpeechRecognitionService({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;

  bool get isListening => _speech.isListening;

  Future<bool> ensureInitialized({
    ValueChanged<String>? onError,
    ValueChanged<String>? onStatus,
  }) async {
    if (_initialized) return true;
    try {
      _initialized = await _speech.initialize(
        onError: (err) => onError?.call(err.errorMsg),
        onStatus: onStatus,
      );
      return _initialized;
    } on MissingPluginException {
      onError?.call('Speech recognition is unavailable on this platform.');
      return false;
    } catch (_) {
      onError?.call('Microphone permission denied or speech service unavailable.');
      return false;
    }
  }

  Future<void> startListening({
    required ValueChanged<String> onFinalResult,
    ValueChanged<String>? onPartialResult,
    ValueChanged<String>? onError,
    String languageCode = 'en',
  }) async {
    final ready = await ensureInitialized(onError: onError);
    if (!ready) return;

    final localeId = languageCode == 'hi' ? 'hi_IN' : 'en_IN';
    try {
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.confirmation,
          partialResults: true,
          localeId: localeId,
        ),
        onResult: (result) {
          if (result.finalResult) {
            onFinalResult(result.recognizedWords);
          } else {
            onPartialResult?.call(result.recognizedWords);
          }
        },
      );
    } on MissingPluginException {
      onError?.call('Speech recognition plugin unavailable.');
    } catch (_) {
      onError?.call('Could not start microphone listening.');
    }
  }

  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
  }
}
