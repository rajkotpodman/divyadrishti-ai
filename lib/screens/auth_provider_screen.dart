import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/app_strings.dart';
import '../models/agent_models.dart';
import '../services/auth_session_service.dart';

class AuthProviderScreen extends StatefulWidget {
  final AppLanguage language;
  final AuthSession initialSession;
  final bool isStartup;
  final Future<({String email, String displayName, String token})> Function(
    AIProviderType provider,
  )? googleSignInOverride;
  final void Function(AuthSession session) onCompleted;

  const AuthProviderScreen({
    super.key,
    required this.language,
    required this.initialSession,
    this.isStartup = true,
    this.googleSignInOverride,
    required this.onCompleted,
  });

  @override
  State<AuthProviderScreen> createState() => _AuthProviderScreenState();
}

class _AuthProviderScreenState extends State<AuthProviderScreen>
    with WidgetsBindingObserver {
  final AuthSessionService _authService = AuthSessionService();
  late AuthSession _session;
  bool _signingIn = false;
  AIProviderType? _awaitingClipboardProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = widget.initialSession;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _awaitingClipboardProvider != null) {
      _tryAutoCaptureClipboardKey(_awaitingClipboardProvider!);
    }
  }

  Future<void> _tryAutoCaptureClipboardKey(AIProviderType provider) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) return;

    final matches = (provider == AIProviderType.gemini && text.startsWith('AIza')) ||
        (provider == AIProviderType.groq && text.startsWith('gsk_')) ||
        (provider == AIProviderType.openrouter && text.startsWith('sk-or-')) ||
        (provider == AIProviderType.deepseek && text.startsWith('sk-')) ||
        (provider == AIProviderType.huggingface && text.startsWith('hf_')) ||
        text.length >= 24;

    if (matches && mounted) {
      final keys = Map<String, String>.from(_session.apiKeys);
      keys[provider.id] = text;
      final updated = _session.copyWith(
        apiKeys: keys,
        selectedProvider: provider,
      );
      await AuthSessionService.saveSession(updated);
      if (!mounted) return;
      setState(() {
        _session = updated;
        _awaitingClipboardProvider = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${provider.displayName} key connected!')),
      );
    }
  }

  Future<void> _openProviderKeyPortal(AIProviderType provider) async {
    const urls = {
      AIProviderType.gemini: 'https://aistudio.google.com/app/apikey',
      AIProviderType.openrouter: 'https://openrouter.ai/keys',
      AIProviderType.groq: 'https://console.groq.com/keys',
      AIProviderType.deepseek: 'https://platform.deepseek.com/api_keys',
      AIProviderType.cerebras: 'https://cloud.cerebras.ai/',
      AIProviderType.mistral: 'https://console.mistral.ai/api-keys/',
      AIProviderType.huggingface: 'https://huggingface.co/settings/tokens',
    };
    _awaitingClipboardProvider = provider;
    await launchUrl(
      Uri.parse(urls[provider]!),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _promptPasteKey(AIProviderType provider) async {
    final ctrl = TextEditingController(text: _session.apiKeys[provider.id] ?? '');
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${provider.displayName} Key'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'Paste API key (optional for Vision/Pro)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != null) {
      final keys = Map<String, String>.from(_session.apiKeys);
      if (saved.isEmpty) {
        keys.remove(provider.id);
      } else {
        keys[provider.id] = saved;
      }
      final updated = _session.copyWith(apiKeys: keys);
      await AuthSessionService.saveSession(updated);
      if (mounted) setState(() => _session = updated);
    }
  }

  Future<({String email, String displayName, String token})> _performGooglePick(
    AIProviderType provider,
  ) async {
    if (widget.googleSignInOverride != null) {
      return widget.googleSignInOverride!(provider);
    }
    return _authService.signInWithDeviceGoogleAccount(provider: provider);
  }

  Future<void> _loginStartupWithGoogle() async {
    setState(() => _signingIn = true);
    try {
      final result = await _performGooglePick(AIProviderType.gemini);
      final accounts = Map<String, String>.from(_session.providerGoogleAccounts);
      accounts[AIProviderType.gemini.id] = result.email;

      final keys = Map<String, String>.from(_session.apiKeys);
      if (result.token.isNotEmpty) {
        keys[AIProviderType.gemini.id] = result.token;
      }

      final updated = _session.copyWith(
        isSignedIn: true,
        userEmail: result.email,
        userDisplayName: result.displayName,
        sessionToken: result.token,
        authMethod: 'google_device',
        selectedProvider: AIProviderType.gemini,
        geminiEnabled: true,
        providerGoogleAccounts: accounts,
        apiKeys: keys,
      );
      await AuthSessionService.saveSession(updated);
      if (mounted) {
        setState(() {
          _session = updated;
          _signingIn = false;
        });
        widget.onCompleted(updated);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _signingIn = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google Sign-In error: $e')),
        );
      }
    }
  }

  Future<void> _toggleProvider(AIProviderType provider, bool enable) async {
    if (provider == AIProviderType.gemini) {
      // Allow toggling Gemini off only if another optional provider is enabled
      if (!enable && _session.enabledOptionalProviders.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enable another AI model first before toggling off Gemini.',
            ),
          ),
        );
        return;
      }
      final nextSelected = !enable && _session.selectedProvider == AIProviderType.gemini
          ? AIProviderType.fromId(_session.enabledOptionalProviders.first)
          : (enable ? AIProviderType.gemini : _session.selectedProvider);
      final updated = _session.copyWith(
        geminiEnabled: enable,
        selectedProvider: nextSelected,
      );
      await AuthSessionService.saveSession(updated);
      if (mounted) setState(() => _session = updated);
      return;
    }

    final nextOptional = Set<String>.from(_session.enabledOptionalProviders);
    final accounts = Map<String, String>.from(_session.providerGoogleAccounts);
    final keys = Map<String, String>.from(_session.apiKeys);

    if (enable) {
      // One-time Google account login for this model; saved permanently so 2nd time skips login
      if (!accounts.containsKey(provider.id)) {
        setState(() => _signingIn = true);
        try {
          final result = await _performGooglePick(provider);
          accounts[provider.id] = result.email;
          if (result.token.isNotEmpty) {
            keys[provider.id] = result.token;
          }
        } catch (e) {
          if (mounted) {
            setState(() => _signingIn = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Google Sign-In error: $e')),
            );
          }
          return;
        }
      }
      nextOptional.add(provider.id);
      final updated = _session.copyWith(
        enabledOptionalProviders: nextOptional,
        providerGoogleAccounts: accounts,
        apiKeys: keys,
        selectedProvider: provider,
      );
      await AuthSessionService.saveSession(updated);
      if (mounted) {
        setState(() {
          _session = updated;
          _signingIn = false;
        });
      }
    } else {
      nextOptional.remove(provider.id);
      final updated = _session.copyWith(
        enabledOptionalProviders: nextOptional,
        geminiEnabled: true,
        selectedProvider: _session.selectedProvider == provider
            ? AIProviderType.gemini
            : _session.selectedProvider,
      );
      await AuthSessionService.saveSession(updated);
      if (mounted) setState(() => _session = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;

    if (widget.isStartup) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.auto_awesome,
                  size: 72,
                  color: Color(0xFFD96B16),
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.t(lang, 'app_title'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF4A1C0B),
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppStrings.t(lang, 'login_step_title'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.t(lang, 'login_step_subtitle'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: _signingIn ? null : _loginStartupWithGoogle,
                  icon: _signingIn
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.account_circle),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      _signingIn
                          ? AppStrings.t(lang, 'signing_in')
                          : AppStrings.t(lang, 'login_with_google_btn'),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.verified_user, color: Colors.green.shade800),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.t(lang, 'data_secure_device'),
                          style: TextStyle(
                            color: Colors.green.shade900,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Settings / AI Switcher Mode (Second-time logins are already saved)
    final optionalProviders =
        AIProviderType.values.where((p) => !p.isCompulsory).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'select_ai_controller')),
        actions: [
          TextButton(
            onPressed: () => widget.onCompleted(_session),
            child: const Text('Done', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_signingIn) const LinearProgressIndicator(),
          Card(
            color: Theme.of(context)
                .colorScheme
                .primaryContainer
                .withValues(alpha: 0.4),
            child: Column(
              children: [
                SwitchListTile(
                  secondary:
                      const Icon(Icons.auto_awesome, color: Color(0xFFD96B16)),
                  title: const Text(
                    'Google Gemini (Default • Auto Model)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Account: ${_session.providerGoogleAccounts['gemini'] ?? _session.userEmail}\n'
                    '${(_session.apiKeys['gemini']?.isNotEmpty ?? false) ? "Gemini Live Key Connected" : "Instant Free AI Active (Tap key to connect Gemini Vision)"}',
                  ),
                  value: _session.geminiEnabled,
                  onChanged: (v) => _toggleProvider(AIProviderType.gemini, v),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            _openProviderKeyPortal(AIProviderType.gemini),
                        icon: const Icon(Icons.open_in_browser, size: 16),
                        label: const Text('Get Free Key'),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => _promptPasteKey(AIProviderType.gemini),
                        icon: const Icon(Icons.vpn_key, size: 16),
                        label: const Text('Paste Key'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Optional AI Models (1-Time Device Google Account Link)',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          ...optionalProviders.map((provider) {
            final isEnabled = _session.isProviderEnabled(provider);
            final savedAccount = _session.providerGoogleAccounts[provider.id];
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
                      savedAccount != null
                          ? 'Saved Google Account: $savedAccount'
                          : 'Tap to sign in once with device Google account',
                    ),
                    value: isEnabled,
                    onChanged: (v) => _toggleProvider(provider, v),
                  ),
                  if (isEnabled && provider.optionalModels.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue:
                                  provider.optionalModels.contains(currentModel)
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
                                        child: Text(m,
                                            overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              onChanged: (m) async {
                                if (m == null) return;
                                final models = Map<String, String>.from(
                                    _session.selectedModels);
                                models[provider.id] = m;
                                final updated = _session.copyWith(
                                  selectedModels: models,
                                  selectedProvider: provider,
                                );
                                await AuthSessionService.saveSession(updated);
                                if (mounted) setState(() => _session = updated);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Use'),
                            selected: _session.selectedProvider == provider,
                            onSelected: (_) async {
                              final updated =
                                  _session.copyWith(selectedProvider: provider);
                              await AuthSessionService.saveSession(updated);
                              if (mounted) setState(() => _session = updated);
                            },
                          ),
                          IconButton(
                            tooltip: 'Connect Key',
                            icon: Icon(
                              (_session.apiKeys[provider.id]?.isNotEmpty ?? false)
                                  ? Icons.verified
                                  : Icons.vpn_key_outlined,
                              size: 20,
                            ),
                            onPressed: () => _promptPasteKey(provider),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
