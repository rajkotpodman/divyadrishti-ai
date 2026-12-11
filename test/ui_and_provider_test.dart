import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vedic_kundali/engine/kundali_engine.dart';
import 'package:vedic_kundali/main.dart';
import 'package:vedic_kundali/models/agent_models.dart';
import 'package:vedic_kundali/models/kundali_models.dart';
import 'package:vedic_kundali/screens/auth_provider_screen.dart';
import 'package:vedic_kundali/screens/language_onboarding_screen.dart';
import 'package:vedic_kundali/screens/pro_about_screen.dart';
import 'package:vedic_kundali/services/ai_provider_service.dart';
import 'package:vedic_kundali/services/gemini_memory_service.dart';
import 'package:vedic_kundali/widgets/kundali_chart_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Mocked HTTP AIProviderService Tests (Gemini, Groq, DeepSeek)', () {
    test(
        'Gemini mocked response auto-discovers model & parses all 7 report sections',
        () async {
      final sampleBirth = BirthProfile(
        id: 'mock_1',
        name: 'Kiran',
        birthDateTime: DateTime(1994, 2, 29, 0, 15),
        placeName: 'London, UK',
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneOffsetHours: 0.0,
      );

      final mockClient = MockClient((req) async {
        expect(req.url.host, 'generativelanguage.googleapis.com');
        if (req.method == 'GET' && req.url.path.endsWith('/v1beta/models')) {
          return http.Response(
            jsonEncode({
              'models': [
                {
                  'name': 'models/gemini-auto-discovered-flash',
                  'supportedGenerationMethods': ['generateContent'],
                },
              ],
            }),
            200,
          );
        }
        expect(req.url.path.contains('gemini-auto-discovered-flash'), true);
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'kundaliOverview': 'Gemini Lagna Overview',
                        'horoscopeReading': 'Gemini Horoscope',
                        'palmistryReading': 'Gemini Palm',
                        'faceReading': 'Gemini Face',
                        'bodySamudrikReading': 'Gemini Body',
                        'futurePredictions': 'Gemini Future',
                        'remediesAndGuidance': 'Gemini Remedies',
                      }),
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final chart = KundaliEngine.calculate(sampleBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService(client: mockClient);

      final res = await ai.generateFullReport(
        provider: AIProviderType.gemini,
        apiKey: 'AIza_mock_key',
        language: AppLanguage.hiIN,
        answers: const {'q1_name': 'Kiran'},
        photoPaths: const {},
        kundaliSummary: summary,
      );

      expect(res.notice, isNull);
      expect(res.report.kundaliOverview, 'Gemini Lagna Overview');
      expect(res.report.futurePredictions, 'Gemini Future');
    });

    test('DeepSeek emits text-only vision notice when photos exist', () async {
      final sampleBirth = BirthProfile(
        id: 'mock_2',
        name: 'Kiran',
        birthDateTime: DateTime(1994, 2, 29, 0, 15),
        placeName: 'London, UK',
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneOffsetHours: 0.0,
      );

      final mockClient = MockClient((req) async {
        expect(req.url.host, 'api.deepseek.com');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'kundaliOverview': 'DeepSeek Overview',
                    'horoscopeReading': 'DeepSeek Horoscope',
                    'palmistryReading': 'Structural Palm Note',
                    'faceReading': 'Structural Face Note',
                    'bodySamudrikReading': 'Structural Body Note',
                    'futurePredictions': 'DeepSeek Future',
                    'remediesAndGuidance': 'DeepSeek Remedies',
                  }),
                },
              },
            ],
          }),
          200,
        );
      });

      final chart = KundaliEngine.calculate(sampleBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService(client: mockClient);

      final res = await ai.generateFullReport(
        provider: AIProviderType.deepseek,
        apiKey: 'sk_deepseek_mock',
        language: AppLanguage.hiIN,
        answers: const {'q1_name': 'Kiran'},
        photoPaths: const {'p3_left_palm': '/fake/palm.jpg'},
        kundaliSummary: summary,
      );

      expect(res.notice, isNotNull);
      expect(res.notice!.contains('text-only'), true);
      expect(res.report.kundaliOverview, 'DeepSeek Overview');
    });

    test('Groq HTTP 500 gracefully falls back without crashing', () async {
      final sampleBirth = BirthProfile(
        id: 'mock_3',
        name: 'Kiran',
        birthDateTime: DateTime(1994, 2, 29, 0, 15),
        placeName: 'London, UK',
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneOffsetHours: 0.0,
      );

      final mockClient = MockClient((req) async {
        expect(req.url.host, 'api.groq.com');
        return http.Response('Internal Server Error', 500);
      });

      final chart = KundaliEngine.calculate(sampleBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService(client: mockClient);

      final res = await ai.generateFullReport(
        provider: AIProviderType.groq,
        apiKey: 'gsk_mock',
        language: AppLanguage.hiIN,
        answers: const {'q1_name': 'Kiran'},
        photoPaths: const {},
        kundaliSummary: summary,
      );

      expect(res.notice, isNotNull);
      expect(res.report.kundaliOverview.contains('Kiran'), true);
    });

    test('Zero-Key Instant Free AI answers follow-up questions live', () async {
      final mockClient = MockClient((req) async {
        expect(req.url.toString(), 'https://text.pollinations.ai/openai');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'आपकी कुंडली के अनुसार करियर में उन्नति है।'},
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final birth = BirthProfile(
        id: 'free_1',
        name: 'Asha',
        birthDateTime: DateTime(1996, 6, 12, 8, 30),
        placeName: 'Surat',
        latitude: 21.1702,
        longitude: 72.8311,
      );
      final chart = KundaliEngine.calculate(birth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final agent = UserAgentProfile(
        agentId: 'free_1',
        createdAt: DateTime.now(),
        language: AppLanguage.hiIN,
        aiProvider: AIProviderType.gemini,
        answers: const {'q1_name': 'Asha'},
        photoPaths: const {},
        birthProfile: birth,
        calculatedKundaliSummary: summary,
        report: AgentReport(
          kundaliOverview: 'Overview',
          horoscopeReading: '',
          palmistryReading: '',
          faceReading: '',
          bodySamudrikReading: '',
          futurePredictions: '',
          remediesAndGuidance: '',
          generatedAt: DateTime.now(),
        ),
        chatHistory: const [],
      );

      final ai = AIProviderService(client: mockClient);
      final reply = await ai.askFollowUp(
        agent: agent,
        apiKey: '',
        question: 'मेरा करियर कैसा रहेगा?',
      );
      expect(reply, 'आपकी कुंडली के अनुसार करियर में उन्नति है।');
    });

    test('Offline smart Kundali analyzer gives distinct answers per topic',
        () async {
      final mockClient =
          MockClient((_) async => http.Response('Offline', 503));

      final birth = BirthProfile(
        id: 'off_1',
        name: 'Raj',
        birthDateTime: DateTime(1995, 8, 15, 10, 30),
        placeName: 'Rajkot',
        latitude: 22.3039,
        longitude: 70.8022,
      );
      final chart = KundaliEngine.calculate(birth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final agent = UserAgentProfile(
        agentId: 'off_1',
        createdAt: DateTime.now(),
        language: AppLanguage.hiIN,
        aiProvider: AIProviderType.gemini,
        answers: const {'q1_name': 'Raj', 'q6_occupation_type': 'व्यापार'},
        photoPaths: const {},
        birthProfile: birth,
        calculatedKundaliSummary: summary,
        report: AgentReport(
          kundaliOverview: 'Overview',
          horoscopeReading: '',
          palmistryReading: '',
          faceReading: '',
          bodySamudrikReading: '',
          futurePredictions: '',
          remediesAndGuidance: '',
          generatedAt: DateTime.now(),
        ),
        chatHistory: const [],
      );

      final ai = AIProviderService(client: mockClient);
      final careerReply = await ai.askFollowUp(
        agent: agent,
        apiKey: '',
        question: 'मेरा करियर और नौकरी कैसा रहेगा?',
      );
      final marriageReply = await ai.askFollowUp(
        agent: agent,
        apiKey: '',
        question: 'मेरी शादी कब होगी?',
      );

      expect(careerReply, isNot(equals(marriageReply)));
      expect(careerReply.contains('शनि'), true);
      expect(marriageReply.contains('शुक्र'), true);
    });
  });

  group('Gemini Permanent Memory & Cross-Model Reference Tests', () {
    test('GeminiMemoryService persists user profile & shares across models',
        () async {
      SharedPreferences.setMockInitialValues({});
      final birth = BirthProfile(
        id: 'mem_1',
        name: 'Rohan',
        birthDateTime: DateTime(1996, 4, 10, 9, 15),
        placeName: 'Jaipur, Rajasthan',
        latitude: 26.9124,
        longitude: 75.7873,
      );
      final agent = UserAgentProfile(
        agentId: 'mem_1',
        createdAt: DateTime(2026, 12, 11),
        language: AppLanguage.hiIN,
        aiProvider: AIProviderType.gemini,
        answers: const {'q1_name': 'Rohan', 'q6_occupation_type': 'नौकरी'},
        photoPaths: const {'p3_left_palm': '/path/left.jpg'},
        birthProfile: birth,
        calculatedKundaliSummary: const {'lagna': 'Vrishabha'},
        report: AgentReport(
          kundaliOverview: 'Overview',
          horoscopeReading: 'Horoscope',
          palmistryReading: 'Palm',
          faceReading: 'Face',
          bodySamudrikReading: 'Body',
          futurePredictions: 'Future',
          remediesAndGuidance: 'Remedies',
          generatedAt: DateTime(2026, 12, 11),
        ),
        chatHistory: const [],
      );

      await GeminiMemoryService.savePermanentMemory(agent);
      final loaded = await GeminiMemoryService.loadPermanentMemory();
      expect(loaded, isNotNull);
      expect(loaded!['agentId'], 'mem_1');

      final ctx = GeminiMemoryService.buildCrossModelContext(agent);
      expect(ctx.contains('Rohan'), true);
      expect(ctx.contains('Vrishabha'), true);
      expect(ctx.contains('Ashtakoota Gun Milan'), true);
    });
  });

  group('Widget & End-to-End UI Flow Tests', () {
    testWidgets('LanguageOnboardingScreen lists all 13 Indian languages',
        (tester) async {
      AppLanguage? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          home: LanguageOnboardingScreen(
            initialLanguage: AppLanguage.hiIN,
            onLanguageConfirmed: (l) => confirmed = l,
          ),
        ),
      );

      expect(AppLanguage.values.length, 13);
      expect(find.text('हिन्दी'), findsOneWidget);
      await tester.tap(find.text('ગુજરાતી'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(confirmed, AppLanguage.guIN);
    });

    testWidgets(
        'Startup AuthProviderScreen shows Login with Google Account and saves permanently',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      AuthSession? completed;
      await tester.pumpWidget(
        MaterialApp(
          home: AuthProviderScreen(
            language: AppLanguage.hiIN,
            initialSession: AuthSession.empty(),
            isStartup: true,
            googleSignInOverride: (provider) async => (
              email: 'user@gmail.com',
              displayName: 'User',
              token: 'oauth_tok_123',
            ),
            onCompleted: (s) => completed = s,
          ),
        ),
      );

      expect(find.text('अपने Google खाते से लॉगिन करें'), findsOneWidget);
      expect(find.text('आपका डेटा आपके डिवाइस में पूरी तरह सुरक्षित है।'),
          findsOneWidget);
      await tester.tap(find.text('अपने Google खाते से लॉगिन करें'));
      await tester.pumpAndSettle();

      expect(completed?.isSignedIn, true);
      expect(completed?.userEmail, 'user@gmail.com');
      expect(completed?.selectedProvider, AIProviderType.gemini);
      expect(completed?.isProviderLoggedIn(AIProviderType.gemini), true);
    });

    testWidgets(
        'ProAboutScreen displays 3 action buttons, GitHub link, and Jignesh Kariya credit',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProAboutScreen(language: AppLanguage.hiIN),
          ),
        ),
      );

      expect(find.text('⚡ BUY NOW PRO (APPOINTMENT)'), findsOneWidget);
      expect(find.text('🪙 DONATION'), findsOneWidget);
      expect(find.text('🛒 DIGITAL STORE'), findsOneWidget);
      expect(find.textContaining('9898048483'), findsOneWidget);
      expect(find.byIcon(Icons.code), findsOneWidget);
    });

    testWidgets(
        'HomeShell loads saved agent without sample profile & switches tabs',
        (tester) async {
      final birth = BirthProfile(
        id: 'u_1',
        name: 'Vikram',
        birthDateTime: DateTime(1995, 8, 15, 10, 30),
        placeName: 'Rajkot, Gujarat',
        latitude: 22.3039,
        longitude: 70.8022,
      );
      final chart = KundaliEngine.calculate(birth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final agent = UserAgentProfile(
        agentId: 'u_1',
        createdAt: DateTime(2026, 12, 11),
        language: AppLanguage.enIN,
        aiProvider: AIProviderType.gemini,
        answers: const {'q1_name': 'Vikram'},
        photoPaths: const {},
        birthProfile: birth,
        calculatedKundaliSummary: summary,
        report: AgentReport(
          kundaliOverview: 'Vikram Overview',
          horoscopeReading: 'Horoscope',
          palmistryReading: 'Palm',
          faceReading: 'Face',
          bodySamudrikReading: 'Body',
          futurePredictions: 'Future',
          remediesAndGuidance: 'Remedies',
          generatedAt: DateTime(2026, 12, 11),
        ),
        chatHistory: const [],
      );

      SharedPreferences.setMockInitialValues({
        'divyadrishti_language_v2': 'en-IN',
        'divyadrishti_auth_session_v2': jsonEncode(
          AuthSession.empty().copyWith(isSignedIn: true).toJson(),
        ),
        'divyadrishti_agents_v1': jsonEncode([agent.toJson()]),
        'divyadrishti_active_agent_id_v1': 'u_1',
      });

      await tester.pumpWidget(const DivyaDrishtiApp());
      await tester.pumpAndSettle();

      expect(find.text('Vikram Overview'), findsOneWidget);

      await tester.tap(find.text('Kundali'));
      await tester.pumpAndSettle();
      expect(find.byType(KundaliChartWidget), findsOneWidget);

      await tester.tap(find.text('Pro / About'));
      await tester.pumpAndSettle();
      expect(find.text('⚡ BUY NOW PRO (APPOINTMENT)'), findsOneWidget);
    });
  });
}
