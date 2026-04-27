import 'package:flutter/material.dart';
import '../models/shop_item.dart';

class DogSpriteWidget extends StatefulWidget {
  final List<String> frames;
  final double fps;
  final double size;
  final Map<String, String> equippedItems; // slot → itemId

  const DogSpriteWidget({
    super.key,
    required this.frames,
    this.fps = 8,
    this.size = 96,
    this.equippedItems = const {},
  });

  @override
  State<DogSpriteWidget> createState() => _DogSpriteWidgetState();
}

class _DogSpriteWidgetState extends State<DogSpriteWidget>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  int _frameIndex = 0;

  @override
  void initState() {
    super.initState();
    _buildController();
  }

  void _buildController() {
    final duration = Duration(
      milliseconds: (1000 / widget.fps * widget.frames.length).round(),
    );
    _controller = AnimationController(vsync: this, duration: duration)
      ..repeat()
      ..addListener(_onTick);
  }

  void _onTick() {
    final idx =
        (_controller.value * widget.frames.length).floor() %
        widget.frames.length;
    if (idx != _frameIndex) setState(() => _frameIndex = idx);
  }

  @override
  void didUpdateWidget(DogSpriteWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fps != widget.fps ||
        oldWidget.frames.length != widget.frames.length) {
      _controller.duration = Duration(
        milliseconds: (1000 / widget.fps * widget.frames.length).round(),
      );
      if (!_controller.isAnimating) _controller.repeat();
      _frameIndex = 0;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s,
      height: s,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 강아지 스프라이트
          Image.asset(
            widget.frames[_frameIndex],
            width: s,
            height: s,
            filterQuality: FilterQuality.none,
          ),
          // 장착 아이템 오버레이
          ...widget.equippedItems.entries.map((e) {
            final item = ShopItems.findById(e.value);
            if (item == null) return const SizedBox.shrink();
            return Positioned(
              top: s * item.offsetTop,
              left: s * item.offsetLeft,
              child: Text(
                item.emoji,
                style: TextStyle(fontSize: s * item.emojiScale),
              ),
            );
          }),
        ],
      ),
    );
  }
}
