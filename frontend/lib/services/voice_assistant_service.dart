import 'dart:collection';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Manages all Text-to-Speech (TTS) output for Sathi with a non-overlapping FIFO queue,
/// English/Hindi locale support, adjustable speed/volume, pause/resume, and mute controls.
class VoiceAssistantService {
  VoiceAssistantService({FlutterTts? tts}) : _tts = tts ?? FlutterTts() {
    _configureCallbacks();
  }

  final FlutterTts _tts;
  final Queue<String> _queue = Queue<String>();

  bool _isSpeaking = false;
  bool get isSpeaking => _isSpeaking;

  bool _isPaused = false;
  bool get isPaused => _isPaused;

  bool _isMuted = false;
  bool get isMuted => _isMuted;

  String _languageCode = 'en';
  String get languageCode => _languageCode;

  double _speechRate = 0.48;
  double get speechRate => _speechRate;

  double _volume = 1.0;
  double get volume => _volume;

  String? _lastSpokenText;
  String? get lastSpokenText => _lastSpokenText;

  VoidCallback? onSpeakingStateChanged;

  void _configureCallbacks() {
    try {
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        onSpeakingStateChanged?.call();
        _drainQueue();
      });
      _tts.setCancelHandler(() {
        _isSpeaking = false;
        onSpeakingStateChanged?.call();
      });
      _tts.setErrorHandler((_) {
        _isSpeaking = false;
        onSpeakingStateChanged?.call();
        _drainQueue();
      });
    } on MissingPluginException {
      // Ignore in headless tests.
    } catch (_) {}
  }

  Future<void> setLanguage(String code) async {
    _languageCode = code == 'hi' ? 'hi' : 'en';
    try {
      await _tts.setLanguage(_languageCode == 'hi' ? 'hi-IN' : 'en-IN');
    } on MissingPluginException {
      // Ignore in tests.
    } catch (_) {}
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.2, 1.0);
    try {
      await _tts.setSpeechRate(_speechRate);
    } catch (_) {}
  }

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    try {
      await _tts.setVolume(_volume);
    } catch (_) {}
  }

  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    if (muted) {
      await stop();
    }
  }

  /// Enqueues [text] so announcements play sequentially without overlapping.
  Future<void> speak(String text, {bool interrupt = false}) async {
    final cleaned = text.replaceAll('\n', ' ').trim();
    if (cleaned.isEmpty) return;

    _lastSpokenText = cleaned;
    if (_isMuted || _isPaused) return;

    if (interrupt) {
      _queue.clear();
      await stop(clearQueue: false);
    }

    _queue.addLast(cleaned);
    if (!_isSpeaking) {
      await _drainQueue();
    }
  }

  Future<void> repeatLast() async {
    final last = _lastSpokenText;
    if (last != null && last.isNotEmpty) {
      await speak(last, interrupt: true);
    }
  }

  Future<void> pause() async {
    _isPaused = true;
    await stop(clearQueue: false);
  }

  Future<void> resume() async {
    _isPaused = false;
    if (!_isSpeaking) {
      await _drainQueue();
    }
  }

  Future<void> stop({bool clearQueue = true}) async {
    if (clearQueue) _queue.clear();
    _isSpeaking = false;
    try {
      await _tts.stop();
    } on MissingPluginException {
      // Ignore in tests.
    } catch (_) {}
    onSpeakingStateChanged?.call();
  }

  Future<void> _drainQueue() async {
    if (_isMuted || _isPaused || _isSpeaking || _queue.isEmpty) return;

    final next = _queue.removeFirst();
    _isSpeaking = true;
    onSpeakingStateChanged?.call();

    try {
      await _tts.setLanguage(_languageCode == 'hi' ? 'hi-IN' : 'en-IN');
      await _tts.setSpeechRate(_speechRate);
      await _tts.setVolume(_volume);
      await _tts.speak(next);
    } on MissingPluginException {
      _isSpeaking = false;
      onSpeakingStateChanged?.call();
    } catch (_) {
      _isSpeaking = false;
      onSpeakingStateChanged?.call();
    }
  }

  void dispose() {
    _queue.clear();
    _tts.stop().catchError((_) => null);
  }
}
