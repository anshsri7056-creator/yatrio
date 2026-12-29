import 'package:flutter/foundation.dart';

import '../core/utils/formatters.dart';
import '../services/sathi_voice_service.dart';
import '../services/speech_recognition_service.dart';
import 'navigation_provider.dart';

enum SathiAssistantState {
  idle,
  listening,
  processing,
  speaking,
  navigationActive,
  muted,
  error,
}

/// Manages Sathi's compact non-interruptive state, voice queue, and optional commands.
class VoiceAssistantProvider extends ChangeNotifier {
  VoiceAssistantProvider({
    SathiVoiceService? voiceService,
    SpeechRecognitionService? speechService,
  })  : _voiceService = voiceService ?? SathiVoiceService(),
        _speechService = speechService ?? SpeechRecognitionService() {
    _voiceService.onSpeakingStateChanged = _syncState;
  }

  final SathiVoiceService _voiceService;
  final SpeechRecognitionService _speechService;

  SathiVoiceService get voiceService => _voiceService;

  SathiAssistantState _state = SathiAssistantState.idle;
  SathiAssistantState get state {
    if (_voiceService.isMuted) return SathiAssistantState.muted;
    if (_state == SathiAssistantState.listening ||
        _state == SathiAssistantState.processing ||
        _state == SathiAssistantState.error) {
      return _state;
    }
    if (_voiceService.isSpeaking) return SathiAssistantState.speaking;
    if (_navigationProvider?.isActive == true) {
      return SathiAssistantState.navigationActive;
    }
    return SathiAssistantState.idle;
  }

  bool _isPanelOpen = false;
  bool get isPanelOpen => _isPanelOpen;

  bool get isMuted => _voiceService.isMuted;
  double get speechRate => _voiceService.speechRate;
  String get languageCode => _voiceService.languageCode;

  String _lastResponse = 'Tap Speak for voice commands.';
  String get lastResponse => _lastResponse;

  String _transcript = '';
  String get transcript => _transcript;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  VoidCallback? onShowFavouritesRequested;
  VoidCallback? onShowNearbyStopsRequested;
  VoidCallback? onEndJourneyRequested;
  Future<bool> Function()? onSaveCurrentRouteRequested;
  String Function()? currentLocationTextProvider;
  NavigationProvider? _navigationProvider;

  void bindNavigationProvider(NavigationProvider nav) {
    _navigationProvider = nav;
    nav.attachVoiceService(_voiceService);
  }

  void _syncState() {
    notifyListeners();
  }

  void openPanel() {
    _isPanelOpen = true;
    notifyListeners();
  }

  void closePanel() {
    _isPanelOpen = false;
    notifyListeners();
  }

  void togglePanel() {
    _isPanelOpen = !_isPanelOpen;
    notifyListeners();
  }

  Future<void> toggleMute() async {
    await _voiceService.setMuted(!_voiceService.isMuted);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    await _voiceService.setLanguage(code);
    notifyListeners();
  }

  Future<void> setSpeechRate(double rate) async {
    await _voiceService.setSpeechRate(rate);
    notifyListeners();
  }

  Future<void> startListening() async {
    _errorMessage = null;
    _transcript = '';
    _state = SathiAssistantState.listening;
    notifyListeners();

    await _speechService.startListening(
      languageCode: _voiceService.languageCode,
      onPartialResult: (partial) {
        _transcript = partial;
        notifyListeners();
      },
      onFinalResult: (finalText) async {
        _transcript = finalText;
        await handleVoiceCommand(finalText);
      },
      onError: (err) {
        _errorMessage = err;
        _state = SathiAssistantState.error;
        notifyListeners();
      },
    );
  }

  Future<void> stopListening() async {
    await _speechService.stopListening();
    if (_state == SathiAssistantState.listening) {
      _state = SathiAssistantState.idle;
      notifyListeners();
    }
  }

  Future<void> handleVoiceCommand(String rawCommand) async {
    final cmd = rawCommand.toLowerCase().trim();
    if (cmd.isEmpty) return;

    _state = SathiAssistantState.processing;
    notifyListeners();

    if (cmd.contains('unmute')) {
      await _voiceService.setMuted(false);
      _state = SathiAssistantState.idle;
      await _respond('Navigation voice unmuted.');
      return;
    }

    if (cmd.contains('mute')) {
      await _voiceService.setMuted(true);
      _lastResponse = 'Navigation voice muted.';
      _state = SathiAssistantState.muted;
      notifyListeners();
      return;
    }

    if (cmd.contains('stop speaking') || cmd == 'stop') {
      await _voiceService.stop();
      _lastResponse = 'Speech stopped.';
      _state = SathiAssistantState.idle;
      notifyListeners();
      return;
    }

    if (cmd.contains('end') && cmd.contains('journey')) {
      await _navigationProvider?.endNavigation();
      onEndJourneyRequested?.call();
      _state = SathiAssistantState.idle;
      await _respond('Journey ended.');
      return;
    }

    if (cmd.contains('repeat')) {
      final last = _voiceService.lastSpokenText;
      _state = SathiAssistantState.idle;
      if (last != null && last.isNotEmpty) {
        _lastResponse = last;
        await _voiceService.repeatLast();
      } else {
        await _respond('There are no previous instructions to repeat.');
      }
      notifyListeners();
      return;
    }

    if (cmd.contains('where am i')) {
      _state = SathiAssistantState.idle;
      final locText = currentLocationTextProvider?.call() ??
          'Location is not available yet. Please enable GPS.';
      await _respond(locText);
      return;
    }

    if (cmd.contains('next') && cmd.contains('stop')) {
      _state = SathiAssistantState.idle;
      final snap = _navigationProvider?.snapshot;
      if (snap != null && snap.nextStop != null) {
        final dist = Formatters.distanceMeters(
          snap.distanceToNextStopMeters.round(),
        );
        await _respond(
          'Your next bus stop is ${snap.nextStop!.name}, $dist away.',
        );
      } else {
        await _respond(
          'No active navigation stop. Start a route to hear upcoming stops.',
        );
      }
      return;
    }

    if (cmd.contains('how far') || cmd.contains('destination')) {
      _state = SathiAssistantState.idle;
      final snap = _navigationProvider?.snapshot;
      if (snap != null) {
        final km = (snap.remainingDistanceMeters / 1000).toStringAsFixed(1);
        final mins = (snap.estimatedRemainingSeconds / 60).ceil();
        await _respond(
          'Your destination ${snap.destinationName} is $km km away, about $mins minutes.',
        );
      } else {
        await _respond('No active destination is set right now.');
      }
      return;
    }

    if (cmd.contains('nearby') && cmd.contains('stop')) {
      _state = SathiAssistantState.idle;
      await _respond('Showing nearby bus stops.');
      onShowNearbyStopsRequested?.call();
      return;
    }

    if (cmd.contains('save') && cmd.contains('route')) {
      _state = SathiAssistantState.idle;
      final saved = await onSaveCurrentRouteRequested?.call() ?? false;
      await _respond(
        saved
            ? 'Route added to favourites successfully.'
            : 'No active route to save, or it is already in your favourites.',
      );
      return;
    }

    if (cmd.contains('favourite') || cmd.contains('favorite')) {
      _state = SathiAssistantState.idle;
      await _respond('Opening your favourite routes.');
      onShowFavouritesRequested?.call();
      return;
    }

    _state = SathiAssistantState.idle;
    await _respond(
      'Try asking: where am I, next bus stop, how far is my destination, or show nearby bus stops.',
    );
  }

  Future<void> _respond(String text) async {
    _lastResponse = text;
    notifyListeners();
    await _voiceService.enqueue(
      text,
      priority: VoicePriority.high,
      allowDuplicate: true,
    );
  }

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }
}
