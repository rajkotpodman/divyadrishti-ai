import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vedic_kundali/data/interview_questions.dart';
import 'package:vedic_kundali/engine/astronomy_calc.dart';
import 'package:vedic_kundali/engine/kundali_engine.dart';
import 'package:vedic_kundali/models/agent_models.dart';
import 'package:vedic_kundali/models/kundali_models.dart';
import 'package:vedic_kundali/services/agent_storage.dart';
import 'package:vedic_kundali/services/ai_provider_service.dart';
import 'package:vedic_kundali/services/auth_session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AstronomyCalc & KundaliEngine', () {
    test('Julian Day and Lahiri Ayanamsa at J2000.0', () {
      final j2000 = DateTime.utc(2000, 1, 1, 12, 0, 0);
      final jd = AstronomyCalc.toJulianDay(j2000);
      expect(jd, closeTo(2451545.0, 0.0001));

      final ayanamsa = AstronomyCalc.lahiriAyanamsa(jd);
      expect(ayanamsa, closeTo(23.857, 0.01));
    });

    test('Full Kundali calculation produces 9 planets and 9 Mahadashas', () {
      final profile = BirthProfile(
        id: 'test_1',
        name: 'Test Native',
        birthDateTime: DateTime(1998, 8, 15, 10, 30),
        placeName: 'New Delhi, Delhi',
        latitude: 28.6139,
        longitude: 77.2090,
        timezoneOffsetHours: 5.5,
      );

      final chart = KundaliEngine.calculate(profile);
      expect(chart.planets.length, 9);
      expect(chart.mahadashas.length, 9);
      expect(chart.ascendantRashiIndex, inInclusiveRange(0, 11));
      expect(chart.moonRashiIndex, inInclusiveRange(0, 11));
      expect(chart.moonNakshatraIndex, inInclusiveRange(0, 26));
      expect(chart.moonNakshatraPada, inInclusiveRange(1, 4));
      expect(chart.panchang.tithi.isNotEmpty, true);
      expect(chart.yogasAndDoshas.length, 5);
    });

    test('Ashtakoota Milan returns valid score out of 36', () {
      final boy = BirthProfile(
        id: 'b1',
        name: 'Boy',
        birthDateTime: DateTime(1996, 5, 10, 8, 15),
        placeName: 'Mumbai',
        latitude: 19.0760,
        longitude: 72.8777,
      );
      final girl = BirthProfile(
        id: 'g1',
        name: 'Girl',
        birthDateTime: DateTime(1998, 11, 22, 14, 45),
        placeName: 'Pune',
        latitude: 18.5204,
        longitude: 73.8567,
      );

      final boyChart = KundaliEngine.calculate(boy);
      final girlChart = KundaliEngine.calculate(girl);
      final milan = KundaliEngine.calculateAshtakoota(boyChart, girlChart);

      expect(milan.kootas.length, 8);
      expect(milan.totalMaximum, 36);
      expect(milan.totalObtained, inInclusiveRange(0, 36));
    });
  });

  group('DivyaDrishti AI Interview, Storage & Provider Routing', () {
    test('Interview flow has 30+ questions and conditional branching works', () {
      expect(InterviewFlowData.allQuestions.length, greaterThanOrEqualTo(30));

      final businessAnswers = {
        'q6_occupation_type': 'ધંધો',
        'q12_marital_status': 'પરણિત',
        'q13_spouse_occupation': 'નોકરી/ધંધો (કમાય છે)',
        'q15_living_status': 'સહકુટુંબ',
        'q17_house_type': 'પોતાનું ઘર',
        'q23_health_issue': 'હા',
      };

      final active = InterviewFlowData.activeQuestionsFor(businessAnswers);
      final ids = active.map((q) => q.id).toSet();
      expect(ids.contains('q9_business_type'), true);
      expect(ids.contains('q10_business_income'), true);
      expect(ids.contains('q7_study_field'), false);
      expect(ids.contains('q14_spouse_income'), true);
      expect(ids.contains('q19_house_value'), true);
      expect(ids.contains('q18_house_rent'), false);
      expect(ids.contains('q24_health_details'), true);
    });

    test('AuthSessionService and AgentStorage persist and restore cleanly',
        () async {
      SharedPreferences.setMockInitialValues({});

      await AuthSessionService.saveLanguage(AppLanguage.guIN);
      final lang = await AuthSessionService.loadSavedLanguage();
      expect(lang, AppLanguage.guIN);

      final session = AuthSession.empty().copyWith(
        isSignedIn: true,
        userEmail: 'test@example.com',
        userDisplayName: 'Test User',
        authMethod: 'google_browser',
        selectedProvider: AIProviderType.groq,
        apiKeys: const {'groq': 'gsk_test_123'},
      );
      await AuthSessionService.saveSession(session);
      final loadedSession = await AuthSessionService.loadSession();
      expect(loadedSession.selectedProvider, AIProviderType.groq);
      expect(loadedSession.activeApiKey, 'gsk_test_123');

      final birth = BirthProfile(
        id: 'agent_1',
        name: 'Aarav',
        birthDateTime: DateTime(1995, 8, 15, 10, 30),
        placeName: 'Rajkot, Gujarat',
        latitude: 22.3039,
        longitude: 70.8022,
      );
      final chart = KundaliEngine.calculate(birth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService();
      final res = await ai.generateFullReport(
        provider: AIProviderType.gemini,
        apiKey: '',
        language: AppLanguage.guIN,
        answers: const {'q1_name': 'Aarav', 'q27_height': '5 ft 9 in'},
        photoPaths: const {'p3_left_palm': '/tmp/palm.jpg'},
        kundaliSummary: summary,
      );

      final agent = UserAgentProfile(
        agentId: 'agent_1',
        createdAt: DateTime(2026, 1, 1),
        language: AppLanguage.guIN,
        aiProvider: AIProviderType.gemini,
        answers: const {'q1_name': 'Aarav'},
        photoPaths: const {'p3_left_palm': '/tmp/palm.jpg'},
        birthProfile: birth,
        calculatedKundaliSummary: summary,
        report: res.report,
        chatHistory: const [],
      );

      await AgentStorage.saveAgents([agent]);
      await AgentStorage.saveActiveAgentId('agent_1');

      final loadedAgents = await AgentStorage.loadAgents();
      expect(loadedAgents.length, 1);
      expect(loadedAgents.first.displayName, 'Aarav');
      expect(loadedAgents.first.report.kundaliOverview.isNotEmpty, true);
      expect(await AgentStorage.loadActiveAgentId(), 'agent_1');
    });

    test('AIProviderService offline follow-up returns Gujarati response',
        () async {
      final birth = BirthProfile(
        id: 'agent_2',
        name: 'Meera',
        birthDateTime: DateTime(1997, 3, 12, 6, 45),
        placeName: 'Ahmedabad',
        latitude: 23.0225,
        longitude: 72.5714,
      );
      final chart = KundaliEngine.calculate(birth);
      final summary = AIProviderService.buildKundaliSummaryMap(chart);
      final ai = AIProviderService();
      final res = await ai.generateFullReport(
        provider: AIProviderType.deepseek,
        apiKey: '',
        language: AppLanguage.guIN,
        answers: const {'q1_name': 'Meera'},
        photoPaths: const {},
        kundaliSummary: summary,
      );
      final agent = UserAgentProfile(
        agentId: 'agent_2',
        createdAt: DateTime.now(),
        language: AppLanguage.guIN,
        aiProvider: AIProviderType.deepseek,
        answers: const {'q1_name': 'Meera'},
        photoPaths: const {},
        birthProfile: birth,
        calculatedKundaliSummary: summary,
        report: res.report,
        chatHistory: const [],
      );

      final reply = await ai.askFollowUp(
        agent: agent,
        apiKey: '',
        question: 'મારી કારકિર્દી કેવી રહેશે?',
      );
      expect(reply.contains('Meera'), true);
      expect(reply.contains('દશા'), true);
    });
  });
}
