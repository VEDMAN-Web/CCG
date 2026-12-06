import 'package:flutter/material.dart';

enum SpiritLevelAxis { horizontal, vertical }

/// Bubble-style spirit level shown on the live scanner. Color/marker position
/// reflect how aligned (or off) the phone currently is on the chosen axis.
class SpiritLevelBar extends StatelessWidget {
  /// Maximum tilt that maps to a full-red bubble. Must match the controller's
  /// equivalent threshold to keep visuals and capture-gating in sync.
  static const double levelRedAtDeg = 16.0;

  final SpiritLevelAxis axis;
  final double tiltDegrees;
  final double levelScore;
  final bool isCentered;

  const SpiritLevelBar({
    super.key,
    required this.axis,
    required this.tiltDegrees,
    required this.levelScore,
    required this.isCentered,
  });

  @override
  Widget build(BuildContext context) {
    final isH = axis == SpiritLevelAxis.horizontal;
    return RepaintBoundary(
      // Keep this widget isolated so scanner preview repaints don't force
      // unnecessary raster work for the spirit level on iOS.
      child: SizedBox(
        width: isH ? 300 : 20,
        height: isH ? 20 : 260,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: 0,
            end: (tiltDegrees / levelRedAtDeg).clamp(-1.0, 1.0),
          ),
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          builder: (context, animatedOffset, _) {
            return CustomPaint(
              painter: SpiritLevelBarPainter(
                isHorizontal: isH,
                normalizedOffset: animatedOffset,
                levelScore: levelScore,
                isCentered: isCentered,
              ),
            );
          },
        ),
      ),
    );
  }
}

class SpiritLevelBarPainter extends CustomPainter {
  final bool isHorizontal;
  final double normalizedOffset;
  final double levelScore;
  final bool isCentered;

  const SpiritLevelBarPainter({
    required this.isHorizontal,
    required this.normalizedOffset,
    required this.levelScore,
    required this.isCentered,
  });

  static Color _colorFromScore(double score) {
    const green = Color(0xFF32FF32);
    const yellow = Color(0xFFFFEB3B);
    const red = Color(0xFFFF5252);
    final s = score.clamp(0.0, 1.0);
    if (s <= 0.5) return Color.lerp(green, yellow, s * 2)!;
    return Color.lerp(yellow, red, (s - 0.5) * 2)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final accent = _colorFromScore(levelScore);
    final barTint = Color.lerp(
      const Color(0x8838FF72),
      accent.withValues(alpha: 0.55),
      levelScore,
    )!;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.shortestSide),
      ),
      Paint()
        ..shader = LinearGradient(
          colors: [barTint, barTint.withValues(alpha: 0.35)],
        ).createShader(Offset.zero & size),
    );

    final markerPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2;
    if (isHorizontal) {
      canvas.drawLine(
        Offset(size.width / 2 - 26, 0),
        Offset(size.width / 2 - 26, size.height),
        markerPaint,
      );
      canvas.drawLine(
        Offset(size.width / 2 + 26, 0),
        Offset(size.width / 2 + 26, size.height),
        markerPaint,
      );
    } else {
      canvas.drawLine(
        Offset(0, size.height / 2 - 26),
        Offset(size.width, size.height / 2 - 26),
        markerPaint,
      );
      canvas.drawLine(
        Offset(0, size.height / 2 + 26),
        Offset(size.width, size.height / 2 + 26),
        markerPaint,
      );
    }

    final t = ((normalizedOffset + 1) / 2).clamp(0.0, 1.0);
    final bubbleCenter = isHorizontal
        ? Offset(t * size.width, size.height / 2)
        : Offset(size.width / 2, t * size.height);

    if (isCentered) {
      canvas.drawCircle(
        bubbleCenter,
        18,
        Paint()
          ..color = accent.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Avoid expensive blur mask filter each frame for smoother iOS rendering.
    canvas.drawCircle(
      bubbleCenter,
      14,
      Paint()..color = accent.withValues(alpha: 0.26),
    );

    canvas.drawCircle(
      bubbleCenter,
      12,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, accent],
        ).createShader(Rect.fromCircle(center: bubbleCenter, radius: 12)),
    );

    canvas.drawCircle(
      bubbleCenter.translate(-3, -3),
      3,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(SpiritLevelBarPainter old) =>
      old.normalizedOffset != normalizedOffset ||
          old.levelScore != levelScore ||
          old.isCentered != isCentered;
}
