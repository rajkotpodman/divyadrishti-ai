import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'data/app_strings.dart';
import 'engine/kundali_engine.dart';
import 'models/agent_models.dart';
import 'models/kundali_models.dart';
import 'screens/about_privacy_screen.dart';
import 'screens/agent_chat_screen.dart';
import 'screens/agent_report_screen.dart';
import 'screens/auth_provider_screen.dart';
import 'screens/birth_form_screen.dart';
import 'screens/interview_screen.dart';
import 'screens/kundali_detail_screen.dart';
import 'screens/language_onboarding_screen.dart';
import 'screens/milan_screen.dart';
import 'services/agent_storage.dart';
import 'services/ai_provider_service.dart';
import 'services/auth_session_service.dart';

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
  AppLanguage? _language;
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
        _language = savedLang;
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

    if (_language == null) {
      return LanguageOnboardingScreen(
        initialLanguage: AppLanguage.guIN,
        onLanguageConfirmed: (selected) async {
          await AuthSessionService.saveLanguage(selected);
          setState(() => _language = selected);
        },
      );
    }

    if (!_session.isSignedIn) {
      return AuthProviderScreen(
        language: _language!,
        initialSession: _session,
        onCompleted: (updated) {
          setState(() => _session = updated);
        },
      );
    }

    return DivyaDrishtiHomeShell(
      language: _language!,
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
    var agents = await AgentStorage.loadAgents();
    var activeId = await AgentStorage.loadActiveAgentId();

    if (agents.isEmpty) {
      final sampleBirth = BirthProfile(
        id: 'sample_agent_1',
        name: 'Aarav Patel (Sample)',
        birthDateTime: DateTime(1995, 8, 15, 10, 30),
        placeName: 'Rajkot, Gujarat',
        latitude: 22.3039,
        longitude: 70.8022,
        timezoneOffsetHours: 5.5,
        gender: 'Male',
      );
      final chart = KundaliEngine.calculate(sampleBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService();
      final res = await ai.generateFullReport(
        provider: widget.session.selectedProvider,
        apiKey: '',
        language: widget.language,
        answers: {
          'q1_name': sampleBirth.name,
          'q4_birth_place': sampleBirth.placeName,
          'q27_height': '5 ft 9 in',
          'q28_weight': '70',
        },
        photoPaths: const {},
        kundaliSummary: summary,
      );
      final sampleAgent = UserAgentProfile(
        agentId: sampleBirth.id,
        createdAt: DateTime.now(),
        language: widget.language,
        aiProvider: widget.session.selectedProvider,
        answers: {
          'q1_name': sampleBirth.name,
          'q4_birth_place': sampleBirth.placeName,
          'q27_height': '5 ft 9 in',
          'q28_weight': '70',
        },
        photoPaths: const {},
        birthProfile: sampleBirth,
        calculatedKundaliSummary: summary,
        report: res.report,
        chatHistory: const [],
      );
      agents = [sampleAgent];
      activeId = sampleAgent.agentId;
      await AgentStorage.saveAgents(agents);
      await AgentStorage.saveActiveAgentId(activeId);
    }

    if (activeId == null || !agents.any((a) => a.agentId == activeId)) {
      activeId = agents.first.agentId;
    }

    if (mounted) {
      setState(() {
        _agents = agents;
        _activeAgentId = activeId;
        _loading = false;
      });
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
        apiKey: '',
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
      setState(() {
        _agents = [agent, ..._agents];
        _activeAgentId = agent.agentId;
      });
      await AgentStorage.saveAgents(_agents);
      await AgentStorage.saveActiveAgentId(agent.agentId);
    }
  }

  Future<void> _updateAgent(UserAgentProfile updated) async {
    setState(() {
      _agents = _agents
          .map((a) => a.agentId == updated.agentId ? updated : a)
          .toList();
    });
    await AgentStorage.saveAgents(_agents);
  }

  Future<void> _deleteAgent(UserAgentProfile agent) async {
    if (_agents.length <= 1) return;
    setState(() {
      _agents = _agents.where((a) => a.agentId != agent.agentId).toList();
      if (_activeAgentId == agent.agentId) {
        _activeAgentId = _agents.first.agentId;
      }
    });
    await AgentStorage.saveAgents(_agents);
    if (_activeAgentId != null) {
      await AgentStorage.saveActiveAgentId(_activeAgentId!);
    }
  }

  Future<void> _openSettingsAuth() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AuthProviderScreen(
          language: widget.language,
          initialSession: widget.session,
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
            tooltip: 'New 30+ Q&A Voice Interview',
            icon: const Icon(Icons.record_voice_over),
            onPressed: _startNewVoiceInterview,
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'lang') _openLanguagePicker();
              if (v == 'auth') _openSettingsAuth();
              if (v == 'about') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('About & Privacy')),
                      body: const AboutPrivacyScreen(),
                    ),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'lang', child: Text('Change Language')),
              PopupMenuItem(
                  value: 'auth', child: Text('Google & AI Provider Setup')),
              PopupMenuItem(value: 'about', child: Text('Privacy & Disclaimer')),
            ],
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
                    : const SizedBox.shrink(),
                chartData != null
                    ? KundaliDetailView(chartData: chartData)
                    : const SizedBox.shrink(),
                active != null
                    ? AgentChatScreen(
                        agent: active,
                        apiKey: widget.session.activeApiKey,
                        session: widget.session,
                        onAgentUpdated: _updateAgent,
                      )
                    : const SizedBox.shrink(),
                MilanScreen(
                  profiles: _agents.map((a) => a.birthProfile).toList(),
                  onAddProfileRequested: _addQuickBirthProfile,
                ),
                _buildAgentsTab(),
              ],
            ),
      floatingActionButton: _navIndex == 4
          ? FloatingActionButton.extended(
              onPressed: _startNewVoiceInterview,
              icon: const Icon(Icons.mic),
              label: const Text('30+ Q&A Interview'),
            )
          : null,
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
            icon: const Icon(Icons.smart_toy_outlined),
            selectedIcon: const Icon(Icons.smart_toy),
            label: AppStrings.t(lang, 'tab_agents'),
          ),
        ],
      ),
    );
  }

  Widget _buildAgentsTab() {
    final dtFmt = DateFormat('dd MMM yyyy');
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _agents.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final a = _agents[i];
        final isSel = a.agentId == _activeAgentId;
        return Card(
          color: isSel
              ? Theme.of(context)
                  .colorScheme
                  .primaryContainer
                  .withValues(alpha: 0.45)
              : null,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.smart_toy)),
            title: Text(
              a.displayName,
              style: TextStyle(
                fontWeight: isSel ? FontWeight.bold : FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${a.birthProfile.placeName} • ${dtFmt.format(a.birthProfile.birthDateTime)}\n'
              'AI: ${a.aiProvider.displayName} • ${a.answers.length} answers',
            ),
            isThreeLine: true,
            onTap: () async {
              setState(() {
                _activeAgentId = a.agentId;
                _navIndex = 0;
              });
              await AgentStorage.saveActiveAgentId(a.agentId);
            },
            trailing: _agents.length > 1
                ? IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteAgent(a),
                  )
                : null,
          ),
        );
      },
    );
  }
}
