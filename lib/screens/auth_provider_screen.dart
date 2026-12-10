import 'package:flutter/material.dart';
import '../data/app_strings.dart';
import '../models/agent_models.dart';
import '../services/auth_session_service.dart';

class AuthProviderScreen extends StatefulWidget {
  final AppLanguage language;
  final AuthSession initialSession;
  final void Function(AuthSession session) onCompleted;

  const AuthProviderScreen({
    super.key,
    required this.language,
    required this.initialSession,
    required this.onCompleted,
  });

  @override
  State<AuthProviderScreen> createState() => _AuthProviderScreenState();
}

class _AuthProviderScreenState extends State<AuthProviderScreen> {
  final AuthSessionService _authService = AuthSessionService();
  late AuthSession _session;
  late TextEditingController _apiKeyCtrl;
  late TextEditingController _emailCtrl;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
    _apiKeyCtrl = TextEditingController(text: _session.activeApiKey);
    _emailCtrl = TextEditingController(text: _session.userEmail);

    _authService.startDeepLinkListener((uri) {
      if (uri.scheme == 'divyadrishti' && uri.host == 'callback') {
        final email = uri.queryParameters['email'] ?? _emailCtrl.text;
        final name = uri.queryParameters['name'] ?? 'Google User';
        final providerParam = uri.queryParameters['provider'];
        final token = uri.queryParameters['token'] ?? uri.queryParameters['key'];

        setState(() {
          if (providerParam != null) {
            _session = _session.copyWith(
              selectedProvider: AIProviderType.fromId(providerParam),
            );
          }
          if (token != null && token.isNotEmpty) {
            final keys = Map<String, String>.from(_session.apiKeys);
            keys[_session.selectedProvider.id] = token;
            _session = _session.copyWith(apiKeys: keys);
            _apiKeyCtrl.text = token;
          }
          _emailCtrl.text = email;
          _session = _session.copyWith(
            isSignedIn: true,
            userEmail: email,
            userDisplayName: name,
            authMethod: 'google_browser',
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _authService.dispose();
    _apiKeyCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _selectProvider(AIProviderType provider) {
    final keys = Map<String, String>.from(_session.apiKeys);
    keys[_session.selectedProvider.id] = _apiKeyCtrl.text.trim();
    setState(() {
      _session = _session.copyWith(
        selectedProvider: provider,
        apiKeys: keys,
      );
      _apiKeyCtrl.text = keys[provider.id] ?? '';
    });
  }

  Future<void> _saveAndFinish({bool offlineDemo = false}) async {
    final keys = Map<String, String>.from(_session.apiKeys);
    if (!offlineDemo && _apiKeyCtrl.text.trim().isNotEmpty) {
      keys[_session.selectedProvider.id] = _apiKeyCtrl.text.trim();
    }
    final updated = _session.copyWith(
      isSignedIn: true,
      userEmail: _emailCtrl.text.trim().isEmpty
          ? 'guest@divyadrishti.local'
          : _emailCtrl.text.trim(),
      userDisplayName: _emailCtrl.text.trim().isEmpty
          ? 'DivyaDrishti User'
          : _emailCtrl.text.trim().split('@').first,
      authMethod: offlineDemo ? 'offline_demo' : 'browser_or_key',
      apiKeys: keys,
    );
    await AuthSessionService.saveSession(updated);
    widget.onCompleted(updated);
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'login_title')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _authService.launchBrowserUrl(
                      AuthSessionService.googleSignInPortalUrl(),
                    ),
                    icon: const Icon(Icons.open_in_browser),
                    label: Text(AppStrings.t(lang, 'google_browser_login')),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Google Email (Optional)',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t(lang, 'select_ai_controller'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<AIProviderType>(
            segments: AIProviderType.values
                .map(
                  (p) => ButtonSegment(
                    value: p,
                    label: Text(
                      p.id.toUpperCase(),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                )
                .toList(),
            selected: {_session.selectedProvider},
            onSelectionChanged: (s) => _selectProvider(s.first),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_session.selectedProvider.displayName} (${_session.selectedProvider.defaultModel})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  if (!_session.selectedProvider.supportsVision)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        AppStrings.t(lang, 'vision_not_supported'),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _authService.launchBrowserUrl(
                      AuthSessionService.providerPortalUrl(
                        _session.selectedProvider,
                      ),
                    ),
                    icon: const Icon(Icons.vpn_key_outlined),
                    label: Text(AppStrings.t(lang, 'open_ai_browser_login')),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyCtrl,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang, 'api_key_label'),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureKey ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: Colors.amber.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(lang, 'consent_title'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.t(lang, 'consent_body'),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _saveAndFinish(offlineDemo: false),
            icon: const Icon(Icons.check_circle_outline),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(AppStrings.t(lang, 'save_and_continue')),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _saveAndFinish(offlineDemo: true),
            child: Text(AppStrings.t(lang, 'start_without_key')),
          ),
        ],
      ),
    );
  }
}
