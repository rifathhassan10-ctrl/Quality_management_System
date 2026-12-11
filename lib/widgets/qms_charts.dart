import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import 'motion_widgets.dart';

/// Smooth multi-line / area chart inspired by References #1 and #2.
/// Draws trend lines on first load and optionally shows a point tooltip on tap.
class QualityTrendChart extends StatefulWidget {
  const QualityTrendChart({
    super.key,
    required this.labels,
    required this.seriesA,
    this.seriesB,
    this.colorA = const Color(0xFF2563EB),
    this.colorB = const Color(0xFF7C3AED),
    this.height = 140,
    this.enablePointTooltip = false,
  });

  final List<String> labels;
  final List<double> seriesA;
  final List<double>? seriesB;
  final Color colorA;
  final Color colorB;
  final double height;
  final bool enablePointTooltip;

  @override
  State<QualityTrendChart> createState() => _QualityTrendChartState();
}

class _QualityTrendChartState extends State<QualityTrendChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasAnimated = false;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasAnimated) return;
    _hasAnimated = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant QualityTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.labels.length != widget.labels.length) {
      _selectedIndex = null;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap(TapDownDetails details, double width) {
    if (!widget.enablePointTooltip || widget.seriesA.isEmpty) return;
    final count = widget.seriesA.length;
    if (count == 1) {
      setState(() => _selectedIndex = 0);
      return;
    }
    final stepX = width / (count - 1);
    final idx = (details.localPosition.dx / stepX).round().clamp(0, count - 1);
    setState(() {
      _selectedIndex = _selectedIndex == idx ? null : idx;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedIndex;
    final hasValidSelected = selected != null &&
        selected >= 0 &&
        selected < widget.seriesA.length &&
        selected < widget.labels.length;

    return Column(
      children: [
        if (widget.enablePointTooltip)
          AnimatedSwitcher(
            duration: AppMotion.resolve(context, AppMotion.fast),
            child: hasValidSelected
                ? Padding(
                    key: ValueKey(selected),
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.navyPrimary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${widget.labels[selected]}: ${widget.seriesA[selected].toInt()}'
                          '${widget.seriesB != null && selected < widget.seriesB!.length ? ' · Closed: ${widget.seriesB![selected].toInt()}' : ''}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox(height: 0),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: widget.enablePointTooltip
                  ? (d) => _handleTap(d, constraints.maxWidth)
                  : null,
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final progress = CurvedAnimation(
                      parent: _controller,
                      curve: Curves.easeOutCubic,
                    ).value;
                    return CustomPaint(
                      painter: _TrendChartPainter(
                        seriesA: widget.seriesA,
                        seriesB: widget.seriesB,
                        colorA: widget.colorA,
                        colorB: widget.colorB,
                        progress: progress,
                        selectedIndex: hasValidSelected ? selected : null,
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: widget.labels
              .map(
                (l) => Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({
    required this.seriesA,
    required this.seriesB,
    required this.colorA,
    required this.colorB,
    required this.progress,
    this.selectedIndex,
  });

  final List<double> seriesA;
  final List<double>? seriesB;
  final Color colorA;
  final Color colorB;
  final double progress;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final allVals = [...seriesA, if (seriesB != null) ...seriesB!];
    final maxVal =
        allVals.isEmpty ? 1.0 : math.max(1.0, allVals.reduce(math.max));

    _drawSeries(
      canvas,
      size,
      seriesA,
      maxVal,
      colorA,
      fillArea: true,
      highlightIndex: selectedIndex,
    );
    if (seriesB != null && seriesB!.isNotEmpty) {
      _drawSeries(
        canvas,
        size,
        seriesB!,
        maxVal,
        colorB,
        fillArea: false,
        highlightIndex: selectedIndex,
      );
    }
  }

  void _drawSeries(
    Canvas canvas,
    Size size,
    List<double> values,
    double maxVal,
    Color color, {
    required bool fillArea,
    int? highlightIndex,
  }) {
    if (values.isEmpty) return;
    final stepX =
        values.length > 1 ? size.width / (values.length - 1) : size.width;
    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final norm = (values[i] / maxVal).clamp(0.0, 1.0);
      final y = size.height - (norm * (size.height - 14)) - 7;
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final midX = (prev.dx + curr.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    if (fillArea && progress > 0.05) {
      final areaPath = Path.from(path)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      final areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.22 * progress),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(areaPath, areaPaint);
    }

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    if (progress >= 0.999) {
      canvas.drawPath(path, linePaint);
    } else if (progress > 0.0) {
      final partial = Path();
      for (final ui.PathMetric metric in path.computeMetrics()) {
        partial.addPath(
          metric.extractPath(0, metric.length * progress),
          Offset.zero,
        );
      }
      canvas.drawPath(partial, linePaint);
    }

    if (progress > 0.75) {
      final dotAlpha = ((progress - 0.75) / 0.25).clamp(0.0, 1.0);
      final fillDot = Paint()..color = Colors.white.withValues(alpha: dotAlpha);
      final strokeDot = Paint()
        ..color = color.withValues(alpha: dotAlpha)
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke;
      for (int i = 0; i < points.length; i++) {
        final p = points[i];
        final radius = highlightIndex == i ? 6.0 : 4.2;
        canvas.drawCircle(p, radius, fillDot);
        canvas.drawCircle(p, radius, strokeDot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) =>
      oldDelegate.seriesA != seriesA ||
      oldDelegate.seriesB != seriesB ||
      oldDelegate.progress != progress ||
      oldDelegate.selectedIndex != selectedIndex;
}

/// Segmented semi-circular Resolution Rate gauge inspired by Reference #1.
class ResolutionArcGauge extends StatelessWidget {
  const ResolutionArcGauge({
    super.key,
    required this.percentage,
    this.segments = 18,
  });

  final double percentage;
  final int segments;

  @override
  Widget build(BuildContext context) {
    final clamped = percentage.clamp(0.0, 100.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: AppMotion.resolve(context, AppMotion.medium),
      curve: Curves.easeOutCubic,
      builder: (context, animatedPct, _) {
        return SizedBox(
          height: 105,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              CustomPaint(
                size: const Size(150, 88),
                painter: _ArcGaugePainter(
                  fraction: animatedPct / 100.0,
                  segments: segments,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${animatedPct.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryText(context),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  const _ArcGaugePainter({
    required this.fraction,
    required this.segments,
  });

  final double fraction;
  final int segments;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 8);
    final radius = math.min(size.width / 2, size.height) - 8;
    final activeCount = (fraction * segments).round();

    for (int i = 0; i < segments; i++) {
      final angle = math.pi + (i / (segments - 1)) * math.pi;
      final start = Offset(
        center.dx + math.cos(angle) * (radius - 10),
        center.dy + math.sin(angle) * (radius - 10),
      );
      final end = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final paint = Paint()
        ..color = i < activeCount
            ? const Color(0xFF6366F1)
            : const Color(0xFFE2E8F0)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) =>
      oldDelegate.fraction != fraction;
}
