import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_theme.dart';

/// Stepped 3-bar dark navy geometric logo + `Qualiflow` wordmark.
class QualiflowLogo extends StatelessWidget {
  const QualiflowLogo({
    super.key,
    this.showDot = false,
    this.fontSize = 22,
    this.color = AppTheme.navyPrimary,
  });

  final bool showDot;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(fontSize * 0.95, fontSize * 0.85),
            painter: _SteppedBarsPainter(color: color),
          ),
          const SizedBox(width: 8),
          Text(
            showDot ? 'Qualiflow.' : 'Qualiflow',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SteppedBarsPainter extends CustomPainter {
  const _SteppedBarsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final barHeight = size.height * 0.22;
    final radius = Radius.circular(barHeight * 0.35);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, size.height * 0.06, size.width * 0.55, barHeight),
        radius,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.18,
          size.height * 0.39,
          size.width * 0.65,
          barHeight,
        ),
        radius,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.35,
          size.height * 0.72,
          size.width * 0.65,
          barHeight,
        ),
        radius,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SteppedBarsPainter oldDelegate) =>
      oldDelegate.color != color;
}
