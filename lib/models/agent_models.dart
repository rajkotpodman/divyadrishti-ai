import 'dart:convert';
import 'kundali_models.dart';

enum AppLanguage {
  guIN('gu-IN', 'Gujarati', 'ગુજરાતી'),
  hiIN('hi-IN', 'Hindi', 'हिन्दी'),
  enIN('en-IN', 'English', 'English');

  final String localeCode;
  final String englishName;
  final String nativeName;

  const AppLanguage(this.localeCode, this.englishName, this.nativeName);

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (l) => l.localeCode == code,
      orElse: () => AppLanguage.guIN,
    );
  }
}

enum AIProviderType {
  gemini('gemini', 'Google Gemini', 'gemini-2.5-flash', true),
  deepseek('deepseek', 'DeepSeek AI', 'deepseek-chat', false),
  groq('groq', 'Groq AI', 'meta-llama/llama-4-scout-17b-16e-instruct', true);

  final String id;
  final String displayName;
  final String defaultModel;
  final bool supportsVision;

  const AIProviderType(
    this.id,
    this.displayName,
    this.defaultModel,
    this.supportsVision,
  );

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
  final String authMethod; // 'google_browser', 'provider_browser', 'manual_key'
  final AIProviderType selectedProvider;
  final Map<String, String> apiKeys; // provider.id -> apiKey

  const AuthSession({
    required this.isSignedIn,
    required this.userEmail,
    required this.userDisplayName,
    required this.authMethod,
    required this.selectedProvider,
    required this.apiKeys,
  });

  factory AuthSession.empty() => const AuthSession(
        isSignedIn: false,
        userEmail: '',
        userDisplayName: '',
        authMethod: '',
        selectedProvider: AIProviderType.gemini,
        apiKeys: {},
      );

  String get activeApiKey => apiKeys[selectedProvider.id] ?? '';

  AuthSession copyWith({
    bool? isSignedIn,
    String? userEmail,
    String? userDisplayName,
    String? authMethod,
    AIProviderType? selectedProvider,
    Map<String, String>? apiKeys,
  }) {
    return AuthSession(
      isSignedIn: isSignedIn ?? this.isSignedIn,
      userEmail: userEmail ?? this.userEmail,
      userDisplayName: userDisplayName ?? this.userDisplayName,
      authMethod: authMethod ?? this.authMethod,
      selectedProvider: selectedProvider ?? this.selectedProvider,
      apiKeys: apiKeys ?? this.apiKeys,
    );
  }

  Map<String, dynamic> toJson() => {
        'isSignedIn': isSignedIn,
        'userEmail': userEmail,
        'userDisplayName': userDisplayName,
        'authMethod': authMethod,
        'selectedProvider': selectedProvider.id,
        'apiKeys': apiKeys,
      };

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        isSignedIn: (json['isSignedIn'] as bool?) ?? false,
        userEmail: (json['userEmail'] as String?) ?? '',
        userDisplayName: (json['userDisplayName'] as String?) ?? '',
        authMethod: (json['authMethod'] as String?) ?? '',
        selectedProvider:
            AIProviderType.fromId(json['selectedProvider'] as String?),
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
