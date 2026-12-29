import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../data/models/app_user.dart';

class FirebaseAuthResult {
  const FirebaseAuthResult({
    required this.user,
    this.backendAccessToken,
    this.backendRefreshToken,
    this.usedBackendSync = false,
  });

  final AppUser user;
  final String? backendAccessToken;
  final String? backendRefreshToken;
  final bool usedBackendSync;
}

/// Coordinates Firebase Authentication, Google Sign-In, and Go backend JWT exchange.
/// Offline GTFS routing never depends on this service.
class FirebaseAuthService {
  FirebaseAuthService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  static bool get isConfigured => Firebase.apps.isNotEmpty;

  /// Safely initializes Firebase if `google-services.json` / FirebaseOptions are present.
  static Future<bool> ensureInitialized() async {
    if (Firebase.apps.isNotEmpty) return true;
    try {
      await Firebase.initializeApp();
      return true;
    } catch (_) {
      // Allow offline GTFS functionality when Firebase config is not yet added.
      return false;
    }
  }

  Future<FirebaseAuthResult> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    if (!isConfigured) {
      throw StateError(
        'Firebase is not configured yet. Add android/app/google-services.json to enable live Firebase sign-in.',
      );
    }

    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _buildResultFromFirebaseUser(cred.user!, provider: 'firebase_email');
  }

  Future<FirebaseAuthResult> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!isConfigured) {
      throw StateError(
        'Firebase is not configured yet. Add android/app/google-services.json to enable live Firebase sign-up.',
      );
    }

    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (name.trim().isNotEmpty) {
      await cred.user?.updateDisplayName(name.trim());
    }
    return _buildResultFromFirebaseUser(cred.user!, provider: 'firebase_email');
  }

  Future<FirebaseAuthResult> signInWithGoogle() async {
    if (!isConfigured) {
      throw StateError(
        'Firebase is not configured yet. Add android/app/google-services.json to enable Google Sign-In.',
      );
    }

    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) {
      throw StateError('Google sign-in was cancelled.');
    }

    final googleAuth = await googleUser.authentication;
    final oauthCred = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final cred = await FirebaseAuth.instance.signInWithCredential(oauthCred);
    return _buildResultFromFirebaseUser(cred.user!, provider: 'google.com');
  }

  Future<void> signOut() async {
    if (isConfigured) {
      await FirebaseAuth.instance.signOut();
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
  }

  Future<FirebaseAuthResult> _buildResultFromFirebaseUser(
    User fbUser, {
    required String provider,
  }) async {
    final idToken = await fbUser.getIdToken();
    final appUser = AppUser(
      id: fbUser.uid,
      name: (fbUser.displayName?.trim().isNotEmpty ?? false)
          ? fbUser.displayName!.trim()
          : (fbUser.email?.split('@').first ?? 'Traveller'),
      email: fbUser.email ?? '',
      isGuest: false,
      authProvider: provider,
    );

    if (idToken == null || idToken.isEmpty) {
      return FirebaseAuthResult(user: appUser);
    }

    try {
      final uri = Uri.parse('${ApiConstants.backendBaseUrl}/api/v1/auth/firebase');
      final res = await _httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'idToken': idToken}),
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final tokens = data['tokens'] as Map<String, dynamic>?;
        return FirebaseAuthResult(
          user: appUser,
          backendAccessToken: tokens?['accessToken'] as String?,
          backendRefreshToken: tokens?['refreshToken'] as String?,
          usedBackendSync: true,
        );
      }
      debugPrint(
        'Backend Firebase token exchange failed (${res.statusCode}): ${res.body}',
      );
    } catch (e) {
      debugPrint('Backend Firebase token exchange error: $e');
    }

    return FirebaseAuthResult(user: appUser);
  }
}
