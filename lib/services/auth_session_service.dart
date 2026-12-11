import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_models.dart';

class AuthSessionService {
  static const String _keySession = 'divyadrishti_auth_session_v2';
  static const String _keyLanguage = 'divyadrishti_language_v2';
  static const String _serverClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  static const MethodChannel _accountChannel =
      MethodChannel('com.vedickundali.vedic_kundali/accounts');

  bool _googleInitialized = false;

  static Future<AppLanguage?> loadSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_keyLanguage);
    if (code == null || code.isEmpty) return null;
    return AppLanguage.fromCode(code);
  }

  static Future<void> saveLanguage(AppLanguage lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, lang.localeCode);
  }

  static Future<AuthSession> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySession);
    if (raw == null || raw.isEmpty) return AuthSession.empty();
    return AuthSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<void> saveSession(AuthSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySession, jsonEncode(session.toJson()));
  }

  /// Opens the native Android Google Account Picker showing all Google accounts on the device.
  /// Uses GoogleSignIn when `GOOGLE_SERVER_CLIENT_ID` is configured, and falls back to
  /// Android's native `AccountManager.newChooseAccountIntent` (no serverClientId required).
  Future<({String email, String displayName, String token})>
      signInWithDeviceGoogleAccount({
    AIProviderType provider = AIProviderType.gemini,
  }) async {
    if (_serverClientId.isNotEmpty) {
      try {
        if (!_googleInitialized) {
          await GoogleSignIn.instance.initialize(
            serverClientId: _serverClientId,
          );
          _googleInitialized = true;
        }
        final account = await GoogleSignIn.instance.authenticate(
          scopeHint: provider == AIProviderType.gemini
              ? const [
                  'email',
                  'profile',
                  'https://www.googleapis.com/auth/generative-language.retriever',
                ]
              : const ['email', 'profile'],
        );
        final token = account.authentication.idToken ?? '';
        return (
          email: account.email,
          displayName: account.displayName ?? account.email.split('@').first,
          token: token,
        );
      } catch (_) {
        // Fall through to native Android AccountManager picker
      }
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final email =
          await _accountChannel.invokeMethod<String>('pickGoogleAccount');
      if (email != null && email.trim().isNotEmpty) {
        final cleanEmail = email.trim();
        return (
          email: cleanEmail,
          displayName: cleanEmail.split('@').first,
          token: '',
        );
      }
      throw Exception('No Google account selected on device.');
    }

    throw Exception('Native Google account picker is available on Android.');
  }
}
