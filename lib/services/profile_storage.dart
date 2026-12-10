import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/kundali_models.dart';

class ProfileStorage {
  static const String _keyProfiles = 'vedic_kundali_profiles_v1';
  static const String _keyActiveId = 'vedic_kundali_active_id_v1';

  static Future<List<BirthProfile>> loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyProfiles);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => BirthProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveProfiles(List<BirthProfile> profiles) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await prefs.setString(_keyProfiles, encoded);
  }

  static Future<String?> loadActiveProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyActiveId);
  }

  static Future<void> saveActiveProfileId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveId, id);
  }
}
