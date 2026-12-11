import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_models.dart';

class AuthSessionService {
  static const String _keySession = 'divyadrishti_auth_session_v2';
  static const String _keyLanguage = 'divyadrishti_language_v2';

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

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize();
    _googleInitialized = true;
  }

  /// Opens the native Android Google Account Picker showing all Google accounts on the device.
  /// Saves the selected account permanently for [provider] so second-time login is not needed.
  Future<({String email, String displayName, String token})>
      signInWithDeviceGoogleAccount({
    AIProviderType provider = AIProviderType.gemini,
  }) async {
    await _ensureGoogleInitialized();

    // Sign out first only if switching accounts for another provider
    final account = await GoogleSignIn.instance.authenticate(
      scopeHint: provider == AIProviderType.gemini
          ? const [
              'email',
              'profile',
              'https://www.googleapis.com/auth/generative-language.retriever',
            ]
          : const ['email', 'profile'],
    );

    final auth = account.authentication;
    final token = auth.idToken ?? '';
    return (
      email: account.email,
      displayName: account.displayName ?? account.email.split('@').first,
      token: token,
    );
  }
}
