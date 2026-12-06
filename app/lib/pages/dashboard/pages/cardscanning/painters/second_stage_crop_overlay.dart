import 'package:flutter/material.dart';

import 'guide_boxes_painter.dart';

/// Phase 2 — draggable outer (purple) + inner (green) guide rectangles
/// rendered on top of the cropped card preview.
class SecondStageCropOverlay extends StatelessWidget {
  final Rect imageBounds;
  final Size coordinateSize;
  final Rect outerGuideRect;
  final Rect innerGuideRect;
  final ValueChanged<Rect> onOuterChanged;
  final ValueChanged<Rect> onInnerChanged;

  const SecondStageCropOverlay({
    super.key,
    required this.imageBounds,
    required this.coordinateSize,
    required this.outerGuideRect,
    required this.innerGuideRect,
    required this.onOuterChanged,
    required this.onInnerChanged,
  });

  Offset _toDisplay(Offset point) {
    final sx = imageBounds.width / coordinateSize.width;
    final sy = imageBounds.height / coordinateSize.height;
    return Offset(
      imageBounds.left + point.dx * sx,
      imageBounds.top + point.dy * sy,
    );
  }

  double _dx(double delta) => delta * coordinateSize.width / imageBounds.width;

  double _dy(double delta) =>
      delta * coordinateSize.height / imageBounds.height;

  static const double _minGap = 12.0;
  static const double _innerInset = 20.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: GuideBoxesPainter(
              coordinateSize: coordinateSize,
              outerGuideRect: outerGuideRect,
              innerGuideRect: innerGuideRect,
            ),
          ),
        ),
        _corner(
          _toDisplay(Offset(outerGuideRect.left, outerGuideRect.top)),
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                (outerGuideRect.left + _dx(d.delta.dx)).clamp(
                  0,
                  outerGuideRect.right - _minGap,
                ),
                (outerGuideRect.top + _dy(d.delta.dy)).clamp(
                  0,
                  outerGuideRect.bottom - _minGap,
                ),
                outerGuideRect.right,
                outerGuideRect.bottom,
              ),
            );
          },
        ),
        _corner(
          _toDisplay(Offset(outerGuideRect.right, outerGuideRect.top)),
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                outerGuideRect.left,
                (outerGuideRect.top + _dy(d.delta.dy)).clamp(
                  0,
                  outerGuideRect.bottom - _minGap,
                ),
                (outerGuideRect.right + _dx(d.delta.dx)).clamp(
                  outerGuideRect.left + _minGap,
                  coordinateSize.width,
                ),
                outerGuideRect.bottom,
              ),
            );
          },
        ),
        _corner(
          _toDisplay(Offset(outerGuideRect.right, outerGuideRect.bottom)),
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                outerGuideRect.left,
                outerGuideRect.top,
                (outerGuideRect.right + _dx(d.delta.dx)).clamp(
                  outerGuideRect.left + _minGap,
                  coordinateSize.width,
                ),
                (outerGuideRect.bottom + _dy(d.delta.dy)).clamp(
                  outerGuideRect.top + _minGap,
                  coordinateSize.height,
                ),
              ),
            );
          },
        ),
        _corner(
          _toDisplay(Offset(outerGuideRect.left, outerGuideRect.bottom)),
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                (outerGuideRect.left + _dx(d.delta.dx)).clamp(
                  0,
                  outerGuideRect.right - _minGap,
                ),
                outerGuideRect.top,
                outerGuideRect.right,
                (outerGuideRect.bottom + _dy(d.delta.dy)).clamp(
                  outerGuideRect.top + _minGap,
                  coordinateSize.height,
                ),
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              (outerGuideRect.left + outerGuideRect.right) / 2,
              outerGuideRect.top,
            ),
          ),
          Icons.keyboard_arrow_up,
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                outerGuideRect.left,
                (outerGuideRect.top + _dy(d.delta.dy)).clamp(
                  0,
                  outerGuideRect.bottom - _minGap - _innerInset * 2,
                ),
                outerGuideRect.right,
                outerGuideRect.bottom,
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              (outerGuideRect.left + outerGuideRect.right) / 2,
              outerGuideRect.bottom,
            ),
          ),
          Icons.keyboard_arrow_down,
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                outerGuideRect.left,
                outerGuideRect.top,
                outerGuideRect.right,
                (outerGuideRect.bottom + _dy(d.delta.dy)).clamp(
                  outerGuideRect.top + _minGap + _innerInset * 2,
                  coordinateSize.height,
                ),
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              outerGuideRect.left,
              (outerGuideRect.top + outerGuideRect.bottom) / 2,
            ),
          ),
          Icons.keyboard_arrow_left,
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                (outerGuideRect.left + _dx(d.delta.dx)).clamp(
                  0,
                  outerGuideRect.right - _minGap - _innerInset * 2,
                ),
                outerGuideRect.top,
                outerGuideRect.right,
                outerGuideRect.bottom,
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              outerGuideRect.right,
              (outerGuideRect.top + outerGuideRect.bottom) / 2,
            ),
          ),
          Icons.keyboard_arrow_right,
          const Color(0xFF5B8CFF),
          (d) {
            onOuterChanged(
              Rect.fromLTRB(
                outerGuideRect.left,
                outerGuideRect.top,
                (outerGuideRect.right + _dx(d.delta.dx)).clamp(
                  outerGuideRect.left + _minGap + _innerInset * 2,
                  coordinateSize.width,
                ),
                outerGuideRect.bottom,
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              (innerGuideRect.left + innerGuideRect.right) / 2,
              innerGuideRect.top,
            ),
          ),
          Icons.keyboard_arrow_down,
          const Color(0xFF3DDC84),
          (d) {
            onInnerChanged(
              Rect.fromLTRB(
                innerGuideRect.left,
                (innerGuideRect.top + _dy(d.delta.dy)).clamp(
                  outerGuideRect.top + _minGap,
                  innerGuideRect.bottom - _minGap,
                ),
                innerGuideRect.right,
                innerGuideRect.bottom,
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              (innerGuideRect.left + innerGuideRect.right) / 2,
              innerGuideRect.bottom,
            ),
          ),
          Icons.keyboard_arrow_up,
          const Color(0xFF3DDC84),
          (d) {
            onInnerChanged(
              Rect.fromLTRB(
                innerGuideRect.left,
                innerGuideRect.top,
                innerGuideRect.right,
                (innerGuideRect.bottom + _dy(d.delta.dy)).clamp(
                  innerGuideRect.top + _minGap,
                  outerGuideRect.bottom - _minGap,
                ),
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              innerGuideRect.left,
              (innerGuideRect.top + innerGuideRect.bottom) / 2,
            ),
          ),
          Icons.keyboard_arrow_right,
          const Color(0xFF3DDC84),
          (d) {
            onInnerChanged(
              Rect.fromLTRB(
                (innerGuideRect.left + _dx(d.delta.dx)).clamp(
                  outerGuideRect.left + _minGap,
                  innerGuideRect.right - _minGap,
                ),
                innerGuideRect.top,
                innerGuideRect.right,
                innerGuideRect.bottom,
              ),
            );
          },
        ),
        _handle(
          _toDisplay(
            Offset(
              innerGuideRect.right,
              (innerGuideRect.top + innerGuideRect.bottom) / 2,
            ),
          ),
          Icons.keyboard_arrow_left,
          const Color(0xFF3DDC84),
          (d) {
            onInnerChanged(
              Rect.fromLTRB(
                innerGuideRect.left,
                innerGuideRect.top,
                (innerGuideRect.right + _dx(d.delta.dx)).clamp(
                  innerGuideRect.left + _minGap,
                  outerGuideRect.right - _minGap,
                ),
                innerGuideRect.bottom,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _handle(
    Offset pt,
    IconData icon,
    Color color,
    GestureDragUpdateCallback onDrag,
  ) {
    const sz = 32.0;
    return Positioned(
      left: pt.dx - sz / 2,
      top: pt.dy - sz / 2,
      child: GestureDetector(
        onPanUpdate: onDrag,
        child: Container(
          width: sz,
          height: sz,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }

  Widget _corner(Offset pt, Color color, GestureDragUpdateCallback onDrag) {
    const sz = 10.0;
    return Positioned(
      left: pt.dx - sz / 2,
      top: pt.dy - sz / 2,
      child: GestureDetector(
        onPanUpdate: onDrag,
        child: Container(
          width: sz,
          height: sz,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
