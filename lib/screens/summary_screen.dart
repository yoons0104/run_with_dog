import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../models/profile.dart';
import '../models/run_record.dart';
import 'running_screen.dart';
import 'history_screen.dart';

const _kBg = Color(0xFF0f1923);
const _kCard = Color(0xFF1c2a3a);
const _kYellow = Color(0xFFf0c040);
const _kGrey = Color(0xFF6b7a8d);

const _dogMessages = {
  'golden_retriever': '항상 네 곁에 있을게 🐾',
  'husky': '어디든 같이 달려줄게 🐺',
  'greyhound': '말은 없지만 늘 옆에 🏃',
  'corgi': '오늘도 최선을 다했잖아! 🦊',
  'border_collie': '오늘 페이스 어땠어? 📊',
  'dalmatian': '아직 더 달릴 수 있어! 💪',
  'beagle': '오늘 어디 달렸어? 👃',
  'pug': '헉헉... 나 죽는 줄 알았어 😤',
};

class SummaryScreen extends StatefulWidget {
  final RunRecord record;
  final Profile profile;

  const SummaryScreen({super.key, required this.record, required this.profile});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final _screenshotCtrl = ScreenshotController();
  bool _sharing = false;

  String _formatTime(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    if (h > 0) return '$h시간 $m분 $sec초';
    if (m > 0) return '$m분 $sec초';
    return '$sec초';
  }

  String get _pace {
    if (widget.record.distance < 0.01) return '--';
    final ps = widget.record.elapsed / widget.record.distance;
    final m = ps ~/ 60;
    final s = (ps % 60).round();
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  String get _stepsDisplay {
    final s = widget.record.steps;
    if (s >= 10000) return '${(s / 10000).toStringAsFixed(1)}만';
    if (s >= 1000) {
      final thousands = s ~/ 1000;
      final rest = s % 1000;
      return '$thousands,${rest.toString().padLeft(3, '0')}';
    }
    return '$s';
  }

  String get _avgSpeed {
    if (widget.record.elapsed < 1) return '0.0';
    return (widget.record.distance / (widget.record.elapsed / 3600))
        .toStringAsFixed(1);
  }

  int get _points {
    final distPts = widget.record.distance.floor() * 10;
    final timePts = (widget.record.elapsed ~/ 600) * 5;
    return distPts + timePts;
  }

  String get _dateStr {
    final d = DateTime.parse(widget.record.date);
    const days = ['일', '월', '화', '수', '목', '금', '토'];
    return '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')} (${days[d.weekday % 7]})';
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final Uint8List? image = await _screenshotCtrl.capture(pixelRatio: 2.0);
      if (image == null) throw Exception('캡처 실패');

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/runwithdog_result.png');
      await file.writeAsBytes(image);

      final dogName = widget.profile.dogName.isNotEmpty
          ? widget.profile.dogName
          : '강아지';
      await Share.shareXFiles(
        [XFile(file.path)],
        text:
            '$dogName랑 ${widget.record.distance.toStringAsFixed(2)}km 달렸어요! 🐾 #RunWithDog',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('공유 중 오류가 발생했습니다')),
        );
      }
    }
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final dogMsg = _dogMessages[widget.profile.breed] ?? '오늘도 수고했어 🐾';

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Screenshot(
                  controller: _screenshotCtrl,
                  child: Container(
                    color: _kBg,
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        Text(_dateStr,
                            style:
                                const TextStyle(color: _kGrey, fontSize: 13)),
                        const SizedBox(height: 8),
                        const Text('오늘도 잘 달렸어!',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 16),
                        Text('"$dogMsg"',
                            style: const TextStyle(
                                color: _kYellow,
                                fontSize: 18,
                                fontStyle: FontStyle.italic)),
                        const SizedBox(height: 20),
                        // 경로 지도
                        if (widget.record.routePoints.length >= 2) ...[
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 24),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: SizedBox(
                                height: 180,
                                child: _RouteMap(
                                    routeLatLngs:
                                        widget.record.routeLatLngs),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // 스탯 그리드
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(children: [
                            Row(children: [
                              _StatCard(
                                  value: _stepsDisplay, label: '걸음수 👣'),
                              const SizedBox(width: 12),
                              _StatCard(
                                  value: widget.record.distance
                                      .toStringAsFixed(2),
                                  label: 'km 📍'),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              _StatCard(
                                  value: _formatTime(widget.record.elapsed),
                                  label: '시간'),
                              const SizedBox(width: 12),
                              _StatCard(
                                  value: '${widget.record.calories}',
                                  label: 'kcal 🔥'),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              _StatCard(value: _avgSpeed, label: 'km/h'),
                              const SizedBox(width: 12),
                              _StatCard(value: _pace, label: '페이스'),
                            ]),
                          ]),
                        ),
                        const SizedBox(height: 16),
                        // 포인트 배너
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 24),
                          child: Container(
                            width: double.infinity,
                            padding:
                                const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: _kYellow,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(children: [
                              const Text('획득 포인트',
                                  style: TextStyle(
                                      color: _kBg,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1)),
                              Text('+$_points pt',
                                  style: const TextStyle(
                                      color: _kBg,
                                      fontSize: 36,
                                      fontWeight: FontWeight.w800)),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // 버튼 행
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(children: [
                // 공유 버튼
                GestureDetector(
                  onTap: _sharing ? null : _share,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _kCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _kYellow.withValues(alpha: 0.4), width: 1),
                    ),
                    alignment: Alignment.center,
                    child: _sharing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _kYellow),
                          )
                        : const Text('📤 공유하기',
                            style: TextStyle(
                                color: _kYellow,
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 10),
                // 기록 / 다시 달리기
                Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => HistoryScreen(
                                profile: widget.profile)),
                      ),
                      child: Container(
                        padding:
                            const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _kCard,
                          borderRadius: BorderRadius.circular(32),
                        ),
                        alignment: Alignment.center,
                        child: const Text('📊 기록 보기',
                            style: TextStyle(
                                color: _kYellow,
                                fontSize: 15,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                RunningScreen(profile: widget.profile)),
                        (_) => false,
                      ),
                      child: Container(
                        padding:
                            const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4caf50),
                          borderRadius: BorderRadius.circular(32),
                        ),
                        alignment: Alignment.center,
                        child: const Text('다시 달리기',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteMap extends StatelessWidget {
  final List<LatLng> routeLatLngs;
  const _RouteMap({required this.routeLatLngs});

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(routeLatLngs),
          padding: const EdgeInsets.all(32),
          maxZoom: 17,
        ),
        interactionOptions:
            const InteractionOptions(flags: InteractiveFlag.none),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.run_with_dog',
        ),
        PolylineLayer(polylines: [
          Polyline(
              points: routeLatLngs,
              color: _kYellow,
              strokeWidth: 3.5),
        ]),
        MarkerLayer(markers: [
          Marker(
            point: routeLatLngs.first,
            child: Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                  color: Color(0xFF4caf50), shape: BoxShape.circle),
            ),
          ),
          Marker(
            point: routeLatLngs.last,
            child: const Icon(Icons.location_on,
                color: Color(0xFFe94560), size: 20),
          ),
        ]),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
            color: _kCard, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(color: _kGrey, fontSize: 12)),
        ]),
      ),
    );
  }
}
