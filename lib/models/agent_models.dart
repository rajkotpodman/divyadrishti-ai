import 'dart:convert';
import 'kundali_models.dart';

enum AppLanguage {
  hiIN('hi-IN', 'Hindi', 'हिन्दी'),
  guIN('gu-IN', 'Gujarati', 'ગુજરાતી'),
  mrIN('mr-IN', 'Marathi', 'मराठी'),
  taIN('ta-IN', 'Tamil', 'தமிழ்'),
  teIN('te-IN', 'Telugu', 'తెలుగు'),
  knIN('kn-IN', 'Kannada', 'ಕನ್ನಡ'),
  mlIN('ml-IN', 'Malayalam', 'മലയാളം'),
  bnIN('bn-IN', 'Bengali', 'বাংলা'),
  paIN('pa-IN', 'Punjabi', 'ਪੰਜਾਬੀ'),
  orIN('or-IN', 'Odia', 'ଓଡ଼ିଆ'),
  asIN('as-IN', 'Assamese', 'অসমীয়া'),
  urIN('ur-IN', 'Urdu', 'اردو'),
  enIN('en-IN', 'English', 'English');

  final String localeCode;
  final String englishName;
  final String nativeName;

  const AppLanguage(this.localeCode, this.englishName, this.nativeName);

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (l) => l.localeCode == code,
      orElse: () => AppLanguage.hiIN,
    );
  }
}

enum AIProviderType {
  gemini(
    'gemini',
    'Google Gemini (Default)',
    'auto',
    true,
    isCompulsory: true,
    supportsDirectOAuth: true,
    optionalModels: [],
  ),
  openrouter(
    'openrouter',
    'OpenRouter (Free Multi-Model)',
    'meta-llama/llama-4-scout:free',
    true,
    isCompulsory: false,
    supportsDirectOAuth: true,
    optionalModels: [
      'meta-llama/llama-4-scout:free',
      'qwen/qwen2.5-vl-72b-instruct:free',
      'deepseek/deepseek-r1:free',
      'deepseek/deepseek-chat-v3:free',
      'mistralai/mistral-small-3.1-24b-instruct:free',
    ],
  ),
  groq(
    'groq',
    'Groq AI (Ultra-Fast)',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    true,
    isCompulsory: false,
    supportsDirectOAuth: false,
    optionalModels: [
      'meta-llama/llama-4-scout-17b-16e-instruct',
      'llama-3.3-70b-versatile',
      'qwen-qwq-32b',
    ],
  ),
  deepseek(
    'deepseek',
    'DeepSeek AI',
    'deepseek-chat',
    false,
    isCompulsory: false,
    supportsDirectOAuth: false,
    optionalModels: [
      'deepseek-chat',
      'deepseek-reasoner',
    ],
  ),
  cerebras(
    'cerebras',
    'Cerebras AI (Ultra-Fast)',
    'llama-3.3-70b',
    false,
    isCompulsory: false,
    supportsDirectOAuth: false,
    optionalModels: [
      'llama-3.3-70b',
      'qwen-3-32b',
    ],
  ),
  mistral(
    'mistral',
    'Mistral AI',
    'mistral-small-latest',
    true,
    isCompulsory: false,
    supportsDirectOAuth: false,
    optionalModels: [
      'mistral-small-latest',
      'pixtral-12b-2409',
    ],
  ),
  huggingface(
    'huggingface',
    'Hugging Face Inference',
    'Qwen/Qwen2.5-72B-Instruct',
    false,
    isCompulsory: false,
    supportsDirectOAuth: true,
    optionalModels: [
      'Qwen/Qwen2.5-72B-Instruct',
      'meta-llama/Llama-3.3-70B-Instruct',
      'google/gemma-3-27b-it',
    ],
  );

  final String id;
  final String displayName;
  final String defaultModel;
  final bool supportsVision;
  final bool isCompulsory;
  final bool supportsDirectOAuth;
  final List<String> optionalModels;

  const AIProviderType(
    this.id,
    this.displayName,
    this.defaultModel,
    this.supportsVision, {
    required this.isCompulsory,
    required this.supportsDirectOAuth,
    required this.optionalModels,
  });

  static AIProviderType fromId(String? id) {
    return AIProviderType.values.firstWhere(
      (p) => p.id == id,
      orElse: () => AIProviderType.gemini,
    );
  }
}

class AuthSession {
  final bool isSignedIn;
  final String userEmail;
  final String userDisplayName;
  final String authMethod; // 'google_device', 'offline_demo'
  final String sessionToken; // Google OAuth access/id token
  final AIProviderType selectedProvider;
  final bool geminiEnabled; // Default true; if toggled off, active optional provider uses Gemini's permanent memory
  final Set<String> enabledOptionalProviders;
  final Map<String, String> providerGoogleAccounts; // provider.id -> Google email (saved permanently)
  final Map<String, String> selectedModels; // For optional providers; Gemini is always 'auto'
  final Map<String, String> apiKeys; // Optional internal token cache

  const AuthSession({
    required this.isSignedIn,
    required this.userEmail,
    required this.userDisplayName,
    required this.authMethod,
    required this.sessionToken,
    required this.selectedProvider,
    required this.geminiEnabled,
    required this.enabledOptionalProviders,
    required this.providerGoogleAccounts,
    required this.selectedModels,
    required this.apiKeys,
  });

  factory AuthSession.empty() => const AuthSession(
        isSignedIn: false,
        userEmail: '',
        userDisplayName: '',
        authMethod: '',
        sessionToken: '',
        selectedProvider: AIProviderType.gemini,
        geminiEnabled: true,
        enabledOptionalProviders: {},
        providerGoogleAccounts: {},
        selectedModels: {},
        apiKeys: {},
      );

  String get activeApiKey => apiKeys[selectedProvider.id] ?? '';

  String activeModelFor(AIProviderType provider) {
    if (provider == AIProviderType.gemini) {
      return 'auto'; // Gemini model is always selected automatically
    }
    return selectedModels[provider.id] ?? provider.defaultModel;
  }

  bool isProviderEnabled(AIProviderType provider) {
    if (provider == AIProviderType.gemini) return geminiEnabled;
    return enabledOptionalProviders.contains(provider.id);
  }

  bool isProviderLoggedIn(AIProviderType provider) =>
      (providerGoogleAccounts[provider.id]?.isNotEmpty ?? false) ||
      (provider == AIProviderType.gemini && isSignedIn);

  AuthSession copyWith({
    bool? isSignedIn,
    String? userEmail,
    String? userDisplayName,
    String? authMethod,
    String? sessionToken,
    AIProviderType? selectedProvider,
    bool? geminiEnabled,
    Set<String>? enabledOptionalProviders,
    Map<String, String>? providerGoogleAccounts,
    Map<String, String>? selectedModels,
    Map<String, String>? apiKeys,
  }) {
    return AuthSession(
      isSignedIn: isSignedIn ?? this.isSignedIn,
      userEmail: userEmail ?? this.userEmail,
      userDisplayName: userDisplayName ?? this.userDisplayName,
      authMethod: authMethod ?? this.authMethod,
      sessionToken: sessionToken ?? this.sessionToken,
      selectedProvider: selectedProvider ?? this.selectedProvider,
      geminiEnabled: geminiEnabled ?? this.geminiEnabled,
      enabledOptionalProviders:
          enabledOptionalProviders ?? this.enabledOptionalProviders,
      providerGoogleAccounts:
          providerGoogleAccounts ?? this.providerGoogleAccounts,
      selectedModels: selectedModels ?? this.selectedModels,
      apiKeys: apiKeys ?? this.apiKeys,
    );
  }

  Map<String, dynamic> toJson() => {
        'isSignedIn': isSignedIn,
        'userEmail': userEmail,
        'userDisplayName': userDisplayName,
        'authMethod': authMethod,
        'sessionToken': sessionToken,
        'selectedProvider': selectedProvider.id,
        'geminiEnabled': geminiEnabled,
        'enabledOptionalProviders': enabledOptionalProviders.toList(),
        'providerGoogleAccounts': providerGoogleAccounts,
        'selectedModels': selectedModels,
        'apiKeys': apiKeys,
      };

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        isSignedIn: (json['isSignedIn'] as bool?) ?? false,
        userEmail: (json['userEmail'] as String?) ?? '',
        userDisplayName: (json['userDisplayName'] as String?) ?? '',
        authMethod: (json['authMethod'] as String?) ?? '',
        sessionToken: (json['sessionToken'] as String?) ?? '',
        selectedProvider:
            AIProviderType.fromId(json['selectedProvider'] as String?),
        geminiEnabled: (json['geminiEnabled'] as bool?) ?? true,
        enabledOptionalProviders:
            ((json['enabledOptionalProviders'] as List<dynamic>?) ?? [])
                .map((e) => e.toString())
                .toSet(),
        providerGoogleAccounts:
            (json['providerGoogleAccounts'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, v.toString()),
                ) ??
                {},
        selectedModels:
            (json['selectedModels'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, v.toString()),
                ) ??
                {},
        apiKeys: (json['apiKeys'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, v.toString()),
            ) ??
            {},
      );
}

enum QuestionType {
  textOrVoice,
  choice,
  date,
  time,
  numberOrVoice,
  imageUpload,
}

class InterviewQuestion {
  final String id;
  final String categoryKey;
  final QuestionType type;
  final bool required;
  final Map<AppLanguage, String> localizedText;
  final Map<AppLanguage, List<String>>? localizedOptions;
  final bool Function(Map<String, String> answers)? condition;

  const InterviewQuestion({
    required this.id,
    required this.categoryKey,
    required this.type,
    required this.required,
    required this.localizedText,
    this.localizedOptions,
    this.condition,
  });

  String textFor(AppLanguage lang) =>
      localizedText[lang] ?? localizedText[AppLanguage.guIN]!;

  List<String> optionsFor(AppLanguage lang) =>
      localizedOptions?[lang] ??
      localizedOptions?[AppLanguage.guIN] ??
      const [];
}

class AgentReport {
  final String kundaliOverview;
  final String horoscopeReading;
  final String palmistryReading;
  final String faceReading;
  final String bodySamudrikReading;
  final String futurePredictions;
  final String remediesAndGuidance;
  final DateTime generatedAt;

  const AgentReport({
    required this.kundaliOverview,
    required this.horoscopeReading,
    required this.palmistryReading,
    required this.faceReading,
    required this.bodySamudrikReading,
    required this.futurePredictions,
    required this.remediesAndGuidance,
    required this.generatedAt,
  });

  Map<String, dynamic> toJson() => {
        'kundaliOverview': kundaliOverview,
        'horoscopeReading': horoscopeReading,
        'palmistryReading': palmistryReading,
        'faceReading': faceReading,
        'bodySamudrikReading': bodySamudrikReading,
        'futurePredictions': futurePredictions,
        'remediesAndGuidance': remediesAndGuidance,
        'generatedAt': generatedAt.toIso8601String(),
      };

  factory AgentReport.fromJson(Map<String, dynamic> json) => AgentReport(
        kundaliOverview: (json['kundaliOverview'] as String?) ?? '',
        horoscopeReading: (json['horoscopeReading'] as String?) ?? '',
        palmistryReading: (json['palmistryReading'] as String?) ?? '',
        faceReading: (json['faceReading'] as String?) ?? '',
        bodySamudrikReading: (json['bodySamudrikReading'] as String?) ?? '',
        futurePredictions: (json['futurePredictions'] as String?) ?? '',
        remediesAndGuidance: (json['remediesAndGuidance'] as String?) ?? '',
        generatedAt: DateTime.tryParse(json['generatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class AgentChatMessage {
  final String role; // 'user' or 'assistant'
  final String text;
  final DateTime timestamp;

  const AgentChatMessage({
    required this.role,
    required this.text,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'role': role,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
      };

  factory AgentChatMessage.fromJson(Map<String, dynamic> json) =>
      AgentChatMessage(
        role: (json['role'] as String?) ?? 'user',
        text: (json['text'] as String?) ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
      );
}

class UserAgentProfile {
  final String agentId;
  final DateTime createdAt;
  final AppLanguage language;
  final AIProviderType aiProvider;
  final Map<String, String> answers;
  final Map<String, String> photoPaths; // questionId -> local file path
  final BirthProfile birthProfile;
  final Map<String, dynamic> calculatedKundaliSummary;
  final AgentReport report;
  final List<AgentChatMessage> chatHistory;

  const UserAgentProfile({
    required this.agentId,
    required this.createdAt,
    required this.language,
    required this.aiProvider,
    required this.answers,
    required this.photoPaths,
    required this.birthProfile,
    required this.calculatedKundaliSummary,
    required this.report,
    required this.chatHistory,
  });

  String get displayName => answers['q1_name']?.trim().isNotEmpty == true
      ? answers['q1_name']!.trim()
      : birthProfile.name;

  UserAgentProfile copyWith({
    AgentReport? report,
    List<AgentChatMessage>? chatHistory,
    AIProviderType? aiProvider,
  }) {
    return UserAgentProfile(
      agentId: agentId,
      createdAt: createdAt,
      language: language,
      aiProvider: aiProvider ?? this.aiProvider,
      answers: answers,
      photoPaths: photoPaths,
      birthProfile: birthProfile,
      calculatedKundaliSummary: calculatedKundaliSummary,
      report: report ?? this.report,
      chatHistory: chatHistory ?? this.chatHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'agentId': agentId,
        'createdAt': createdAt.toIso8601String(),
        'language': language.localeCode,
        'aiProvider': aiProvider.id,
        'answers': answers,
        'photoPaths': photoPaths,
        'birthProfile': birthProfile.toJson(),
        'calculatedKundaliSummary': calculatedKundaliSummary,
        'report': report.toJson(),
        'chatHistory': chatHistory.map((m) => m.toJson()).toList(),
      };

  factory UserAgentProfile.fromJson(Map<String, dynamic> json) =>
      UserAgentProfile(
        agentId: json['agentId'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        language: AppLanguage.fromCode(json['language'] as String?),
        aiProvider: AIProviderType.fromId(json['aiProvider'] as String?),
        answers: (json['answers'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v.toString()),
        ),
        photoPaths: (json['photoPaths'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v.toString()),
        ),
        birthProfile: BirthProfile.fromJson(
          json['birthProfile'] as Map<String, dynamic>,
        ),
        calculatedKundaliSummary:
            (json['calculatedKundaliSummary'] as Map<String, dynamic>?) ?? {},
        report: AgentReport.fromJson(json['report'] as Map<String, dynamic>),
        chatHistory: ((json['chatHistory'] as List<dynamic>?) ?? [])
            .map((e) => AgentChatMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}
