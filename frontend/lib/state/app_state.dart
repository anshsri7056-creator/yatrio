import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/api_constants.dart';
import '../data/models/app_user.dart';

/// Application-wide preferences, demo authentication, and localization state.
class AppState extends ChangeNotifier {
  AppState([this._prefs]);

  static const _kOnboardingKey = 'yatrio_onboarding_complete';
  static const _kCityKey = 'yatrio_selected_city';
  static const _kLanguageKey = 'yatrio_language_code';
  static const _kMapsDownloadedKey = 'yatrio_maps_downloaded';
  static const _kNotificationsKey = 'yatrio_notifications_enabled';
  static const _kVoiceKey = 'yatrio_voice_enabled';
  static const _kBatteryKey = 'yatrio_battery_saver';
  static const _kUserNameKey = 'yatrio_demo_user_name';
  static const _kUserEmailKey = 'yatrio_demo_user_email';
  static const _kBackendAccessTokenKey = 'yatrio_backend_access_token';
  static const _kBackendRefreshTokenKey = 'yatrio_backend_refresh_token';

  SharedPreferences? _prefs;
  Timer? _downloadTimer;

  String? _backendAccessToken;
  String? get backendAccessToken => _backendAccessToken;

  String? _backendRefreshToken;
  String? get backendRefreshToken => _backendRefreshToken;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool _onboardingCompleted = false;
  bool get onboardingCompleted => _onboardingCompleted;

  String _selectedCityId = 'delhi';
  String get selectedCityId => _selectedCityId;

  String _languageCode = 'en';
  String get languageCode => _languageCode;

  bool _offlineMapsDownloaded = false;
  bool get offlineMapsDownloaded => _offlineMapsDownloaded;

  bool _isDownloadingMaps = false;
  bool get isDownloadingMaps => _isDownloadingMaps;

  double _downloadProgress = 0;
  double get downloadProgress => _downloadProgress;

  bool _notificationsEnabled = true;
  bool get notificationsEnabled => _notificationsEnabled;

  bool _voiceAssistantEnabled = true;
  bool get voiceAssistantEnabled => _voiceAssistantEnabled;

  bool _batterySaverEnabled = true;
  bool get batterySaverEnabled => _batterySaverEnabled;

  AppUser _currentUser = AppUser.guest;
  AppUser get currentUser => _currentUser;

  final List<({String title, String body, String time})> _demoNotifications = [
    (
      title: 'Offline Delhi Transit Ready',
      body: 'Delhi GTFS static bus routes and stops (DTC & DIMTS) are loaded locally.',
      time: 'Just now',
    ),
    (
      title: 'GTFS Schedule Loaded',
      body: 'Search any Delhi bus stop or route offline from Home.',
      time: '10m ago',
    ),
    (
      title: 'Sathi Voice Assistant',
      body: 'Sathi announces upcoming Delhi bus stops automatically during navigation.',
      time: '1h ago',
    ),
  ];

  List<({String title, String body, String time})> get demoNotifications =>
      List.unmodifiable(_demoNotifications);

  Future<void> initialize() async {
    if (_isInitialized) return;
    _prefs ??= await SharedPreferences.getInstance();
    _onboardingCompleted = _prefs?.getBool(_kOnboardingKey) ?? false;
    final savedCity = _prefs?.getString(_kCityKey);
    if (savedCity == null || savedCity.isEmpty || savedCity != 'delhi') {
      _selectedCityId = 'delhi';
      await _prefs?.setString(_kCityKey, 'delhi');
      await _prefs?.setBool(_kMapsDownloadedKey, false);
      _offlineMapsDownloaded = false;
    } else {
      _selectedCityId = savedCity;
      _offlineMapsDownloaded = _prefs?.getBool(_kMapsDownloadedKey) ?? false;
    }
    _languageCode = _prefs?.getString(_kLanguageKey) ?? 'en';
    _notificationsEnabled = _prefs?.getBool(_kNotificationsKey) ?? true;
    _voiceAssistantEnabled = _prefs?.getBool(_kVoiceKey) ?? true;
    _batterySaverEnabled = _prefs?.getBool(_kBatteryKey) ?? true;

    _backendAccessToken = _prefs?.getString(_kBackendAccessTokenKey);
    _backendRefreshToken = _prefs?.getString(_kBackendRefreshTokenKey);

    final savedName = _prefs?.getString(_kUserNameKey);
    final savedEmail = _prefs?.getString(_kUserEmailKey);
    if (savedName != null && savedName.isNotEmpty) {
      _currentUser = AppUser(
        id: 'local_user',
        name: savedName,
        email: savedEmail ?? '',
        isGuest: false,
        authProvider: _backendAccessToken != null ? 'firebase' : 'local_demo',
      );
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> completeOnboarding({String cityId = 'delhi'}) async {
    _onboardingCompleted = true;
    _selectedCityId = cityId;
    await _prefs?.setBool(_kOnboardingKey, true);
    await _prefs?.setString(_kCityKey, cityId);
    notifyListeners();
    unawaited(_syncPreferencesToBackend());
  }

  Future<void> selectCity(String cityId) async {
    _selectedCityId = cityId;
    await _prefs?.setString(_kCityKey, cityId);
    notifyListeners();
    unawaited(_syncPreferencesToBackend());
  }

  Future<void> setLanguage(String code) async {
    if (code != 'en' && code != 'hi') return;
    _languageCode = code;
    await _prefs?.setString(_kLanguageKey, code);
    notifyListeners();
    unawaited(_syncPreferencesToBackend());
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    await _prefs?.setBool(_kNotificationsKey, enabled);
    notifyListeners();
    unawaited(_syncPreferencesToBackend());
  }

  Future<void> setVoiceAssistantEnabled(bool enabled) async {
    _voiceAssistantEnabled = enabled;
    await _prefs?.setBool(_kVoiceKey, enabled);
    notifyListeners();
    unawaited(_syncPreferencesToBackend());
  }

  Future<void> setBatterySaverEnabled(bool enabled) async {
    _batterySaverEnabled = enabled;
    await _prefs?.setBool(_kBatteryKey, enabled);
    notifyListeners();
    unawaited(_syncPreferencesToBackend());
  }

  Future<void> _syncPreferencesToBackend() async {
    final token = _backendAccessToken;
    if (token == null || token.isEmpty) return;
    try {
      final uri = Uri.parse('${ApiConstants.backendBaseUrl}/api/v1/me/preferences');
      await http
          .patch(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'onboardingCompleted': _onboardingCompleted,
              'selectedCityId': _selectedCityId,
              'languageCode': _languageCode,
              'notificationsEnabled': _notificationsEnabled,
              'voiceAssistantEnabled': _voiceAssistantEnabled,
              'batterySaverEnabled': _batterySaverEnabled,
            }),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // Offline or unreachable backend: local SharedPreferences remain authoritative.
    }
  }

  /// Toggles a simulated local offline map package for Delhi without network calls.
  void toggleDownloadMaps({bool immediate = false}) {
    if (_isDownloadingMaps) return;

    if (_offlineMapsDownloaded) {
      _offlineMapsDownloaded = false;
      _downloadProgress = 0;
      _prefs?.setBool(_kMapsDownloadedKey, false);
      notifyListeners();
      return;
    }

    if (immediate) {
      _offlineMapsDownloaded = true;
      _downloadProgress = 1.0;
      _prefs?.setBool(_kMapsDownloadedKey, true);
      notifyListeners();
      return;
    }

    _isDownloadingMaps = true;
    _downloadProgress = 0.25;
    notifyListeners();

    _downloadTimer?.cancel();
    _downloadTimer = Timer.periodic(const Duration(milliseconds: 220), (timer) {
      _downloadProgress += 0.25;
      if (_downloadProgress >= 1.0) {
        timer.cancel();
        _isDownloadingMaps = false;
        _offlineMapsDownloaded = true;
        _downloadProgress = 1.0;
        _prefs?.setBool(_kMapsDownloadedKey, true);
      }
      notifyListeners();
    });
  }

  Future<void> signInDemo({
    required String email,
    String? displayName,
    String provider = 'email_demo',
  }) async {
    final trimmedEmail = email.trim();
    final derivedName = (displayName != null && displayName.trim().isNotEmpty)
        ? displayName.trim()
        : _deriveNameFromEmail(trimmedEmail);

    _currentUser = AppUser(
      id: 'demo_${DateTime.now().millisecondsSinceEpoch}',
      name: derivedName,
      email: trimmedEmail,
      isGuest: false,
      authProvider: provider,
    );
    await _prefs?.setString(_kUserNameKey, _currentUser.name);
    await _prefs?.setString(_kUserEmailKey, _currentUser.email);
    notifyListeners();
  }

  Future<void> setAuthenticatedUser(
    AppUser user, {
    String? accessToken,
    String? refreshToken,
  }) async {
    _currentUser = user;
    _backendAccessToken = accessToken;
    _backendRefreshToken = refreshToken;
    await _prefs?.setString(_kUserNameKey, user.name);
    await _prefs?.setString(_kUserEmailKey, user.email);
    if (accessToken != null && accessToken.isNotEmpty) {
      await _prefs?.setString(_kBackendAccessTokenKey, accessToken);
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _prefs?.setString(_kBackendRefreshTokenKey, refreshToken);
    }
    notifyListeners();
  }

  Future<void> signOutDemo() async {
    _currentUser = AppUser.guest;
    _backendAccessToken = null;
    _backendRefreshToken = null;
    await _prefs?.remove(_kUserNameKey);
    await _prefs?.remove(_kUserEmailKey);
    await _prefs?.remove(_kBackendAccessTokenKey);
    await _prefs?.remove(_kBackendRefreshTokenKey);
    notifyListeners();
  }

  String _deriveNameFromEmail(String email) {
    if (!email.contains('@')) return 'Traveller';
    final local = email.split('@').first;
    if (local.isEmpty) return 'Traveller';
    final parts = local.split(RegExp(r'[._-]+')).where((s) => s.isNotEmpty);
    final formatted = parts
        .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
        .join(' ');
    return formatted.isEmpty ? 'Traveller' : formatted;
  }

  @override
  void dispose() {
    _downloadTimer?.cancel();
    super.dispose();
  }
}
