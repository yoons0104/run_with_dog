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

  // 달리기 완료: 기록 저장 + 포인트 누적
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

    // 포인트 누적 (1km=10pt, 10분=5pt)
    final earnedPts = (distance.floor() * 10) + ((elapsed ~/ 600) * 5);
    if (earnedPts > 0) await addPoints(earnedPts);

    return record;
  }

  // 포인트 추가
  static Future<int> addPoints(int pts) async {
    final profile = await loadProfile();
    if (profile == null) return 0;
    final updated = profile.copyWith(points: profile.points + pts);
    await saveProfile(updated);
    return updated.points;
  }

  // 아이템 구매
  static Future<bool> buyItem(String itemId, int price) async {
    final profile = await loadProfile();
    if (profile == null) return false;
    if (profile.points < price) return false;
    if (profile.ownedItems.contains(itemId)) return false;

    final updated = profile.copyWith(
      points: profile.points - price,
      ownedItems: [...profile.ownedItems, itemId],
    );
    await saveProfile(updated);
    return true;
  }

  // 아이템 장착/해제
  static Future<void> equipItem(String slot, String? itemId) async {
    final profile = await loadProfile();
    if (profile == null) return;
    final newEquipped = Map<String, String>.from(profile.equippedItems);
    if (itemId == null) {
      newEquipped.remove(slot);
    } else {
      newEquipped[slot] = itemId;
    }
    await saveProfile(profile.copyWith(equippedItems: newEquipped));
  }
}
