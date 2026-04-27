import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';
import '../models/run_record.dart';

class LeaderboardEntry {
  final int rank;
  final String userId;
  final String username;
  final String dogName;
  final String breed;
  final double totalKm;
  final int totalRuns;

  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.dogName,
    required this.breed,
    required this.totalKm,
    required this.totalRuns,
  });
}

class SupabaseService {
  static SupabaseClient get _db => Supabase.instance.client;

  static User? get currentUser => _db.auth.currentUser;
  static bool get isLoggedIn => currentUser != null;
  static String get currentEmail => currentUser?.email ?? '';

  // ─── 인증 ──────────────────────────────────────────────────────────
  static Future<String?> signIn(String email, String password) async {
    try {
      await _db.auth.signInWithPassword(email: email, password: password);
      return null; // 성공
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return '로그인 중 오류가 발생했습니다';
    }
  }

  static Future<String?> signUp(String email, String password) async {
    try {
      await _db.auth.signUp(email: email, password: password);
      return null; // 성공
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return '회원가입 중 오류가 발생했습니다';
    }
  }

  static Future<void> signOut() async {
    try {
      await _db.auth.signOut();
    } catch (_) {}
  }

  // ─── 프로필 동기화 ─────────────────────────────────────────────────
  static Future<void> syncProfile(Profile profile) async {
    if (!isLoggedIn) return;
    try {
      await _db.from('profiles').upsert({
        'id': currentUser!.id,
        'username': profile.userName,
        'dog_name': profile.dogName,
        'breed': profile.breed,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  // ─── 러닝 기록 동기화 ──────────────────────────────────────────────
  static Future<void> syncRun(RunRecord record) async {
    if (!isLoggedIn) return;
    try {
      await _db.from('run_records').upsert({
        'id': record.id,
        'user_id': currentUser!.id,
        'date': record.date,
        'elapsed': record.elapsed,
        'distance': record.distance,
        'calories': record.calories,
        'steps': record.steps,
        'route_points': record.routePoints,
      });
    } catch (_) {}
  }

  // 로그인 후 로컬 기록 일괄 업로드
  static Future<void> syncAllRuns(List<RunRecord> records) async {
    if (!isLoggedIn || records.isEmpty) return;
    try {
      final rows = records
          .map((r) => {
                'id': r.id,
                'user_id': currentUser!.id,
                'date': r.date,
                'elapsed': r.elapsed,
                'distance': r.distance,
                'calories': r.calories,
                'steps': r.steps,
                'route_points': r.routePoints,
              })
          .toList();
      await _db.from('run_records').upsert(rows);
    } catch (_) {}
  }

  // ─── 랭킹 ──────────────────────────────────────────────────────────
  static Future<List<LeaderboardEntry>> getWeeklyLeaderboard() async {
    try {
      final weekAgo = DateTime.now()
          .subtract(const Duration(days: 7))
          .toIso8601String();

      // run_records + profiles 조인
      final data = await _db
          .from('run_records')
          .select('user_id, distance, profiles(username, dog_name, breed)')
          .gte('date', weekAgo);

      // 유저별 집계
      final Map<String, _UserAgg> agg = {};
      for (final row in data as List) {
        final uid = row['user_id'] as String? ?? '';
        if (uid.isEmpty) continue;

        final dist = (row['distance'] as num?)?.toDouble() ?? 0.0;
        final prof = row['profiles'] as Map<String, dynamic>? ?? {};

        agg.putIfAbsent(
          uid,
          () => _UserAgg(
            userId: uid,
            username: prof['username'] as String? ?? '러너',
            dogName: prof['dog_name'] as String? ?? '',
            breed: prof['breed'] as String? ?? 'golden_retriever',
          ),
        );
        agg[uid]!.totalKm += dist;
        agg[uid]!.totalRuns++;
      }

      final sorted = agg.values.toList()
        ..sort((a, b) => b.totalKm.compareTo(a.totalKm));

      return sorted
          .take(20)
          .toList()
          .asMap()
          .entries
          .map((e) => LeaderboardEntry(
                rank: e.key + 1,
                userId: e.value.userId,
                username: e.value.username,
                dogName: e.value.dogName,
                breed: e.value.breed,
                totalKm: e.value.totalKm,
                totalRuns: e.value.totalRuns,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }
}

class _UserAgg {
  final String userId;
  final String username;
  final String dogName;
  final String breed;
  double totalKm = 0;
  int totalRuns = 0;

  _UserAgg({
    required this.userId,
    required this.username,
    required this.dogName,
    required this.breed,
  });
}
