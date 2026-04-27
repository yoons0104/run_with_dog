import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vibration/vibration.dart';
import '../models/profile.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../utils/breed_assets.dart';
import '../widgets/dog_sprite_widget.dart';
import '../widgets/background_scene.dart';
import 'summary_screen.dart';
import 'history_screen.dart';
import 'shop_screen.dart';

const _kBg = Color(0xFF0f1923);
const _kYellow = Color(0xFFf0c040);
const _kGrey = Color(0xFF6b7a8d);

enum _Status { idle, running, paused }

class RunningScreen extends StatefulWidget {
  final Profile profile;

  const RunningScreen({super.key, required this.profile});

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen> {
  _Status _status = _Status.idle;

  // Timer
  final _stopwatch = Stopwatch();
  Timer? _uiTimer;
  int _elapsed = 0;

  // GPS
  StreamSubscription<Position>? _positionStream;
  Position? _lastPosition;
  double _distance = 0;

  // Pedometer
  StreamSubscription<StepCount>? _stepStream;
  int _stepsTotal = 0;
  int _stepsOffset = 0;
  int? _stepBase;

  // Route
  final List<LatLng> _routePoints = [];
  LatLng? _currentLatLng;

  // Map
  bool _showMap = false;
  final _mapController = MapController();
  bool _mapInitialized = false;

  // Auto-pause
  bool _isAutoPaused = false;
  Timer? _autoPauseCheckTimer;
  DateTime? _lastPositionTime;

  // km 알림
  int _lastKmAlerted = 0;
  String? _kmAlertMsg;
  Timer? _kmAlertTimer;

  late final String? _colorId =
      BreedAssets.toColorId(widget.profile.breed, widget.profile.color);
  late final List<String> _runningFrames =
      BreedAssets.runningFrames(widget.profile.breed, colorId: _colorId);
  late final List<String> _idleFrames =
      BreedAssets.idleFrames(widget.profile.breed, colorId: _colorId);

  @override
  void initState() {
    super.initState();
    _fetchInitialPosition();
  }

  Future<void> _fetchInitialPosition() async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos != null && mounted) {
        setState(() => _currentLatLng = LatLng(pos.latitude, pos.longitude));
      }
    } catch (_) {}
  }

  // ─── 권한 요청 ─────────────────────────────────────────────────
  Future<bool> _requestPermissions() async {
    LocationPermission locPerm = await Geolocator.checkPermission();
    if (locPerm == LocationPermission.denied) {
      locPerm = await Geolocator.requestPermission();
    }
    if (locPerm == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('위치 권한이 필요합니다. 설정에서 허용해주세요.')),
        );
      }
      return false;
    }

    final activityStatus = await Permission.activityRecognition.request();
    if (activityStatus.isDenied && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('걸음수 측정을 위한 권한이 필요합니다.')),
      );
    }

    return locPerm == LocationPermission.always ||
        locPerm == LocationPermission.whileInUse;
  }

  // ─── GPS 시작 ──────────────────────────────────────────────────
  void _startGPS() {
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 3,
      ),
    ).listen(_onPosition, onError: (_) {});
  }

  void _onPosition(Position pos) {
    final latlng = LatLng(pos.latitude, pos.longitude);
    _lastPositionTime = DateTime.now();

    // 자동 재개: 자동 일시정지 중에 움직임 감지
    if (_status == _Status.paused && _isAutoPaused) {
      _autoResume();
    }

    if (_status != _Status.running) {
      _lastPosition = pos;
      return;
    }

    // 거리 계산
    double extraDist = 0;
    if (_lastPosition != null) {
      final meters = Geolocator.distanceBetween(
        _lastPosition!.latitude,
        _lastPosition!.longitude,
        pos.latitude,
        pos.longitude,
      );
      if (meters >= 1) extraDist = meters / 1000;
    }
    _lastPosition = pos;

    setState(() {
      _currentLatLng = latlng;
      _routePoints.add(latlng);
      _distance += extraDist;
    });

    if (_showMap && _mapInitialized) {
      _mapController.move(latlng, 16);
    }

    // km 단위 알림
    final newKm = _distance.floor();
    if (newKm > _lastKmAlerted) {
      _lastKmAlerted = newKm;
      _triggerKmAlert(newKm);
    }
  }

  Future<void> _triggerKmAlert(int km) async {
    final name = widget.profile.dogName;
    final messages = [
      '$km km 달성! ${name.isNotEmpty ? "$name가" : "강아지가"} 신났어요 🐾',
      '$km km! 이 페이스 완전 좋아! 💨',
      '$km km 돌파! 조금만 더 가자! 🏃',
    ];
    final msg = messages[km % messages.length];

    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) Vibration.vibrate(duration: 400);

    if (mounted) {
      setState(() => _kmAlertMsg = msg);
      _kmAlertTimer?.cancel();
      _kmAlertTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _kmAlertMsg = null);
      });
    }
  }

  // ─── 자동 일시정지 타이머 ──────────────────────────────────────
  void _startAutoPauseTimer() {
    _autoPauseCheckTimer?.cancel();
    _lastPositionTime = DateTime.now();
    _autoPauseCheckTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_status == _Status.running && _lastPositionTime != null) {
        final seconds =
            DateTime.now().difference(_lastPositionTime!).inSeconds;
        if (seconds >= 10) _autoPause();
      }
    });
  }

  void _autoPause() {
    if (_status != _Status.running) return;
    _isAutoPaused = true;
    _stopwatch.stop();
    _uiTimer?.cancel();
    _autoPauseCheckTimer?.cancel();
    _stepsOffset = _stepsTotal;
    _stepBase = null;
    setState(() => _status = _Status.paused);
  }

  void _autoResume() {
    if (_status != _Status.paused || !_isAutoPaused) return;
    _isAutoPaused = false;
    _stopwatch.start();
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed = _stopwatch.elapsed.inSeconds);
    });
    _startAutoPauseTimer();
    setState(() => _status = _Status.running);
  }

  // ─── 만보기 시작 ───────────────────────────────────────────────
  void _startPedometer() {
    _stepStream = Pedometer.stepCountStream.listen(
      _onStepCount,
      onError: (_) {},
      cancelOnError: false,
    );
  }

  void _onStepCount(StepCount event) {
    if (_status != _Status.running) return;
    _stepBase ??= event.steps;
    setState(() {
      _stepsTotal = _stepsOffset + (event.steps - _stepBase!);
    });
  }

  // ─── 달리기 제어 ───────────────────────────────────────────────
  Future<void> _start() async {
    final ok = await _requestPermissions();
    if (!ok) return;

    _stopwatch.start();
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed = _stopwatch.elapsed.inSeconds);
    });

    _startGPS();
    _startPedometer();
    _startAutoPauseTimer();

    setState(() => _status = _Status.running);
  }

  void _pause() {
    _stopwatch.stop();
    _uiTimer?.cancel();
    _autoPauseCheckTimer?.cancel();
    _isAutoPaused = false;
    _stepsOffset = _stepsTotal;
    _stepBase = null;
    setState(() => _status = _Status.paused);
  }

  void _resume() {
    _isAutoPaused = false;
    _stopwatch.start();
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed = _stopwatch.elapsed.inSeconds);
    });
    _startAutoPauseTimer();
    setState(() => _status = _Status.running);
  }

  Future<void> _finish() async {
    _stopwatch.stop();
    _uiTimer?.cancel();
    _autoPauseCheckTimer?.cancel();
    _positionStream?.cancel();
    _stepStream?.cancel();

    final calories = widget.profile.calcCalories(_elapsed);
    final routeData =
        _routePoints.map((p) => [p.latitude, p.longitude]).toList();

    final record = await StorageService.addRun(
      elapsed: _elapsed,
      distance: _distance,
      calories: calories,
      steps: _stepsTotal,
      routePoints: routeData,
    );
    // 백그라운드 클라우드 동기화 (실패해도 무시)
    SupabaseService.syncRun(record);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              SummaryScreen(record: record, profile: widget.profile),
        ),
      );
    }
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    _stopwatch.stop();
    _positionStream?.cancel();
    _stepStream?.cancel();
    _autoPauseCheckTimer?.cancel();
    _kmAlertTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  // ─── 표시값 계산 ───────────────────────────────────────────────
  String get _timeDisplay {
    final h = _elapsed ~/ 3600;
    final m = (_elapsed % 3600) ~/ 60;
    final s = _elapsed % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '${h.toString().padLeft(2, '0')}:$mm:$ss' : '$mm:$ss';
  }

  String get _paceDisplay {
    if (_distance < 0.01) return "--'--\"";
    final ps = _elapsed / _distance;
    final m = ps ~/ 60;
    final s = (ps % 60).round();
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  String get _stepsDisplay {
    if (_stepsTotal >= 10000) {
      return '${(_stepsTotal / 10000).toStringAsFixed(1)}만';
    }
    return _stepsTotal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  int get _calories => widget.profile.calcCalories(_elapsed);

  String get _dogIdleMessage {
    final name = widget.profile.dogName;
    return name.isNotEmpty ? '$name랑 달릴 준비됐어? 🐾' : '준비됐어? 같이 달리자! 🐾';
  }

  String get _dogPausedMessage {
    final name = widget.profile.dogName;
    return name.isNotEmpty ? '$name가 기다리고 있어! 🐾' : '기다릴게, 언제든지! 🐾';
  }

  // ─── 강아지 뷰 ─────────────────────────────────────────────────
  Widget _buildDogView() {
    final isRunning = _status == _Status.running;
    final frames = isRunning ? _runningFrames : _idleFrames;
    final fps = isRunning ? 10.0 : 6.0;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DogSpriteWidget(
            frames: frames,
            fps: fps,
            size: 160,
            equippedItems: widget.profile.equippedItems,
          ),
          if (_status == _Status.idle)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_dogIdleMessage,
                  style: const TextStyle(
                      color: _kYellow,
                      fontSize: 16,
                      fontWeight: FontWeight.w500)),
            ),
          if (_status == _Status.paused) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_dogPausedMessage,
                  style: const TextStyle(
                      color: _kYellow,
                      fontSize: 16,
                      fontWeight: FontWeight.w500)),
            ),
            if (_isAutoPaused) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('🚦 자동 일시정지 — 다시 움직이면 재개',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ─── 지도 뷰 ───────────────────────────────────────────────────
  Widget _buildMapView() {
    final center = _currentLatLng ?? const LatLng(37.5665, 126.9780);

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 16,
        onMapReady: () => _mapInitialized = true,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.run_with_dog',
        ),
        if (_routePoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: _routePoints,
                color: _kYellow,
                strokeWidth: 3.5,
              ),
            ],
          ),
        if (_routePoints.isNotEmpty)
          MarkerLayer(
            markers: [
              Marker(
                point: _routePoints.first,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4caf50),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Marker(
                point: _routePoints.last,
                child: const Icon(Icons.my_location,
                    color: Colors.blue, size: 22),
              ),
            ],
          ),
        if (_routePoints.isEmpty)
          const Align(
            alignment: Alignment.center,
            child: _MapOverlayText('달리기를 시작하면\n경로가 표시됩니다'),
          ),
      ],
    );
  }

  // ─── UI ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: Stack(
        children: [
          Positioned.fill(
              child: BackgroundScene(isRunning: _status == _Status.running)),
          // km 달성 배너
          if (_kmAlertMsg != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: _KmAlertBanner(message: _kmAlertMsg!),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                // 상단 버튼 행
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      // 샵 버튼 (idle 상태에만)
                      if (_status == _Status.idle) ...[
                        GestureDetector(
                          onTap: () async {
                            await Navigator.push<Profile>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ShopScreen(profile: widget.profile),
                              ),
                            );
                            if (mounted) setState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('🛍️ 샵',
                                style: TextStyle(
                                    color: _kYellow,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      // 지도 토글
                      GestureDetector(
                        onTap: () {
                          setState(() => _showMap = !_showMap);
                          if (_showMap &&
                              _mapInitialized &&
                              _currentLatLng != null) {
                            _mapController.move(_currentLatLng!, 16);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: _showMap
                                ? _kYellow.withValues(alpha: 0.2)
                                : Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                            border: _showMap
                                ? Border.all(color: _kYellow, width: 1)
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _showMap ? Icons.pets : Icons.map_outlined,
                                color: _kYellow,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _showMap ? '강아지' : '지도',
                                style: const TextStyle(
                                    color: _kYellow,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      // 기록 버튼
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                HistoryScreen(profile: widget.profile),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('📊 기록',
                              style: TextStyle(
                                  color: _kYellow,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
                // 타이머
                const SizedBox(height: 8),
                Text(
                  _timeDisplay,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 72,
                    fontWeight: FontWeight.w200,
                    letterSpacing: -2,
                  ),
                ),
                const Text('시간',
                    style: TextStyle(
                        color: _kGrey, fontSize: 14, letterSpacing: 2)),
                // 강아지 or 지도
                Expanded(
                  child: _showMap ? _buildMapView() : _buildDogView(),
                ),
                // 스탯 2x2
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Row(children: [
                        _StatBox(value: _stepsDisplay, label: '걸음수 👣'),
                        const SizedBox(width: 12),
                        _StatBox(
                            value: _distance.toStringAsFixed(2),
                            label: 'km 📍'),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        _StatBox(value: _paceDisplay, label: '페이스'),
                        const SizedBox(width: 12),
                        _StatBox(value: '$_calories', label: 'kcal 🔥'),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // 버튼
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildButtons(),
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons() {
    switch (_status) {
      case _Status.idle:
        return _RunBtn(
            label: '시작', color: const Color(0xFF4caf50), onTap: _start);
      case _Status.running:
        return Row(children: [
          Expanded(
              child: _RunBtn(
                  label: '일시정지',
                  color: const Color(0xFFf0a500),
                  onTap: _pause)),
          const SizedBox(width: 12),
          Expanded(
              child: _RunBtn(
                  label: '종료',
                  color: const Color(0xFFe94560),
                  onTap: _finish)),
        ]);
      case _Status.paused:
        return Row(children: [
          Expanded(
              child: _RunBtn(
                  label: '재개',
                  color: const Color(0xFF4caf50),
                  onTap: _resume)),
          const SizedBox(width: 12),
          Expanded(
              child: _RunBtn(
                  label: '종료',
                  color: const Color(0xFFe94560),
                  onTap: _finish)),
        ]);
    }
  }
}

// ─── km 달성 배너 ────────────────────────────────────────────────
class _KmAlertBanner extends StatelessWidget {
  final String message;
  const _KmAlertBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFf0c040),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF0f1923),
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ─── 지도 오버레이 텍스트 ────────────────────────────────────────
class _MapOverlayText extends StatelessWidget {
  final String text;
  const _MapOverlayText(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
            color: Colors.white70, fontSize: 13, height: 1.5),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xBF0F1923),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: _kGrey, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _RunBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _RunBtn(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(32),
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
      ),
    );
  }
}
