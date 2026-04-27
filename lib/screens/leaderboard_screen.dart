import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

const _kBg = Color(0xFF0f1923);
const _kCard = Color(0xFF1c2a3a);
const _kYellow = Color(0xFFf0c040);
const _kGrey = Color(0xFF6b7a8d);

const _breedEmoji = {
  'golden_retriever': '🐕',
  'husky': '🐺',
  'greyhound': '🐩',
  'corgi': '🦊',
  'border_collie': '🐾',
  'dalmatian': '⬛',
  'beagle': '👂',
  'pug': '😤',
};

const _rankColors = [
  Color(0xFFFFD700), // 금
  Color(0xFFC0C0C0), // 은
  Color(0xFFCD7F32), // 동
];

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<LeaderboardEntry> _entries = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final entries = await SupabaseService.getWeeklyLeaderboard();
    if (!mounted) return;
    if (entries.isEmpty && SupabaseService.isLoggedIn) {
      setState(() {
        _error = '아직 이번 주 기록이 없어요.\n첫 번째 러너가 되어보세요! 🏃';
        _loading = false;
      });
    } else {
      setState(() { _entries = entries; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = SupabaseService.currentUser?.id ?? '';

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            // 헤더
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text('← 돌아가기',
                        style: TextStyle(
                            color: _kYellow,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ),
                  const Expanded(
                    child: Text('이번 주 랭킹 🏆',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                  ),
                  GestureDetector(
                    onTap: _load,
                    child: const Icon(Icons.refresh, color: _kGrey, size: 22),
                  ),
                ],
              ),
            ),
            const Divider(color: _kCard, height: 1),
            // 기간 표시
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '최근 7일간 총 달린 거리 기준',
                style: const TextStyle(color: _kGrey, fontSize: 12),
              ),
            ),
            // 본문
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _kYellow))
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: _kGrey, fontSize: 15, height: 1.6),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: _kYellow,
                          backgroundColor: _kCard,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 8),
                            itemCount: _entries.length,
                            itemBuilder: (_, i) {
                              final e = _entries[i];
                              final isMe = e.userId == myId;
                              return _RankCard(
                                  entry: e, isMe: isMe);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RankCard extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool isMe;

  const _RankCard({required this.entry, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final rankColor = entry.rank <= 3
        ? _rankColors[entry.rank - 1]
        : _kGrey;
    final emoji = _breedEmoji[entry.breed] ?? '🐕';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isMe
            ? _kYellow.withValues(alpha: 0.12)
            : _kCard,
        borderRadius: BorderRadius.circular(16),
        border: isMe
            ? Border.all(color: _kYellow, width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          // 순위
          SizedBox(
            width: 36,
            child: entry.rank <= 3
                ? Text(
                    ['🥇', '🥈', '🥉'][entry.rank - 1],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22),
                  )
                : Text(
                    '${entry.rank}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: rankColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          // 강아지 이모지
          Text(emoji, style: const TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          // 이름
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      entry.username,
                      style: TextStyle(
                        color: isMe ? _kYellow : Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _kYellow,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('나',
                            style: TextStyle(
                                color: _kBg,
                                fontSize: 10,
                                fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  entry.dogName.isNotEmpty
                      ? '${entry.dogName} · ${entry.totalRuns}회'
                      : '${entry.totalRuns}회',
                  style: const TextStyle(color: _kGrey, fontSize: 12),
                ),
              ],
            ),
          ),
          // 거리
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                entry.totalKm.toStringAsFixed(1),
                style: TextStyle(
                  color: entry.rank <= 3 ? rankColor : Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text('km',
                  style: TextStyle(color: _kGrey, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}
