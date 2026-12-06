import 'package:flutter/material.dart';

import '../apptheme/app_colors.dart';

/// Simple card illustration with blue scan-corner guides and a moving scan line.
class CcgCardArt extends StatefulWidget {
  final double width;
  const CcgCardArt({super.key, required this.width});

  @override
  State<CcgCardArt> createState() => CcgCardArtState();
}

class CcgCardArtState extends State<CcgCardArt> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w * 88 / 63;
    final reduce = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      width: w + 20,
      height: h + 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: w,
            height: h,
            padding: EdgeInsets.all(w * 0.06),
            decoration: BoxDecoration(color: const Color(0xFFE9C46A), borderRadius: BorderRadius.circular(5)),
            child: Column(
              children: [
                Expanded(
                  flex: 5,
                  child: Container(
                    decoration: BoxDecoration(color: const Color(0xFF23395B), borderRadius: BorderRadius.circular(2)),
                    alignment: const Alignment(0.35, -0.3),
                    child: Container(
                      width: w * 0.24,
                      height: w * 0.24,
                      decoration: const BoxDecoration(color: Color(0xFFFF7A6B), shape: BoxShape.circle),
                    ),
                  ),
                ),
                SizedBox(height: w * 0.05),
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(color: const Color(0xFFFFF6DD), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _CornerPainter())),
          if (!reduce)
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Positioned(
                top: 10 + (h - 4) * Curves.easeInOut.transform(_c.value),
                left: 12,
                right: 12,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor,
                    boxShadow: [BoxShadow(color: AppColors.primaryColor.withValues(alpha: 0.5), blurRadius: 8, spreadRadius: 1)],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.primaryColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 12.0;
    final w = size.width, h = size.height;
    canvas.drawPath(Path()..moveTo(1, l)..lineTo(1, 1)..lineTo(l, 1), p);
    canvas.drawPath(Path()..moveTo(w - l, 1)..lineTo(w - 1, 1)..lineTo(w - 1, l), p);
    canvas.drawPath(Path()..moveTo(w - 1, h - l)..lineTo(w - 1, h - 1)..lineTo(w - l, h - 1), p);
    canvas.drawPath(Path()..moveTo(l, h - 1)..lineTo(1, h - 1)..lineTo(1, h - l), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
