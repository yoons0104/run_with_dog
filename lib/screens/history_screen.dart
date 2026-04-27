import 'package:flutter/material.dart';
import '../models/profile.dart';
import '../models/run_record.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../config/supabase_config.dart';
import 'auth_screen.dart';
import 'leaderboard_screen.dart';

const _kBg = Color(0xFF0f1923);
const _kCard = Color(0xFF1c2a3a);
const _kYellow = Color(0xFFf0c040);
const _kGrey = Color(0xFF6b7a8d);
const _kGreen = Color(0xFF4caf50);
const _kBlue = Color(0xFF2196f3);
const _kOrange = Color(0xFFff9800);

const _dayLabels = ['일', '월', '화', '수', '목', '금', '토'];

String _formatDate(String iso) {
  final d = DateTime.parse(iso);
  return '${d.month}/${d.day} (${_dayLabels[d.weekday % 7]})';
}

String _formatTime(int s) {
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m ${sec}s';
  return '${sec}s';
}

String _formatSteps(int steps) {
  if (steps >= 10000) return '${(steps / 10000).toStringAsFixed(1)}만';
  if (steps >= 1000) return '${steps ~/ 1000},${(steps % 1000).toString().padLeft(3, '0')}';
  return '$steps';
}

String _calcPace(RunRecord r) {
  if (r.distance < 0.01) return '--';
  final ps = r.elapsed / r.distance;
  final m = ps ~/ 60;
  final s = (ps % 60).round();
  return "$m'${s.toString().padLeft(2, '0')}\"";
}


class HistoryScreen extends StatefulWidget {
  final Profile profile;

  const HistoryScreen({super.key, required this.profile});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<RunRecord> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    StorageService.loadHistory().then((h) {
      setState(() { _history = h; _loading = false; });
    });
  }

  Future<void> _openAuth() async {
    final loggedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
    if (loggedIn == true && mounted) setState(() {}); // 로그인 상태 갱신
  }

  Future<void> _openLeaderboard() async {
    if (!SupabaseConfig.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Supabase 설정이 필요합니다 (supabase_config.dart)')),
      );
      return;
    }
    if (!SupabaseService.isLoggedIn) {
      await _openAuth();
      if (!SupabaseService.isLoggedIn) return;
    }
    if (mounted) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const LeaderboardScreen()));
    }
  }

  double get _totalKm => _history.fold(0, (s, r) => s + r.distance);
  int get _totalCal => _history.fold(0, (s, r) => s + r.calories);

  int get _endurance => (_totalKm / 5 * 10).floor().clamp(0, 100);
  int get _vitality => (_totalCal / 500 * 10).floor().clamp(0, 100);
  int get _speed {
    if (_history.isEmpty) return 0;
    final avgSpeedSum = _history.fold(0.0, (s, r) {
      if (r.elapsed < 1) return s;
      return s + (r.distance / (r.elapsed / 3600));
    });
    return (avgSpeedSum / _history.length / 15 * 100).floor().clamp(0, 100);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text('← 돌아가기',
                        style: TextStyle(color: _kYellow, fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  const Expanded(
                    child: Text('러닝 기록',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  // 랭킹 / 로그인 버튼
                  if (SupabaseConfig.isConfigured)
                    GestureDetector(
                      onTap: _openLeaderboard,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🏆', style: TextStyle(fontSize: 20)),
                          Text(
                            SupabaseService.isLoggedIn ? '랭킹' : '로그인',
                            style: const TextStyle(
                                color: _kYellow, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    )
                  else
                    const SizedBox(width: 40),
                ],
              ),
            ),
            const Divider(color: _kCard, height: 1),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator(color: _kYellow)))
            else
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 로그인/동기화 상태
                      if (SupabaseConfig.isConfigured)
                        _SyncBanner(
                          isLoggedIn: SupabaseService.isLoggedIn,
                          email: SupabaseService.currentEmail,
                          onLogin: _openAuth,
                          onLogout: () async {
                            await SupabaseService.signOut();
                            if (mounted) setState(() {});
                          },
                        ),
                      if (SupabaseConfig.isConfigured)
                        const SizedBox(height: 12),
                      _TotalCard(
                        userName: widget.profile.userName,
                        totalKm: _totalKm,
                        totalRuns: _history.length,
                        totalCal: _totalCal,
                      ),
                      const SizedBox(height: 16),
                      _DogStatCard(
                        dogName: widget.profile.dogName,
                        endurance: _endurance,
                        speed: _speed,
                        vitality: _vitality,
                      ),
                      const SizedBox(height: 16),
                      _WeeklyChart(history: _history),
                      const SizedBox(height: 16),
                      const Text('최근 기록',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      if (_history.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          alignment: Alignment.center,
                          child: const Column(children: [
                            Text('아직 기록이 없어요', style: TextStyle(color: _kGrey, fontSize: 15)),
                            SizedBox(height: 8),
                            Text('첫 러닝을 시작해보세요! 🐾', style: TextStyle(color: _kGrey, fontSize: 15)),
                          ]),
                        )
                      else
                        ..._history.map((r) => _RunCard(run: r)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  final bool isLoggedIn;
  final String email;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  const _SyncBanner({
    required this.isLoggedIn,
    required this.email,
    required this.onLogin,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoggedIn) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF4caf50).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF4caf50), width: 1),
        ),
        child: Row(
          children: [
            const Text('☁️', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '클라우드 동기화 중 · $email',
                style: const TextStyle(color: Color(0xFF4caf50), fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            GestureDetector(
              onTap: onLogout,
              child: const Text('로그아웃',
                  style: TextStyle(color: _kGrey, fontSize: 11)),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: onLogin,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kYellow.withValues(alpha: 0.4), width: 1),
        ),
        child: const Row(
          children: [
            Text('☁️', style: TextStyle(fontSize: 16)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                '로그인하면 기록이 자동 저장되고 랭킹에 참여할 수 있어요',
                style: TextStyle(color: _kGrey, fontSize: 12),
              ),
            ),
            Text('로그인 →',
                style: TextStyle(
                    color: _kYellow, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final String userName;
  final double totalKm;
  final int totalRuns;
  final int totalCal;

  const _TotalCard({required this.userName, required this.totalKm, required this.totalRuns, required this.totalCal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(userName.isNotEmpty ? '$userName의 기록' : '내 기록',
              style: const TextStyle(color: _kYellow, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(
            children: [
              _TotalItem(value: totalKm.toStringAsFixed(1), label: '총 거리 (km)'),
              _TotalItem(value: '$totalRuns', label: '총 러닝 횟수'),
              _TotalItem(value: totalCal.toString(), label: '총 칼로리'),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalItem extends StatelessWidget {
  final String value;
  final String label;

  const _TotalItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center,
              style: const TextStyle(color: _kGrey, fontSize: 11)),
        ],
      ),
    );
  }
}

class _DogStatCard extends StatelessWidget {
  final String dogName;
  final int endurance;
  final int speed;
  final int vitality;

  const _DogStatCard({required this.dogName, required this.endurance, required this.speed, required this.vitality});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🐕 ${dogName.isNotEmpty ? dogName : '강아지'} 스탯',
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          _StatRow(label: '지구력', value: endurance, color: _kGreen),
          _StatRow(label: '스피드', value: speed, color: _kBlue),
          _StatRow(label: '활력', value: vitality, color: _kOrange),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(width: 44, child: Text(label, style: const TextStyle(color: _kGrey, fontSize: 13))),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value / 100,
                backgroundColor: _kBg,
                color: color,
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 28,
            child: Text('$value',
                textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  final List<RunRecord> history;

  const _WeeklyChart({required this.history});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      final dateStr = '${d.year}-${d.month}-${d.day}';
      final runs = history.where((r) {
        final rd = DateTime.parse(r.date);
        return '${rd.year}-${rd.month}-${rd.day}' == dateStr;
      });
      final km = runs.fold(0.0, (s, r) => s + r.distance);
      return (label: _dayLabels[d.weekday % 7], km: km, isToday: i == 6);
    });

    final maxKm = days.map((d) => d.km).reduce((a, b) => a > b ? a : b);
    final totalKm = days.fold(0.0, (s, d) => s + d.km);
    final weekRuns = history.where((r) {
      return DateTime.now().difference(DateTime.parse(r.date)).inDays < 7;
    }).length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('이번 주',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              RichText(text: TextSpan(children: [
                TextSpan(text: totalKm.toStringAsFixed(1),
                    style: const TextStyle(color: _kYellow, fontSize: 26, fontWeight: FontWeight.w800)),
                const TextSpan(text: ' km', style: TextStyle(color: _kGrey, fontSize: 13)),
              ])),
              const SizedBox(width: 24),
              RichText(text: TextSpan(children: [
                TextSpan(text: '$weekRuns',
                    style: const TextStyle(color: _kYellow, fontSize: 26, fontWeight: FontWeight.w800)),
                const TextSpan(text: ' 회', style: TextStyle(color: _kGrey, fontSize: 13)),
              ])),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((day) {
                final barH = day.km > 0 ? (day.km / (maxKm > 0 ? maxKm : 1) * 120).clamp(6.0, 120.0) : 4.0;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (day.km > 0)
                        Text(day.km.toStringAsFixed(1),
                            style: const TextStyle(color: _kYellow, fontSize: 9, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Container(
                        height: barH,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: day.km == 0
                              ? const Color(0xFF2a3a4a)
                              : day.isToday ? _kYellow : _kGreen,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        day.label,
                        style: TextStyle(
                          color: day.isToday ? _kYellow : _kGrey,
                          fontSize: 12,
                          fontWeight: day.isToday ? FontWeight.w700 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _RunCard extends StatelessWidget {
  final RunRecord run;

  const _RunCard({required this.run});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDate(run.date),
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              Text(_formatTime(run.elapsed),
                  style: const TextStyle(color: _kGrey, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _RunStat(value: _formatSteps(run.steps), label: '걸음수'),
              _Divider(),
              _RunStat(value: run.distance.toStringAsFixed(2), label: 'km'),
              _Divider(),
              _RunStat(value: _calcPace(run), label: '페이스'),
              _Divider(),
              _RunStat(value: '${run.calories}', label: 'kcal'),
            ],
          ),
        ],
      ),
    );
  }
}

class _RunStat extends StatelessWidget {
  final String value;
  final String label;

  const _RunStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: _kGrey, fontSize: 11)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 32, color: const Color(0xFF2a3a4a));
}
