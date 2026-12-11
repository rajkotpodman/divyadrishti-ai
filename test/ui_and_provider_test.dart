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
import 'package:vedic_kundali/services/ai_provider_service.dart';
import 'package:vedic_kundali/widgets/kundali_chart_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Mocked HTTP AIProviderService Tests (Gemini, Groq, DeepSeek)', () {
    test('Gemini mocked response auto-discovers model & parses all 7 report sections', () async {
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

      final proxyBirth = BirthProfile(
        id: 'proxy_1',
        name: 'Kiran',
        birthDateTime: DateTime(1994, 2, 29, 0, 15),
        placeName: 'London, UK',
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneOffsetHours: 0.0,
      );
      final chart = KundaliEngine.calculate(proxyBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService(client: mockClient);

      final res = await ai.generateFullReport(
        provider: AIProviderType.gemini,
        apiKey: 'AIza_mock_key',
        language: AppLanguage.enIN,
        answers: const {'q1_name': 'Kiran'},
        photoPaths: const {},
        kundaliSummary: summary,
      );

      expect(res.notice, isNull);
      expect(res.report.kundaliOverview, 'Gemini Lagna Overview');
      expect(res.report.futurePredictions, 'Gemini Future');
    });

    test('DeepSeek emits text-only vision notice when photos exist', () async {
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

      final proxyBirth = BirthProfile(
        id: 'proxy_1',
        name: 'Kiran',
        birthDateTime: DateTime(1994, 2, 29, 0, 15),
        placeName: 'London, UK',
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneOffsetHours: 0.0,
      );
      final chart = KundaliEngine.calculate(proxyBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService(client: mockClient);

      final res = await ai.generateFullReport(
        provider: AIProviderType.deepseek,
        apiKey: 'sk_deepseek_mock',
        language: AppLanguage.guIN,
        answers: const {'q1_name': 'Kiran'},
        photoPaths: const {'p3_left_palm': '/fake/palm.jpg'},
        kundaliSummary: summary,
      );

      expect(res.notice, isNotNull);
      expect(res.notice!.contains('text-only'), true);
      expect(res.report.kundaliOverview, 'DeepSeek Overview');
    });

    test('Groq HTTP 500 gracefully falls back without crashing', () async {
      final mockClient = MockClient((req) async {
        expect(req.url.host, 'api.groq.com');
        return http.Response('Internal Server Error', 500);
      });

      final proxyBirth = BirthProfile(
        id: 'proxy_1',
        name: 'Kiran',
        birthDateTime: DateTime(1994, 2, 29, 0, 15),
        placeName: 'London, UK',
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneOffsetHours: 0.0,
      );
      final chart = KundaliEngine.calculate(proxyBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService(client: mockClient);

      final res = await ai.generateFullReport(
        provider: AIProviderType.groq,
        apiKey: 'gsk_mock',
        language: AppLanguage.guIN,
        answers: const {'q1_name': 'Kiran'},
        photoPaths: const {},
        kundaliSummary: summary,
      );

      expect(res.notice, isNotNull);
      expect(res.report.kundaliOverview.contains('Kiran'), true);
    });
  });

  group('Edge-Case Astronomy & Serialization Tests', () {
    test('Handles midnight, leap year, and western hemisphere coordinates', () {
      final profile = BirthProfile(
        id: 'ny_1',
        name: 'New York Native',
        birthDateTime: DateTime(2000, 2, 29, 23, 59),
        placeName: 'New York, USA',
        latitude: 40.7128,
        longitude: -74.0060,
        timezoneOffsetHours: -5.0,
      );
      final chart = KundaliEngine.calculate(profile);
      expect(chart.planets.length, 9);
      expect(chart.ascendantRashiIndex, inInclusiveRange(0, 11));
      for (final p in chart.planets) {
        expect(p.siderealLongitude, inInclusiveRange(0.0, 360.0));
        expect(p.houseNumber, inInclusiveRange(1, 12));
      }
    });

    test('UserAgentProfile JSON round-trip preserves chatHistory and photos', () {
      final birth = BirthProfile(
        id: 'rt_1',
        name: 'RoundTrip',
        birthDateTime: DateTime(1995, 8, 15, 10, 30),
        placeName: 'Rajkot',
        latitude: 22.3039,
        longitude: 70.8022,
      );
      final agent = UserAgentProfile(
        agentId: 'rt_1',
        createdAt: DateTime(2026, 12, 10, 12, 0),
        language: AppLanguage.guIN,
        aiProvider: AIProviderType.gemini,
        answers: const {'q1_name': 'RoundTrip', 'q6_occupation_type': 'ધંધો'},
        photoPaths: const {'p3_left_palm': '/path/left.jpg'},
        birthProfile: birth,
        calculatedKundaliSummary: const {'lagna': 'Tula'},
        report: AgentReport(
          kundaliOverview: 'Overview',
          horoscopeReading: 'Horoscope',
          palmistryReading: 'Palm',
          faceReading: 'Face',
          bodySamudrikReading: 'Body',
          futurePredictions: 'Future',
          remediesAndGuidance: 'Remedies',
          generatedAt: DateTime(2026, 12, 10, 12, 0),
        ),
        chatHistory: [
          AgentChatMessage(
            role: 'user',
            text: 'પ્રશ્ન',
            timestamp: DateTime(2026, 12, 10, 12, 5),
          ),
        ],
      );

      final restored = UserAgentProfile.fromJson(
        jsonDecode(agent.toPrettyJson()) as Map<String, dynamic>,
      );
      expect(restored.agentId, 'rt_1');
      expect(restored.photoPaths['p3_left_palm'], '/path/left.jpg');
      expect(restored.chatHistory.length, 1);
      expect(restored.chatHistory.first.text, 'પ્રશ્ન');
    });
  });

  group('Widget & End-to-End UI Flow Tests', () {
    testWidgets('LanguageOnboardingScreen allows selecting Hindi & confirming',
        (tester) async {
      AppLanguage? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          home: LanguageOnboardingScreen(
            initialLanguage: AppLanguage.guIN,
            onLanguageConfirmed: (l) => confirmed = l,
          ),
        ),
      );

      expect(find.text('ગુજરાતી'), findsOneWidget);
      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(confirmed, AppLanguage.hiIN);
    });

    test('Option A Backend Proxy routes Gemini with model=auto and Bearer token', () async {
      final mockClient = MockClient((req) async {
        expect(req.url.toString(), 'https://proxy.example.com/api/ai/generate');
        expect(req.headers['Authorization'], 'Bearer tok_abc');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['provider'], 'gemini');
        expect(body['model'], 'auto');
        return http.Response(
          jsonEncode({
            'text': jsonEncode({
              'kundaliOverview': 'Proxy Overview',
              'horoscopeReading': 'Proxy Horoscope',
              'palmistryReading': 'Proxy Palm',
              'faceReading': 'Proxy Face',
              'bodySamudrikReading': 'Proxy Body',
              'futurePredictions': 'Proxy Future',
              'remediesAndGuidance': 'Proxy Remedies',
            }),
          }),
          200,
        );
      });

      final session = AuthSession.empty().copyWith(
        isSignedIn: true,
        backendProxyUrl: 'https://proxy.example.com',
        sessionToken: 'tok_abc',
      );
      expect(session.isProxyActive, true);
      expect(AIProviderType.gemini.isCompulsory, true);
      expect(session.activeModelFor(AIProviderType.gemini), 'auto');

      final proxyBirth = BirthProfile(
        id: 'proxy_1',
        name: 'Kiran',
        birthDateTime: DateTime(1994, 2, 29, 0, 15),
        placeName: 'London, UK',
        latitude: 51.5072,
        longitude: -0.1276,
        timezoneOffsetHours: 0.0,
      );
      final chart = KundaliEngine.calculate(proxyBirth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService(client: mockClient);

      final res = await ai.generateFullReport(
        provider: AIProviderType.gemini,
        apiKey: '',
        session: session,
        language: AppLanguage.enIN,
        answers: const {'q1_name': 'Kiran'},
        photoPaths: const {},
        kundaliSummary: summary,
      );
      expect(res.report.kundaliOverview, 'Proxy Overview');
    });

    testWidgets('AuthProviderScreen keeps Gemini compulsory & enables optional DeepSeek',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      AuthSession? completed;
      await tester.pumpWidget(
        MaterialApp(
          home: AuthProviderScreen(
            language: AppLanguage.enIN,
            initialSession: AuthSession.empty(),
            onCompleted: (s) => completed = s,
          ),
        ),
      );

      expect(find.text('Google Gemini (Default & Compulsory)'), findsOneWidget);

      // Enable optional DeepSeek provider
      await tester.scrollUntilVisible(
        find.text('DeepSeek AI'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('DeepSeek AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DeepSeek AI'));
      await tester.pumpAndSettle();

      // Switch active controller chip to DeepSeek AI
      final dsChip = find.widgetWithText(ChoiceChip, 'DeepSeek AI');
      await tester.scrollUntilVisible(
        dsChip,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(dsChip);
      await tester.pumpAndSettle();
      await tester.tap(dsChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('DeepSeek is text-only'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Continue in Offline / Demo Mode'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Continue in Offline / Demo Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue in Offline / Demo Mode'));
      await tester.pumpAndSettle();
      expect(completed?.isSignedIn, true);
      expect(completed?.selectedProvider, AIProviderType.deepseek);
      expect(completed?.isProviderEnabled(AIProviderType.gemini), true);
    });

    testWidgets('Full app bootstrap -> HomeShell -> switches tabs & chart styles',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'divyadrishti_language_v1': 'en-IN',
        'divyadrishti_auth_session_v1': jsonEncode(
          AuthSession.empty().copyWith(isSignedIn: true).toJson(),
        ),
      });

      await tester.pumpWidget(const DivyaDrishtiApp());
      await tester.pumpAndSettle();

      // Default tab is AI Report
      expect(find.text('Kundali Overview'), findsOneWidget);

      // Switch to Kundali tab
      await tester.tap(find.text('Kundali'));
      await tester.pumpAndSettle();
      expect(find.byType(KundaliChartWidget), findsOneWidget);

      // Toggle South Indian chart
      await tester.tap(find.text('South Indian'));
      await tester.pumpAndSettle();
      expect(find.byType(KundaliChartWidget), findsOneWidget);

      // Switch to Ask AI tab
      await tester.tap(find.text('Ask AI'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.send), findsOneWidget);

      // Switch to Agents tab
      await tester.tap(find.text('Agents'));
      await tester.pumpAndSettle();
      expect(find.text('30+ Q&A Interview'), findsOneWidget);
    });
  });
}
