import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_models.dart';

/// Permanent Knowledge & User Profile Memory managed by Gemini
/// and shared as direct reference context with any other toggled AI model.
class GeminiMemoryService {
  static const String _keyPermanentMemory = 'divyadrishti_gemini_permanent_memory_v1';

  static const String fullAppKnowledgeBase = '''
DivyaDrishti AI — Complete Vedic Astrology & Samudrik Knowledge Base:
1. Janam Kundali: Sidereal (Nirayana) longitudes using Chitra Paksha (Lahiri) Ayanamsa, North Indian (Diamond) & South Indian (Square Grid) charts, Lagna (D-1), Navamsha (D-9), and Chandra (Moon) charts.
2. Janma Panchang: Vaar, Paksha, Tithi, Nakshatra (1-27) & Pada (1-4), Yoga (1-27), Karana (1-11), Lahiri Ayanamsa.
3. Vimshottari Dasha: 120-year planetary Mahadasha & Antardasha periods calculated from Moon's exact Nakshatra balance at birth.
4. Yogas & Doshas: Manglik (Kuja) Dosha, Kaal Sarp Dosha, Gajakesari Yoga, Budhaditya Yoga, Chandra-Mangal Yoga, Sade Sati awareness.
5. Kundali Matching: 36-point Ashtakoota Gun Milan (Varna, Vashya, Tara, Yoni, Graha Maitri, Gana, Bhakoot, Nadi) + Manglik compatibility.
6. Palmistry (Hastarekha): Left & Right Palm analysis (Life, Head, Heart, Fate, Sun lines, mounts).
7. Face & Samudrik Shastra: Clear Face & Full-Body proportions, height, weight, health, and personality traits.
8. Life Profile: 35+ structured answers covering birth, study/job/business, family/parents/siblings/spouse, house/assets/net worth/expenses, health, religion, and personal concerns.
''';

  static Future<void> savePermanentMemory(UserAgentProfile agent) async {
    final prefs = await SharedPreferences.getInstance();
    final memoryPayload = {
      'agentId': agent.agentId,
      'updatedAt': DateTime.now().toIso8601String(),
      'language': agent.language.localeCode,
      'answers': agent.answers,
      'photoPaths': agent.photoPaths,
      'calculatedKundaliSummary': agent.calculatedKundaliSummary,
      'report': agent.report.toJson(),
    };
    await prefs.setString(_keyPermanentMemory, jsonEncode(memoryPayload));
  }

  static Future<Map<String, dynamic>?> loadPermanentMemory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPermanentMemory);
    if (raw == null || raw.isEmpty) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  /// Builds the full system context injected into Gemini OR any other active AI model
  static String buildCrossModelContext(UserAgentProfile agent) {
    return '''
$fullAppKnowledgeBase

=== STORED USER PROFILE (GEMINI PERMANENT MEMORY) ===
User Name: ${agent.displayName}
Preferred Language: ${agent.language.nativeName} (${agent.language.englishName}, ${agent.language.localeCode})
Interview Answers: ${jsonEncode(agent.answers)}
Uploaded Photos: ${jsonEncode(agent.photoPaths.keys.toList())}
Calculated Kundali Data: ${jsonEncode(agent.calculatedKundaliSummary)}
Generated Readings Summary: ${jsonEncode(agent.report.toJson())}
''';
  }
}
