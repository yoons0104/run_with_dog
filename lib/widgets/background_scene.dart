import 'package:flutter/material.dart';

class BackgroundScene extends StatefulWidget {
  final bool isRunning;

  const BackgroundScene({super.key, required this.isRunning});

  @override
  State<BackgroundScene> createState() => _BackgroundSceneState();
}

class _BackgroundSceneState extends State<BackgroundScene>
    with TickerProviderStateMixin {
  late final List<AnimationController> _cloudControllers;
  late final AnimationController _groundController;

  @override
  void initState() {
    super.initState();
    _cloudControllers = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: Duration(seconds: 22 + i * 6),
      )..repeat(),
    );
    _groundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (widget.isRunning) _groundController.repeat();
  }

  @override
  void didUpdateWidget(BackgroundScene old) {
    super.didUpdateWidget(old);
    if (widget.isRunning != old.isRunning) {
      if (widget.isRunning) {
        _groundController.repeat();
      } else {
        _groundController.stop();
      }
    }
  }

  @override
  void deactivate() {
    for (final c in _cloudControllers) {
      c.stop();
    }
    _groundController.stop();
    super.deactivate();
  }

  @override
  void dispose() {
    for (final c in _cloudControllers) {
      c.dispose();
    }
    _groundController.dispose();
    super.dispose();
  }

  List<Color> _getSkyColors() {
    final h = DateTime.now().hour;
    if (h >= 4 && h < 6) return [const Color(0xFF0d1b3e), const Color(0xFF1a2f5e)];
    if (h >= 6 && h < 8) return [const Color(0xFFff7043), const Color(0xFFffb74d)];
    if (h >= 8 && h < 10) return [const Color(0xFFfb8c00), const Color(0xFF42a5f5)];
    if (h >= 10 && h < 16) return [const Color(0xFF1565c0), const Color(0xFF42a5f5)];
    if (h >= 16 && h < 18) return [const Color(0xFFe64a19), const Color(0xFFff8f00)];
    if (h >= 18 && h < 20) return [const Color(0xFF4a148c), const Color(0xFF880e4f)];
    return [const Color(0xFF0a0e27), const Color(0xFF1a1f4e)];
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final isNight = hour < 6 || hour >= 20;
    final isSunset = (hour >= 6 && hour < 8) || (hour >= 16 && hour < 20);
    final skyColors = _getSkyColors();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Sky gradient
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: skyColors,
                  ),
                ),
              ),
            ),
            // Night: moon + stars
            if (isNight) ...[
              const Positioned(top: 60, right: 70, child: _Moon()),
              ...List.generate(12, (i) => Positioned(
                top: 20.0 + (i * 37) % 120,
                left: 30.0 + (i * 67) % (width - 60),
                child: _Star(large: i % 3 == 0),
              )),
            ] else
              Positioned(
                top: 60,
                right: 60,
                child: _Sun(isOrange: isSunset),
              ),
            // Animated clouds
            ..._cloudControllers.asMap().entries.map((e) {
              final i = e.key;
              return AnimatedBuilder(
                animation: e.value,
                builder: (_, __) => Positioned(
                  top: 40.0 + (i * 31) % 80,
                  left: -88 + e.value.value * (width + 176),
                  child: const _Cloud(),
                ),
              );
            }),
            // Ground
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: height * 0.35,
              child: AnimatedBuilder(
                animation: _groundController,
                builder: (_, __) => _Ground(
                  progress: _groundController.value,
                  screenWidth: width,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Sun extends StatelessWidget {
  final bool isOrange;
  const _Sun({required this.isOrange});

  @override
  Widget build(BuildContext context) => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isOrange ? const Color(0xFFFF6F00) : const Color(0xFFFFD600),
          shape: BoxShape.circle,
        ),
      );
}

class _Moon extends StatelessWidget {
  const _Moon();

  @override
  Widget build(BuildContext context) => Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          color: Color(0xFFe8e0c8),
          shape: BoxShape.circle,
        ),
      );
}

class _Star extends StatelessWidget {
  final bool large;
  const _Star({required this.large});

  @override
  Widget build(BuildContext context) => Container(
        width: large ? 3 : 2,
        height: large ? 3 : 2,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
      );
}

class _Cloud extends StatelessWidget {
  const _Cloud();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 26,
      child: Stack(
        children: [
          Positioned(left: 0, bottom: 0, child: _Bubble(32, 22)),
          Positioned(left: 22, bottom: 0, child: _Bubble(40, 26)),
          Positioned(left: 52, bottom: 0, child: _Bubble(32, 22)),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final double w, h;
  const _Bubble(this.w, this.h);

  @override
  Widget build(BuildContext context) => Container(
        width: w,
        height: h,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      );
}

class _Ground extends StatelessWidget {
  final double progress;
  final double screenWidth;

  const _Ground({required this.progress, required this.screenWidth});

  static const _treeRatios = [0.0, 0.3, 0.6, 1.0, 1.3, 1.6];

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(height: 100, color: const Color(0xFF5d7a3a)),
        ),
        Positioned(
          bottom: 98,
          left: 0,
          child: Transform.translate(
            offset: Offset(-progress * screenWidth, 0),
            child: SizedBox(
              width: screenWidth * 2,
              height: 58,
              child: Stack(
                children: _treeRatios
                    .map((r) => Positioned(
                          left: r * screenWidth,
                          bottom: 0,
                          child: const _Tree(),
                        ))
                    .toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Tree extends StatelessWidget {
  const _Tree();

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFF2d5a1b),
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
          ),
          Container(width: 8, height: 14, color: const Color(0xFF6d4c1f)),
        ],
      );
}
