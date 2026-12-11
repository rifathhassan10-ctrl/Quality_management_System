import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_theme.dart';

/// Brand mark & wordmark matching `https://qualiflow-iota.vercel.app/` (`ikin` / `ikin QMS`):
/// Teal concentric open arcs around a central dot and vertical stem + bold lowercase `ikin`.
class QualiflowLogo extends StatelessWidget {
  const QualiflowLogo({
    super.key,
    this.showDot = false,
    this.showQmsSuffix = false,
    this.fontSize = 22,
    this.color,
  });

  final bool showDot;
  final bool showQmsSuffix;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final label = showQmsSuffix ? 'ikin QMS' : 'ikin';
    final effectiveColor = color ?? AppTheme.secondaryText(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(fontSize * 1.05, fontSize * 1.05),
            painter: const _IkinMarkPainter(),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: effectiveColor,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _IkinMarkPainter extends CustomPainter {
  const _IkinMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.44;
    final innerRadius = size.width * 0.27;

    final arcPaint = Paint()
      ..color = AppTheme.tealDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, size.width * 0.11)
      ..strokeCap = StrokeCap.round;

    // Outer open arc (gap at bottom)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      math.pi * 0.68,
      math.pi * 1.64,
      false,
      arcPaint,
    );

    // Inner open arc (gap at bottom)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: innerRadius),
      math.pi * 0.72,
      math.pi * 1.56,
      false,
      arcPaint,
    );

    // Central dot + vertical stem
    final dotPaint = Paint()
      ..color = AppTheme.tealAccent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size.width * 0.10, dotPaint);

    final stemPaint = Paint()
      ..color = AppTheme.tealDark
      ..strokeWidth = math.max(2.0, size.width * 0.11)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy + size.width * 0.12),
      Offset(center.dx, size.height * 0.90),
      stemPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _IkinMarkPainter oldDelegate) => false;
}
