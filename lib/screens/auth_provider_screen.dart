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
  late TextEditingController _proxyUrlCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _apiKeyCtrl;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
    _proxyUrlCtrl = TextEditingController(text: _session.backendProxyUrl);
    _emailCtrl = TextEditingController(text: _session.userEmail);
    _apiKeyCtrl = TextEditingController(text: _session.activeApiKey);

    _authService.startDeepLinkListener((uri) async {
      if (uri.scheme == 'divyadrishti' && uri.host == 'callback') {
        final email = uri.queryParameters['email'] ?? _emailCtrl.text;
        final name = uri.queryParameters['name'] ?? 'Google User';
        final sessionToken = uri.queryParameters['session_token'] ?? '';
        final providerParam = uri.queryParameters['provider'];
        final code = uri.queryParameters['code'];
        final token = uri.queryParameters['token'] ?? uri.queryParameters['key'];

        String? exchangedKey = token;
        if (providerParam == 'openrouter' && code != null && code.isNotEmpty) {
          exchangedKey = await AuthSessionService.exchangeOpenRouterCode(code);
        }

        if (!mounted) return;
        setState(() {
          final targetProvider = providerParam != null
              ? AIProviderType.fromId(providerParam)
              : _session.selectedProvider;

          final enabled = Set<String>.from(_session.enabledOptionalProviders);
          if (!targetProvider.isCompulsory) {
            enabled.add(targetProvider.id);
          }

          final keys = Map<String, String>.from(_session.apiKeys);
          if (exchangedKey != null && exchangedKey.isNotEmpty) {
            keys[targetProvider.id] = exchangedKey;
            if (targetProvider == _session.selectedProvider) {
              _apiKeyCtrl.text = exchangedKey;
            }
          }

          _emailCtrl.text = email;
          _session = _session.copyWith(
            isSignedIn: true,
            userEmail: email,
            userDisplayName: name,
            sessionToken:
                sessionToken.isNotEmpty ? sessionToken : _session.sessionToken,
            authMethod: sessionToken.isNotEmpty
                ? 'google_proxy'
                : (providerParam == 'openrouter'
                    ? 'openrouter_pkce'
                    : 'google_browser'),
            selectedProvider: targetProvider,
            enabledOptionalProviders: enabled,
            apiKeys: keys,
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _authService.dispose();
    _proxyUrlCtrl.dispose();
    _emailCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  void _selectActiveProvider(AIProviderType provider) {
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

  void _toggleOptionalProvider(AIProviderType provider, bool enabled) {
    if (provider.isCompulsory) return; // Gemini is locked & compulsory
    final next = Set<String>.from(_session.enabledOptionalProviders);
    if (enabled) {
      next.add(provider.id);
    } else {
      next.remove(provider.id);
    }
    setState(() {
      _session = _session.copyWith(
        enabledOptionalProviders: next,
        selectedProvider: (!enabled && _session.selectedProvider == provider)
            ? AIProviderType.gemini
            : _session.selectedProvider,
      );
      if (!enabled && _session.selectedProvider == AIProviderType.gemini) {
        _apiKeyCtrl.text = _session.apiKeys[AIProviderType.gemini.id] ?? '';
      }
    });
  }

  Future<void> _saveAndFinish({bool offlineDemo = false}) async {
    final keys = Map<String, String>.from(_session.apiKeys);
    if (!offlineDemo && _apiKeyCtrl.text.trim().isNotEmpty) {
      keys[_session.selectedProvider.id] = _apiKeyCtrl.text.trim();
    }
    final updated = _session.copyWith(
      isSignedIn: true,
      backendProxyUrl: _proxyUrlCtrl.text.trim(),
      userEmail: _emailCtrl.text.trim().isEmpty
          ? 'guest@divyadrishti.local'
          : _emailCtrl.text.trim(),
      userDisplayName: _emailCtrl.text.trim().isEmpty
          ? 'DivyaDrishti User'
          : _emailCtrl.text.trim().split('@').first,
      authMethod: offlineDemo
          ? 'offline_demo'
          : (_session.isProxyActive ? 'google_proxy' : 'browser_or_key'),
      apiKeys: keys,
    );
    await AuthSessionService.saveSession(updated);
    widget.onCompleted(updated);
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    final optionalProviders =
        AIProviderType.values.where((p) => !p.isCompulsory).toList();
    final enabledProviders =
        AIProviderType.values.where(_session.isProviderEnabled).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'login_title')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Option A: 1-Click Google Browser Login + Backend Proxy
          Card(
            color: Theme.of(context)
                .colorScheme
                .primaryContainer
                .withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Option A: 1-Click Google Browser Login + Backend Proxy',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => _authService.launchGoogleBrowserLogin(
                      backendProxyUrl: _proxyUrlCtrl.text.trim(),
                    ),
                    icon: const Icon(Icons.login),
                    label: Text(AppStrings.t(lang, 'google_browser_login')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _proxyUrlCtrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Backend Proxy URL (Cloudflare Worker / Cloud Run)',
                      hintText: 'https://divyadrishti-proxy.your-name.workers.dev',
                      prefixIcon: Icon(Icons.cloud_outlined),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Google Account Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Compulsory Default Gemini Card (Locked, Automatic Model Selection)
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock, color: Color(0xFFD96B16)),
              title: const Text(
                'Google Gemini (Default & Compulsory)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Models selected automatically via browser login / backend proxy (no hardcoded model).',
              ),
              trailing: ChoiceChip(
                label: const Text('Active'),
                selected: _session.selectedProvider == AIProviderType.gemini,
                onSelected: (_) => _selectActiveProvider(AIProviderType.gemini),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Active Controller Selector (Gemini + Enabled Optional Providers)
          Text(
            AppStrings.t(lang, 'select_ai_controller'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: enabledProviders.map((p) {
              return ChoiceChip(
                label: Text(p.displayName),
                selected: _session.selectedProvider == p,
                onSelected: (_) => _selectActiveProvider(p),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Active Provider Direct Key / OAuth Portal Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _session.selectedProvider == AIProviderType.gemini
                        ? 'Google Gemini — Automatic Model Selection'
                        : '${_session.selectedProvider.displayName} • ${_session.activeModelFor(_session.selectedProvider)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (!_session.selectedProvider.supportsVision) ...[
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.t(lang, 'vision_not_supported'),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  if (_session.selectedProvider == AIProviderType.openrouter)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            _authService.launchOpenRouterPkceLogin(),
                        icon: const Icon(Icons.bolt),
                        label: const Text(
                          '1-Click Browser OAuth PKCE (OpenRouter Free Models)',
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _authService.launchBrowserUrl(
                      AuthSessionService.providerPortalUrl(
                        _session.selectedProvider,
                      ),
                    ),
                    icon: const Icon(Icons.open_in_browser),
                    label: Text(AppStrings.t(lang, 'open_ai_browser_login')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _apiKeyCtrl,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang, 'api_key_label'),
                      border: const OutlineInputBorder(),
                      isDense: true,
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
          const SizedBox(height: 16),

          // Optional Freemium Providers List
          Text(
            'Optional Freemium Providers & Models',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          ...optionalProviders.map((provider) {
            final isEnabled = _session.isProviderEnabled(provider);
            final currentModel = _session.activeModelFor(provider);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(
                      provider.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${provider.supportsVision ? "Vision + Text" : "Text Reasoning"} • '
                      '${provider.supportsDirectOAuth ? "Direct OAuth / Key" : "Proxy / Key"}',
                    ),
                    value: isEnabled,
                    onChanged: (v) => _toggleOptionalProvider(provider, v),
                  ),
                  if (isEnabled && provider.optionalModels.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: DropdownButtonFormField<String>(
                        initialValue: provider.optionalModels.contains(currentModel)
                            ? currentModel
                            : provider.optionalModels.first,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Model',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: provider.optionalModels
                            .map((m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(m, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (m) {
                          if (m == null) return;
                          final models =
                              Map<String, String>.from(_session.selectedModels);
                          models[provider.id] = m;
                          setState(() {
                            _session = _session.copyWith(selectedModels: models);
                          });
                        },
                      ),
                    ),
                ],
              ),
            );
          }),

          const SizedBox(height: 8),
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
