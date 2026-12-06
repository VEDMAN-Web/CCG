import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A trading card with scan corners and a moving scan line.
class ScanArt extends StatefulWidget {
  final double width;
  final Color accent;
  const ScanArt({super.key, this.width = 190, this.accent = C.blue});
  @override
  State<ScanArt> createState() => _ScanArtState();
}

class _ScanArtState extends State<ScanArt> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w * 1.4;
    return SizedBox(
      width: w + 36,
      height: h + 36,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ScanPainter(_c.value, widget.accent)),
      ),
    );
  }
}

class _ScanPainter extends CustomPainter {
  final double t;
  final Color accent;
  _ScanPainter(this.t, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 18.0;
    final card = Rect.fromLTWH(pad, pad, size.width - pad * 2, size.height - pad * 2);
    final r = RRect.fromRectAndRadius(card, const Radius.circular(14));

    // shadow + card body
    canvas.drawRRect(r.shift(const Offset(0, 10)), Paint()..color = C.blue.withValues(alpha: 0.18)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    canvas.drawRRect(r, Paint()..color = const Color(0xFFFFD166));
    final inner = RRect.fromRectAndRadius(card.deflate(card.width * 0.07), const Radius.circular(8));
    canvas.drawRRect(inner, Paint()..color = C.white);

    // artwork window
    final art = Rect.fromLTWH(inner.left + 10, inner.top + 10, inner.width - 20, inner.height * 0.55);
    canvas.drawRRect(
      RRect.fromRectAndRadius(art, const Radius.circular(6)),
      Paint()..shader = const LinearGradient(colors: [Color(0xFF3C6BFF), Color(0xFF0E2A88)], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(art),
    );
    canvas.drawCircle(art.center + Offset(art.width * 0.18, -art.height * 0.12), art.width * 0.16, Paint()..color = const Color(0xFFFF8A65));
    final hill = Path()
      ..moveTo(art.left, art.bottom)
      ..quadraticBezierTo(art.left + art.width * 0.35, art.top + art.height * 0.45, art.left + art.width * 0.7, art.bottom)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFF6FA0FF).withValues(alpha: 0.7));

    // text lines
    final lp = Paint()..color = C.line;
    for (var i = 0; i < 3; i++) {
      final y = art.bottom + 16 + i * 14.0;
      final w = (inner.width - 20) * (i == 2 ? 0.55 : 0.9);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(inner.left + 10, y, w, 7), const Radius.circular(4)), lp);
    }

    // scan corners
    final cp = Paint()
      ..color = accent
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 22.0;
    final o = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    for (final (x, y, dx, dy) in [
      (o.left, o.top, 1.0, 1.0),
      (o.right, o.top, -1.0, 1.0),
      (o.left, o.bottom, 1.0, -1.0),
      (o.right, o.bottom, -1.0, -1.0),
    ]) {
      canvas.drawLine(Offset(x, y), Offset(x + l * dx, y), cp);
      canvas.drawLine(Offset(x, y), Offset(x, y + l * dy), cp);
    }

    // scan line
    final y = card.top + card.height * (0.08 + 0.84 * Curves.easeInOut.transform(t));
    canvas.drawRect(
      Rect.fromLTWH(card.left - 6, y - 18, card.width + 12, 18),
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [accent.withValues(alpha: 0), accent.withValues(alpha: 0.22)]).createShader(Rect.fromLTWH(0, y - 18, 1, 18)),
    );
    canvas.drawLine(Offset(card.left - 6, y), Offset(card.right + 6, y), Paint()..color = accent..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(_ScanPainter old) => old.t != t;
}

/// Four animated sub-grade bars (onboarding page 2).
class SubgradeArt extends StatelessWidget {
  const SubgradeArt({super.key});
  @override
  Widget build(BuildContext context) {
    const rows = [('Centering', 9.5), ('Corners', 9.0), ('Edges', 8.5), ('Surface', 9.0)];
    return Container(
      width: 280,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(24), boxShadow: [
        BoxShadow(color: C.blue.withValues(alpha: 0.12), blurRadius: 30, offset: const Offset(0, 14)),
      ]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < rows.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: rows[i].$2 / 10),
              duration: Duration(milliseconds: 900 + i * 180),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Row(children: [
                SizedBox(width: 82, child: Text(rows[i].$1, style: T.body(14, color: C.slate, w: FontWeight.w500))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: LinearProgressIndicator(value: v, minHeight: 9, backgroundColor: C.blueSoft, valueColor: const AlwaysStoppedAnimation(C.blue)),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(width: 30, child: Text((v * 10).toStringAsFixed(1), style: T.mono(13), textAlign: TextAlign.right)),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Floating price tags (onboarding page 3).
class PriceArt extends StatefulWidget {
  const PriceArt({super.key});
  @override
  State<PriceArt> createState() => _PriceArtState();
}

class _PriceArtState extends State<PriceArt> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget tag(String grade, String price, Color color) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(16), boxShadow: [
            BoxShadow(color: C.ink.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 8)),
          ]),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Text(grade, style: T.body(14, color: C.slate, w: FontWeight.w600)),
            const SizedBox(width: 14),
            Text(price, style: T.display(18)),
          ]),
        );
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        double bob(double phase) => math.sin((_c.value + phase) * 2 * math.pi) * 6;
        return SizedBox(
          width: 300,
          height: 230,
          child: Stack(children: [
            Positioned(left: 0, top: 10 + bob(0), child: tag('Ungraded', '\$42', C.mute)),
            Positioned(right: 0, top: 85 + bob(0.33), child: tag('PSA 9', '\$180', C.blue)),
            Positioned(left: 24, top: 160 + bob(0.66), child: tag('PSA 10', '\$640', C.green)),
          ]),
        );
      },
    );
  }
}
