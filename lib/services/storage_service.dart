import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/profile.dart';
import '../models/run_record.dart';

class StorageService {
  static const _profileKey = 'runwithdog_profile';
  static const _historyKey = 'runwithdog_history';

  static Future<Profile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getString(_profileKey);
    if (val == null) return null;
    return Profile.fromJson(jsonDecode(val) as Map<String, dynamic>);
  }

  static Future<void> saveProfile(Profile p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(p.toJson()));
  }

  static Future<List<RunRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getString(_historyKey);
    if (val == null) return [];
    final list = jsonDecode(val) as List;
    return list
        .map((e) => RunRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<RunRecord> addRun({
    required int elapsed,
    required double distance,
    required int calories,
    int steps = 0,
    List<List<double>> routePoints = const [],
  }) async {
    final history = await loadHistory();
    final record = RunRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: DateTime.now().toIso8601String(),
      elapsed: elapsed,
      distance: distance,
      calories: calories,
      steps: steps,
      routePoints: routePoints,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode([record, ...history].map((r) => r.toJson()).toList()),
    );
    return record;
  }
}
