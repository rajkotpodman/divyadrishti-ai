import 'dart:async';
import 'dart:convert';
import 'package:app_links/app_links.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/agent_models.dart';

class AuthSessionService {
  static const String _keySession = 'divyadrishti_auth_session_v1';
  static const String _keyLanguage = 'divyadrishti_language_v1';

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;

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

  /// Listen for `divyadrishti://callback?...` deep links returned from browser login
  void startDeepLinkListener(void Function(Uri uri) onCallback) {
    _linkSub?.cancel();
    _linkSub = _appLinks.uriLinkStream.listen(onCallback, onError: (_) {});
  }

  void dispose() {
    _linkSub?.cancel();
  }

  /// Launches external browser / Chrome Custom Tabs for Google or AI Provider portal
  Future<bool> launchBrowserUrl(String url) async {
    final uri = Uri.parse(url);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static String providerPortalUrl(AIProviderType provider) {
    switch (provider) {
      case AIProviderType.gemini:
        return 'https://aistudio.google.com/app/apikey';
      case AIProviderType.deepseek:
        return 'https://platform.deepseek.com/api_keys';
      case AIProviderType.groq:
        return 'https://console.groq.com/keys';
    }
  }

  static String googleSignInPortalUrl() {
    return 'https://accounts.google.com/signin';
  }
}
