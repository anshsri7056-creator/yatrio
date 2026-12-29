import 'dart:collection';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Priority levels for Sathi's non-overlapping voice queue.
enum VoicePriority {
  low,
  normal,
  high,
}

class _QueuedUtterance {
  const _QueuedUtterance(this.text, this.priority);

  final String text;
  final VoicePriority priority;
}

/// Priority-based Text-to-Speech engine for Sathi with duplicate suppression,
/// English/Hindi support, configurable speech speed, pause/resume, and mute.
class SathiVoiceService {
  SathiVoiceService({
    FlutterTts? tts,
    this.duplicateCooldown = const Duration(seconds: 20),
  }) : _tts = tts ?? FlutterTts() {
    _configureCallbacks();
  }

  final FlutterTts _tts;
  final Duration duplicateCooldown;
  final ListQueue<_QueuedUtterance> _queue = ListQueue<_QueuedUtterance>();
  final Map<String, DateTime> _recentPhrases = <String, DateTime>{};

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

  VoicePriority? _activePriority;
  String? _lastSpokenText;
  String? get lastSpokenText => _lastSpokenText;

  VoidCallback? onSpeakingStateChanged;

  void _configureCallbacks() {
    try {
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        _activePriority = null;
        onSpeakingStateChanged?.call();
        _drainQueue();
      });
      _tts.setCancelHandler(() {
        _isSpeaking = false;
        _activePriority = null;
        onSpeakingStateChanged?.call();
      });
      _tts.setErrorHandler((_) {
        _isSpeaking = false;
        _activePriority = null;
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
    } catch (_) {}
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.25, 1.0);
    try {
      await _tts.setSpeechRate(_speechRate);
    } catch (_) {}
  }

  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    if (muted) {
      await stop();
    }
  }

  /// Enqueues [text] with [priority], preventing duplicate announcements
  /// and ensuring low-priority messages never interrupt high-priority ones.
  Future<void> enqueue(
    String text, {
    VoicePriority priority = VoicePriority.normal,
    bool allowDuplicate = false,
  }) async {
    final cleaned = text.replaceAll('\n', ' ').trim();
    if (cleaned.isEmpty) return;

    final now = DateTime.now();
    if (!allowDuplicate) {
      final lastAt = _recentPhrases[cleaned];
      if (lastAt != null && now.difference(lastAt) < duplicateCooldown) {
        return;
      }
      _recentPhrases[cleaned] = now;
    }

    _lastSpokenText = cleaned;
    if (_isMuted || _isPaused) return;

    // Only interrupt active speech when a high-priority instruction arrives
    // during a lower-priority utterance.
    if (priority == VoicePriority.high &&
        _isSpeaking &&
        _activePriority != VoicePriority.high) {
      await stop(clearQueue: false);
      _queue.addFirst(_QueuedUtterance(cleaned, priority));
    } else if (priority == VoicePriority.high) {
      _queue.addFirst(_QueuedUtterance(cleaned, priority));
    } else {
      _queue.addLast(_QueuedUtterance(cleaned, priority));
    }

    if (!_isSpeaking) {
      await _drainQueue();
    }
  }

  Future<void> repeatLast() async {
    final last = _lastSpokenText;
    if (last != null && last.isNotEmpty) {
      await enqueue(last, priority: VoicePriority.high, allowDuplicate: true);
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
    _activePriority = null;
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
    _activePriority = next.priority;
    onSpeakingStateChanged?.call();

    try {
      await _tts.setLanguage(_languageCode == 'hi' ? 'hi-IN' : 'en-IN');
      await _tts.setSpeechRate(_speechRate);
      await _tts.speak(next.text);
    } catch (_) {
      _isSpeaking = false;
      _activePriority = null;
      onSpeakingStateChanged?.call();
    }
  }

  void dispose() {
    _queue.clear();
    _tts.stop().catchError((_) => null);
  }
}
