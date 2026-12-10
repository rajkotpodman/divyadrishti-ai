import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_models.dart';

class AgentStorage {
  static const String _keyAgents = 'divyadrishti_agents_v1';
  static const String _keyActiveAgentId = 'divyadrishti_active_agent_id_v1';

  static Future<List<UserAgentProfile>> loadAgents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyAgents);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => UserAgentProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveAgents(List<UserAgentProfile> agents) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(agents.map((a) => a.toJson()).toList());
    await prefs.setString(_keyAgents, encoded);
  }

  static Future<String?> loadActiveAgentId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyActiveAgentId);
  }

  static Future<void> saveActiveAgentId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveAgentId, id);
  }
}
