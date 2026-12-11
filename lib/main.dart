import 'package:flutter/material.dart';
import 'data/app_strings.dart';
import 'engine/kundali_engine.dart';
import 'models/agent_models.dart';
import 'models/kundali_models.dart';
import 'screens/agent_chat_screen.dart';
import 'screens/agent_report_screen.dart';
import 'screens/auth_provider_screen.dart';
import 'screens/birth_form_screen.dart';
import 'screens/interview_screen.dart';
import 'screens/kundali_detail_screen.dart';
import 'screens/language_onboarding_screen.dart';
import 'screens/milan_screen.dart';
import 'screens/pro_about_screen.dart';
import 'services/agent_storage.dart';
import 'services/ai_provider_service.dart';
import 'services/auth_session_service.dart';
import 'services/gemini_memory_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DivyaDrishtiApp());
}

class DivyaDrishtiApp extends StatelessWidget {
  const DivyaDrishtiApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFFD96B16); // Sacred Saffron
    return MaterialApp(
      title: 'DivyaDrishti AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFFDF8F2),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Color(0xFF4A1C0B),
          foregroundColor: Colors.white,
        ),
      ),
      home: const AppBootstrap(),
    );
  }
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  bool _loading = true;
  AppLanguage _language = AppLanguage.hiIN; // Default Hindi
  AuthSession _session = AuthSession.empty();

  @override
  void initState() {
    super.initState();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    final savedLang = await AuthSessionService.loadSavedLanguage();
    final savedSession = await AuthSessionService.loadSession();
    if (mounted) {
      setState(() {
        _language = savedLang ?? AppLanguage.hiIN;
        _session = savedSession;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // First step at startup: Login with your Google Account -> direct to Gemini
    if (!_session.isSignedIn) {
      return AuthProviderScreen(
        language: _language,
        initialSession: _session,
        isStartup: true,
        onCompleted: (updated) async {
          await AuthSessionService.saveLanguage(_language);
          setState(() => _session = updated);
        },
      );
    }

    return DivyaDrishtiHomeShell(
      language: _language,
      session: _session,
      onLanguageChanged: (lang) async {
        await AuthSessionService.saveLanguage(lang);
        setState(() => _language = lang);
      },
      onSessionChanged: (updated) async {
        await AuthSessionService.saveSession(updated);
        setState(() => _session = updated);
      },
    );
  }
}

class DivyaDrishtiHomeShell extends StatefulWidget {
  final AppLanguage language;
  final AuthSession session;
  final Future<void> Function(AppLanguage) onLanguageChanged;
  final Future<void> Function(AuthSession) onSessionChanged;

  const DivyaDrishtiHomeShell({
    super.key,
    required this.language,
    required this.session,
    required this.onLanguageChanged,
    required this.onSessionChanged,
  });

  @override
  State<DivyaDrishtiHomeShell> createState() => _DivyaDrishtiHomeShellState();
}

class _DivyaDrishtiHomeShellState extends State<DivyaDrishtiHomeShell> {
  int _navIndex = 0;
  List<UserAgentProfile> _agents = [];
  String? _activeAgentId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAgents();
  }

  Future<void> _loadAgents() async {
    final agents = await AgentStorage.loadAgents();
    var activeId = await AgentStorage.loadActiveAgentId();

    if (agents.isNotEmpty &&
        (activeId == null || !agents.any((a) => a.agentId == activeId))) {
      activeId = agents.first.agentId;
    }

    if (mounted) {
      setState(() {
        _agents = agents;
        _activeAgentId = activeId;
        _loading = false;
      });
      // If user has no profile yet, go straight into the 30+ Question Interview in default language (Hindi)
      if (agents.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _startNewVoiceInterview();
        });
      }
    }
  }

  UserAgentProfile? get _activeAgent {
    if (_agents.isEmpty || _activeAgentId == null) return null;
    return _agents.firstWhere(
      (a) => a.agentId == _activeAgentId,
      orElse: () => _agents.first,
    );
  }

  Future<void> _startNewVoiceInterview() async {
    final created = await Navigator.of(context).push<UserAgentProfile>(
      MaterialPageRoute(
        builder: (_) => InterviewScreen(
          language: widget.language,
          session: widget.session,
        ),
      ),
    );
    if (created != null) {
      await GeminiMemoryService.savePermanentMemory(created);
      setState(() {
        _agents = [created, ..._agents];
        _activeAgentId = created.agentId;
        _navIndex = 0;
      });
      await AgentStorage.saveAgents(_agents);
      await AgentStorage.saveActiveAgentId(created.agentId);
    }
  }

  Future<void> _addQuickBirthProfile() async {
    final created = await Navigator.of(context).push<BirthProfile>(
      MaterialPageRoute(builder: (_) => const BirthFormScreen()),
    );
    if (created != null) {
      final chart = KundaliEngine.calculate(created);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final res = await AIProviderService().generateFullReport(
        provider: widget.session.selectedProvider,
        apiKey: widget.session.activeApiKey,
        session: widget.session,
        language: widget.language,
        answers: {'q1_name': created.name, 'q4_birth_place': created.placeName},
        photoPaths: const {},
        kundaliSummary: summary,
      );
      final agent = UserAgentProfile(
        agentId: created.id,
        createdAt: DateTime.now(),
        language: widget.language,
        aiProvider: widget.session.selectedProvider,
        answers: {'q1_name': created.name, 'q4_birth_place': created.placeName},
        photoPaths: const {},
        birthProfile: created,
        calculatedKundaliSummary: summary,
        report: res.report,
        chatHistory: const [],
      );
      await GeminiMemoryService.savePermanentMemory(agent);
      setState(() {
        _agents = [agent, ..._agents];
        _activeAgentId = agent.agentId;
      });
      await AgentStorage.saveAgents(_agents);
      await AgentStorage.saveActiveAgentId(agent.agentId);
    }
  }

  Future<void> _updateAgent(UserAgentProfile updated) async {
    await GeminiMemoryService.savePermanentMemory(updated);
    setState(() {
      _agents = _agents
          .map((a) => a.agentId == updated.agentId ? updated : a)
          .toList();
    });
    await AgentStorage.saveAgents(_agents);
  }

  Future<void> _openSettingsAuth() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AuthProviderScreen(
          language: widget.language,
          initialSession: widget.session,
          isStartup: false,
          onCompleted: (updated) async {
            await widget.onSessionChanged(updated);
            if (mounted) Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Future<void> _openLanguagePicker() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LanguageOnboardingScreen(
          initialLanguage: widget.language,
          onLanguageConfirmed: (lang) async {
            await widget.onLanguageChanged(lang);
            if (mounted) Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    final active = _activeAgent;
    final chartData =
        active != null ? KundaliEngine.calculate(active.birthProfile) : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(active?.displayName ?? AppStrings.t(lang, 'app_title')),
        actions: [
          IconButton(
            tooltip: AppStrings.t(lang, 'interview_title'),
            icon: const Icon(Icons.record_voice_over),
            onPressed: _startNewVoiceInterview,
          ),
          IconButton(
            tooltip: AppStrings.t(lang, 'select_ai_controller'),
            icon: const Icon(Icons.psychology),
            onPressed: _openSettingsAuth,
          ),
          IconButton(
            tooltip: AppStrings.t(lang, 'choose_language'),
            icon: const Icon(Icons.translate),
            onPressed: _openLanguagePicker,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _navIndex,
              children: [
                active != null
                    ? AgentReportScreen(agent: active)
                    : _buildEmptyProfilePrompt(lang),
                chartData != null
                    ? KundaliDetailView(chartData: chartData, language: lang)
                    : _buildEmptyProfilePrompt(lang),
                active != null
                    ? AgentChatScreen(
                        agent: active,
                        apiKey: widget.session.activeApiKey,
                        session: widget.session,
                        onAgentUpdated: _updateAgent,
                      )
                    : _buildEmptyProfilePrompt(lang),
                MilanScreen(
                  profiles: _agents.map((a) => a.birthProfile).toList(),
                  onAddProfileRequested: _addQuickBirthProfile,
                ),
                ProAboutScreen(language: lang),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome),
            label: AppStrings.t(lang, 'tab_agent_report'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view),
            label: AppStrings.t(lang, 'tab_kundali'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat_bubble),
            label: AppStrings.t(lang, 'tab_ask_ai'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline),
            selectedIcon: const Icon(Icons.favorite),
            label: AppStrings.t(lang, 'tab_milan'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.workspace_premium_outlined),
            selectedIcon: const Icon(Icons.workspace_premium),
            label: AppStrings.t(lang, 'tab_pro_about'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyProfilePrompt(AppLanguage lang) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.record_voice_over, size: 60, color: Color(0xFFD96B16)),
            const SizedBox(height: 16),
            Text(
              AppStrings.t(lang, 'interview_title'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _startNewVoiceInterview,
              icon: const Icon(Icons.mic),
              label: Text(AppStrings.t(lang, 'create_my_agent')),
            ),
          ],
        ),
      ),
    );
  }
}
