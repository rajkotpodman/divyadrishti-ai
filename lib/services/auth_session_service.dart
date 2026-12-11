import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:app_links/app_links.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/agent_models.dart';

class AuthSessionService {
  static const String _keySession = 'divyadrishti_auth_session_v1';
  static const String _keyLanguage = 'divyadrishti_language_v1';
  static const String _keyPkceVerifier = 'divyadrishti_pkce_verifier_v1';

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

  void startDeepLinkListener(void Function(Uri uri) onCallback) {
    _linkSub?.cancel();
    _linkSub = _appLinks.uriLinkStream.listen(onCallback, onError: (_) {});
  }

  void dispose() {
    _linkSub?.cancel();
  }

  Future<bool> launchBrowserUrl(String url) async {
    final uri = Uri.parse(url);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Option A: 1-Click Google Browser Login via Backend Proxy (with fallback to Google Sign-In)
  Future<bool> launchGoogleBrowserLogin({String? backendProxyUrl}) async {
    final proxy = backendProxyUrl?.trim() ?? '';
    if (proxy.isNotEmpty) {
      final cleanBase =
          proxy.endsWith('/') ? proxy.substring(0, proxy.length - 1) : proxy;
      final url =
          '$cleanBase/api/auth/google?redirect_uri=${Uri.encodeComponent('divyadrishti://callback')}';
      return launchBrowserUrl(url);
    }
    return launchBrowserUrl(googleSignInPortalUrl());
  }

  /// Generates a PKCE code_verifier & code_challenge (S256) and stores verifier locally
  static Future<String> createPkceChallenge() async {
    final rand = Random.secure();
    final bytes = List<int>.generate(32, (_) => rand.nextInt(256));
    final verifier = base64UrlEncode(bytes).replaceAll('=', '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPkceVerifier, verifier);

    final digest = sha256.convert(utf8.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  /// Direct 1-Click Browser OAuth PKCE for OpenRouter (unlocks 30+ free models)
  Future<bool> launchOpenRouterPkceLogin() async {
    final challenge = await createPkceChallenge();
    final url =
        'https://openrouter.ai/auth?callback_url=${Uri.encodeComponent('divyadrishti://callback?provider=openrouter')}&code_challenge=$challenge&code_challenge_method=S256';
    return launchBrowserUrl(url);
  }

  /// Exchanges OpenRouter OAuth authorization code for user API key
  static Future<String?> exchangeOpenRouterCode(
    String code, {
    http.Client? client,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final verifier = prefs.getString(_keyPkceVerifier);
    if (verifier == null || verifier.isEmpty) return null;

    final c = client ?? http.Client();
    final resp = await c.post(
      Uri.parse('https://openrouter.ai/api/v1/auth/keys'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'code': code,
        'code_verifier': verifier,
        'code_challenge_method': 'S256',
      }),
    );
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      return data['key']?.toString();
    }
    return null;
  }

  /// Direct Browser Portal URL for any provider
  static String providerPortalUrl(AIProviderType provider) {
    switch (provider) {
      case AIProviderType.gemini:
        return 'https://aistudio.google.com/app/apikey';
      case AIProviderType.openrouter:
        return 'https://openrouter.ai/keys';
      case AIProviderType.groq:
        return 'https://console.groq.com/keys';
      case AIProviderType.deepseek:
        return 'https://platform.deepseek.com/api_keys';
      case AIProviderType.cerebras:
        return 'https://cloud.cerebras.ai/';
      case AIProviderType.mistral:
        return 'https://console.mistral.ai/api-keys/';
      case AIProviderType.huggingface:
        return 'https://huggingface.co/settings/tokens';
    }
  }

  static String googleSignInPortalUrl() => 'https://accounts.google.com/signin';
}
