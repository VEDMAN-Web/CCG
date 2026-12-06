import 'package:flutter/material.dart';

import 'api_card_detection.dart';

/// Frozen geometry of the outer/inner guide rects used to paint the card
/// centering overlay on the captured image.
class CardOverlaySnapshot {
  static const double guideInnerInset = 20.0;

  final Size coordinateSize;
  final Rect outerGuideRect;
  final Rect innerGuideRect;

  const CardOverlaySnapshot({
    required this.coordinateSize,
    required this.outerGuideRect,
    required this.innerGuideRect,
  });

  CardOverlaySnapshot forResultDisplay() => this;

  static Rect innerRectFromOuter(
    Rect outer,
    Size bounds, {
    double inset = guideInnerInset,
    double insetScaleX = 1.0,
    double insetScaleY = 1.0,
  }) {
    final dx = inset * insetScaleX;
    final dy = inset * insetScaleY;
    var left = outer.left + dx;
    var top = outer.top + dy;
    var right = outer.right - dx;
    var bottom = outer.bottom - dy;

    if (right - left < 12 || bottom - top < 12) {
      final fb = inset.clamp(0.0, outer.shortestSide / 4);
      left = outer.left + fb;
      top = outer.top + fb;
      right = outer.right - fb;
      bottom = outer.bottom - fb;
    }

    return Rect.fromLTRB(
      left.clamp(outer.left, bounds.width),
      top.clamp(outer.top, bounds.height),
      right.clamp(outer.left, bounds.width),
      bottom.clamp(outer.top, bounds.height),
    );
  }

  factory CardOverlaySnapshot.fromApi(
    ApiCardDetection detection,
    Size imageSize,
  ) {
    final outer =
        detection.outerBox ??
        Rect.fromLTWH(0, 0, imageSize.width, imageSize.height);
    return CardOverlaySnapshot(
      coordinateSize: imageSize,
      outerGuideRect: outer,
      innerGuideRect: innerRectFromOuter(outer, imageSize),
    );
  }
}
