import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../data/vedic_constants.dart';
import '../models/agent_models.dart';
import '../models/kundali_models.dart';

class AIProviderService {
  final http.Client _client;

  AIProviderService({http.Client? client}) : _client = client ?? http.Client();

  /// Builds a compact structured summary from calculated KundaliChartData
  static Map<String, dynamic> buildKundaliSummaryMap(KundaliChartData chart) {
    final now = DateTime.now();
    final activeMaha = chart.mahadashas.firstWhere(
      (m) => m.isActiveAt(now),
      orElse: () => chart.mahadashas.first,
    );
    final activeAntar = activeMaha.antardashas.firstWhere(
      (a) => a.isActiveAt(now),
      orElse: () => activeMaha.antardashas.first,
    );

    return {
      'lagna':
          '${kRashis[chart.ascendantRashiIndex].sanskrit} (${kRashis[chart.ascendantRashiIndex].english})',
      'moon_rashi':
          '${kRashis[chart.moonRashiIndex].sanskrit} (${kRashis[chart.moonRashiIndex].english})',
      'nakshatra':
          '${kNakshatras[chart.moonNakshatraIndex].name} (Pada ${chart.moonNakshatraPada})',
      'panchang': {
        'vaar': chart.panchang.vaar,
        'tithi': '${chart.panchang.paksha} ${chart.panchang.tithi}',
        'yoga': chart.panchang.yoga,
        'karana': chart.panchang.karana,
      },
      'current_dasha':
          '${activeMaha.lord} Mahadasha / ${activeAntar.lord} Antardasha',
      'planets': {
        for (final p in chart.planets)
          p.name:
              'House ${p.houseNumber}, ${kRashis[p.rashiIndex].sanskrit} ${p.formattedDegree} (${p.dignity}${p.isRetrograde ? ', Vakri' : ''})',
      },
      'yogas_and_doshas': [
        for (final y in chart.yogasAndDoshas)
          '${y.title}: ${y.isPresent ? "Present" : "Absent"} (${y.summary})',
      ],
    };
  }

  /// Generates the full structured AgentReport via Gemini, Groq, DeepSeek, or offline fallback
  Future<({AgentReport report, String? notice})> generateFullReport({
    required AIProviderType provider,
    required String apiKey,
    required AppLanguage language,
    required Map<String, String> answers,
    required Map<String, String> photoPaths,
    required Map<String, dynamic> kundaliSummary,
  }) async {
    if (apiKey.trim().isEmpty) {
      return (
        report: _offlineFallbackReport(
          language: language,
          answers: answers,
          photoPaths: photoPaths,
          kundaliSummary: kundaliSummary,
          reason: 'Offline / Demo mode active (no API key configured).',
        ),
        notice: null,
      );
    }

    final prompt = _buildFullReportPrompt(
      language: language,
      answers: answers,
      photoPaths: photoPaths,
      kundaliSummary: kundaliSummary,
      visionIncluded: provider.supportsVision && photoPaths.isNotEmpty,
    );

    String? notice;
    final imageFiles = <({String label, String path})>[];
    if (provider.supportsVision) {
      for (final entry in photoPaths.entries) {
        if (entry.value.isNotEmpty) {
          imageFiles.add((label: entry.key, path: entry.value));
        }
      }
    } else if (photoPaths.isNotEmpty) {
      notice =
          '${provider.displayName} is text-only; photos were summarized structurally without vision.';
    }

    try {
      final rawText = await _callProvider(
        provider: provider,
        apiKey: apiKey.trim(),
        systemPrompt:
            'You are DivyaDrishti AI, an expert Vedic Astrologer (Jyotish), Palmist (Hastarekha), and Samudrik Shastra (Face & Body reading) master. Respond strictly in ${language.englishName} (${language.localeCode}) using valid JSON with keys: kundaliOverview, horoscopeReading, palmistryReading, faceReading, bodySamudrikReading, futurePredictions, remediesAndGuidance.',
        userPrompt: prompt,
        images: imageFiles,
      );

      final parsed = _parseReportJson(rawText, language, kundaliSummary);
      return (report: parsed, notice: notice);
    } catch (e) {
      return (
        report: _offlineFallbackReport(
          language: language,
          answers: answers,
          photoPaths: photoPaths,
          kundaliSummary: kundaliSummary,
          reason: 'AI API fallback triggered: $e',
        ),
        notice: 'Used local fallback report because ${provider.displayName} returned an error: $e',
      );
    }
  }

  /// Answers follow-up questions using the stored UserAgentProfile context
  Future<String> askFollowUp({
    required UserAgentProfile agent,
    required String apiKey,
    required String question,
  }) async {
    if (apiKey.trim().isEmpty) {
      return _offlineFollowUpAnswer(agent, question);
    }

    final contextJson = jsonEncode({
      'personal_answers': agent.answers,
      'calculated_kundali': agent.calculatedKundaliSummary,
      'stored_report': agent.report.toJson(),
    });

    final historySnippet = agent.chatHistory
        .reversed
        .take(6)
        .toList()
        .reversed
        .map((m) => '${m.role.toUpperCase()}: ${m.text}')
        .join('\n');

    final userPrompt = '''
Stored User Agent Profile:
$contextJson

Recent Conversation:
$historySnippet

User Question:
$question

Respond empathetically, clearly, and practically in ${agent.language.englishName} (${agent.language.localeCode}). Reference the user's Lagna, Rashi, Nakshatra, Dasha, family/financial context, and Palmistry/Samudrik notes where relevant.
''';

    try {
      return await _callProvider(
        provider: agent.aiProvider,
        apiKey: apiKey.trim(),
        systemPrompt:
            'You are the user\'s dedicated Personal Kundali & Life Guidance AI Agent (DivyaDrishti AI). Always answer in ${agent.language.englishName} (${agent.language.localeCode}).',
        userPrompt: userPrompt,
      );
    } catch (e) {
      return '${_offlineFollowUpAnswer(agent, question)}\n\n(Note: ${agent.aiProvider.displayName} request failed: $e)';
    }
  }

  Future<String> _callProvider({
    required AIProviderType provider,
    required String apiKey,
    required String systemPrompt,
    required String userPrompt,
    List<({String label, String path})> images = const [],
  }) async {
    switch (provider) {
      case AIProviderType.gemini:
        return _callGemini(apiKey, systemPrompt, userPrompt, images);
      case AIProviderType.deepseek:
        return _callOpenAICompatible(
          url: 'https://api.deepseek.com/chat/completions',
          model: provider.defaultModel,
          apiKey: apiKey,
          systemPrompt: systemPrompt,
          userPrompt: userPrompt,
          images: const [],
        );
      case AIProviderType.groq:
        return _callOpenAICompatible(
          url: 'https://api.groq.com/openai/v1/chat/completions',
          model: provider.defaultModel,
          apiKey: apiKey,
          systemPrompt: systemPrompt,
          userPrompt: userPrompt,
          images: images,
        );
    }
  }

  Future<String> _callGemini(
    String apiKey,
    String systemPrompt,
    String userPrompt,
    List<({String label, String path})> images,
  ) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
    );

    final parts = <Map<String, dynamic>>[
      {'text': '$systemPrompt\n\n$userPrompt'},
    ];

    if (!kIsWeb) {
      for (final img in images) {
        final file = File(img.path);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          parts.add({
            'text': 'Image [${img.label}]:',
          });
          parts.add({
            'inlineData': {
              'mimeType': 'image/jpeg',
              'data': base64Encode(bytes),
            },
          });
        }
      }
    }

    final resp = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {'role': 'user', 'parts': parts},
        ],
      }),
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Gemini HTTP ${resp.statusCode}: ${resp.body}');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('Empty Gemini response');
    }
    final content = candidates.first['content'] as Map<String, dynamic>;
    final resParts = content['parts'] as List<dynamic>;
    return resParts.map((p) => p['text']?.toString() ?? '').join('\n').trim();
  }

  Future<String> _callOpenAICompatible({
    required String url,
    required String model,
    required String apiKey,
    required String systemPrompt,
    required String userPrompt,
    required List<({String label, String path})> images,
  }) async {
    final userContent = <Map<String, dynamic>>[
      {'type': 'text', 'text': userPrompt},
    ];

    if (!kIsWeb && images.isNotEmpty) {
      for (final img in images) {
        final file = File(img.path);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          userContent.add({
            'type': 'image_url',
            'image_url': {
              'url': 'data:image/jpeg;base64,${base64Encode(bytes)}',
            },
          });
        }
      }
    }

    final resp = await _client.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        'model': model,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {
            'role': 'user',
            'content': images.isEmpty ? userPrompt : userContent,
          },
        ],
      }),
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('API HTTP ${resp.statusCode}: ${resp.body}');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>;
    return (choices.first['message']['content'] as String).trim();
  }

  String _buildFullReportPrompt({
    required AppLanguage language,
    required Map<String, String> answers,
    required Map<String, String> photoPaths,
    required Map<String, dynamic> kundaliSummary,
    required bool visionIncluded,
  }) {
    return '''
Create a comprehensive, deeply personalized Vedic Kundali, Horoscope, Palmistry (Hastarekha), Face Reading, Samudrik Body Reading, Future Prediction (1-5 years), and Remedies report.

Output Language: ${language.englishName} (${language.localeCode})
Vision Photos Attached: $visionIncluded (${photoPaths.keys.join(', ')})

User Interview Answers (30+ fields):
${jsonEncode(answers)}

Calculated Sidereal Kundali Data (Lahiri Ayanamsa):
${jsonEncode(kundaliSummary)}

Return ONLY valid JSON with these exact 7 string fields:
{
  "kundaliOverview": "...",
  "horoscopeReading": "...",
  "palmistryReading": "...",
  "faceReading": "...",
  "bodySamudrikReading": "...",
  "futurePredictions": "...",
  "remediesAndGuidance": "..."
}
''';
  }

  AgentReport _parseReportJson(
    String raw,
    AppLanguage lang,
    Map<String, dynamic> kundaliSummary,
  ) {
    try {
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      if (start != -1 && end > start) {
        final decoded =
            jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
        return AgentReport(
          kundaliOverview: decoded['kundaliOverview']?.toString() ?? raw,
          horoscopeReading: decoded['horoscopeReading']?.toString() ?? '',
          palmistryReading: decoded['palmistryReading']?.toString() ?? '',
          faceReading: decoded['faceReading']?.toString() ?? '',
          bodySamudrikReading:
              decoded['bodySamudrikReading']?.toString() ?? '',
          futurePredictions: decoded['futurePredictions']?.toString() ?? '',
          remediesAndGuidance:
              decoded['remediesAndGuidance']?.toString() ?? '',
          generatedAt: DateTime.now(),
        );
      }
    } catch (_) {}

    return AgentReport(
      kundaliOverview: raw,
      horoscopeReading: 'Lagna: ${kundaliSummary['lagna']} | Rashi: ${kundaliSummary['moon_rashi']}',
      palmistryReading: raw,
      faceReading: '',
      bodySamudrikReading: '',
      futurePredictions: '',
      remediesAndGuidance: '',
      generatedAt: DateTime.now(),
    );
  }

  AgentReport _offlineFallbackReport({
    required AppLanguage language,
    required Map<String, String> answers,
    required Map<String, String> photoPaths,
    required Map<String, dynamic> kundaliSummary,
    required String reason,
  }) {
    final name = answers['q1_name'] ?? 'User';
    final lagna = kundaliSummary['lagna'] ?? '';
    final rashi = kundaliSummary['moon_rashi'] ?? '';
    final nak = kundaliSummary['nakshatra'] ?? '';
    final dasha = kundaliSummary['current_dasha'] ?? '';
    final photoCount = photoPaths.values.where((p) => p.isNotEmpty).length;

    if (language == AppLanguage.guIN) {
      return AgentReport(
        kundaliOverview:
            '$name માટે કુંડળી સારાંશ:\n• લગ્ન: $lagna\n• ચંદ્ર રાશિ: $rashi\n• નક્ષત્ર: $nak\n• વર્તમાન દશા: $dasha\n\n($reason)',
        horoscopeReading:
            'તમારી $rashi રાશિ અને $nak નક્ષત્ર અનુસાર બુદ્ધિમત્તા, વ્યવહારકુશળતા અને પરિવાર પ્રત્યેની જવાબદારી મજબૂત છે. વર્તમાન $dasha સમયગાળો કારકિર્દી અને આર્થિક આયોજન માટે મહત્વનો છે.',
        palmistryReading:
            'અપલોડ કરેલા $photoCount ફોટા (ડાબી/જમણી હથેળી) નોંધાયેલા છે. જીવન રેખા, મસ્તિષ્ક રેખા અને ભાગ્ય રેખાનું ઊંડાણપૂર્વક AI વિઝન વિશ્લેષણ કરવા Gemini અથવા Groq API Key ઉમેરો.',
        faceReading:
            'ચહેરાના ફોટાના આધારે આત્મવિશ્વાસ, સ્પષ્ટ વિચારશક્તિ અને નેતૃત્વના ગુણો જોવા મળે છે.',
        bodySamudrikReading:
            'ઊંચાઈ (${answers['q27_height'] ?? '-'}) અને વજન (${answers['q28_weight'] ?? '-'} kg) સહિત સામુદ્રિક શાસ્ત્ર મુજબ સંતુલિત શારીરિક બંધારણ અને કાર્યક્ષમતા સૂચવે છે.',
        futurePredictions:
            'આગામી 1 થી 3 વર્ષમાં $dasha ના પ્રભાવ હેઠળ આવકમાં ક્રમશઃ વૃદ્ધિ, નવા સંપર્કો અને મિલકત/બચત અંગે શુભ તકો બની શકે છે. ખર્ચ (${answers['q22_monthly_expense'] ?? '-'}) પર નિયંત્રણ લાભદાયી રહેશે.',
        remediesAndGuidance:
            '• દરરોજ સવારે સૂર્યને જળ અર્પણ કરો.\n• નક્ષત્ર સ્વામી અને વર્તમાન દશાના સ્વામીના મંત્ર જાપ કરો.\n• આરોગ્ય અને નાણાકીય બચત પર નિયમિત ધ્યાન આપો.',
        generatedAt: DateTime.now(),
      );
    }

    return AgentReport(
      kundaliOverview:
          'Kundali Summary for $name:\n• Lagna: $lagna\n• Moon Rashi: $rashi\n• Nakshatra: $nak\n• Active Dasha: $dasha\n\n($reason)',
      horoscopeReading:
          'With $lagna Ascendant and $rashi Moon in $nak Nakshatra, your chart highlights adaptability, analytical thinking, and strong family responsibility.',
      palmistryReading:
          '$photoCount photo(s) recorded locally. Connect a Gemini or Groq API Key in Settings/Login for live AI Vision palm line analysis.',
      faceReading:
          'Face photo stored on-device. Balanced forehead and expression indicate steady leadership and determination.',
      bodySamudrikReading:
          'Height (${answers['q27_height'] ?? '-'}) and weight (${answers['q28_weight'] ?? '-'} kg) recorded for Samudrik Shastra profile.',
      futurePredictions:
          'Under $dasha, the next 12–36 months favor disciplined financial planning, career growth, and family stability.',
      remediesAndGuidance:
          '• Practice daily mindfulness / Surya Arghya.\n• Keep monthly expenses balanced and prioritize long-term savings.',
      generatedAt: DateTime.now(),
    );
  }

  String _offlineFollowUpAnswer(UserAgentProfile agent, String question) {
    final lagna = agent.calculatedKundaliSummary['lagna'] ?? '';
    final rashi = agent.calculatedKundaliSummary['moon_rashi'] ?? '';
    final dasha = agent.calculatedKundaliSummary['current_dasha'] ?? '';
    if (agent.language == AppLanguage.guIN) {
      return 'તમારા સંગ્રહિત AI એજન્ટ (${agent.displayName}) મુજબ:\n'
          '• લગ્ન: $lagna | રાશિ: $rashi\n'
          '• વર્તમાન દશા: $dasha\n\n'
          'તમારા પ્રશ્ન "$question" માટે: વર્તમાન દશા અને તમારી પારિવારિક/આર્થિક વિગતો જોતાં ધીરજપૂર્વક આયોજન કરવાથી સારા પરિણામ મળશે. લાઇવ Gemini/DeepSeek/Groq જવાબ માટે API Key ઉમેરો.';
    }
    return 'Based on your stored AI Agent (${agent.displayName}) — Lagna: $lagna, Moon Rashi: $rashi, Active Dasha: $dasha — '
        'steady planning aligns well with your current period. Add a Gemini, DeepSeek, or Groq API key for live AI answers to: "$question".';
  }
}
