import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Slow, subtle peach-to-lavender gradient background inspired by Reference #3.
/// - Continuous across pushed screens via a shared phase clock.
/// - Pauses continuous motion when the app moves to the background.
/// - Renders a static gradient when reduced motion is enabled.
class AnimatedAppBackground extends StatefulWidget {
  const AnimatedAppBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<AnimatedAppBackground> createState() => _AnimatedAppBackgroundState();
}

class _AnimatedAppBackgroundState extends State<AnimatedAppBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static final DateTime _sharedEpoch = DateTime.now();
  static const int _cycleMs = 14000;

  late final AnimationController _controller;
  bool _inForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _cycleMs),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (_inForeground == active) return;
    _inForeground = active;
    _syncAnimationState();
  }

  void _syncAnimationState() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || !_inForeground) {
      _controller.stop();
      return;
    }
    if (!_controller.isAnimating) {
      // Align with the shared epoch so pushed screens stay continuous.
      final elapsedMs =
          DateTime.now().difference(_sharedEpoch).inMilliseconds % _cycleMs;
      _controller.value = elapsedMs / _cycleMs;
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = isDark
        ? const [
            Color(0xFF0B1120), // Deep midnight slate
            Color(0xFF131B2E), // Dark navy
            Color(0xFF1B1638), // Subtle plum indigo
            Color(0xFF0F172A), // Slate base
          ]
        : const [
            Color(0xFFFFEFE6), // Warm peach blush
            Color(0xFFF9EFF8), // Soft rose mist
            Color(0xFFEDE9FE), // Soft lavender
            Color(0xFFF4F6FF), // Cool periwinkle
          ];

    if (reduceMotion) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0.0, 0.4, 0.78, 1.0],
            colors: colors,
          ),
        ),
        child: widget.child,
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final angle = _controller.value * math.pi * 2;
        final dx = math.sin(angle) * 0.14;
        final dy = math.cos(angle) * 0.12;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-0.85 + dx, -1.0 + dy),
              end: Alignment(0.85 - dx, 1.0 - dy),
              stops: const [0.0, 0.36, 0.72, 1.0],
              colors: colors,
            ),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
