import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../apiservice/api_service.dart';
import '../apptheme/app_colors.dart';

/// Dark summary card at the top of Collection: card count, estimated PSA 10s,
/// estimated value and a grade-mix bar. Hidden if the server has no stats yet.
class CcgCollectionStats extends StatefulWidget {
  const CcgCollectionStats({super.key});

  @override
  State<CcgCollectionStats> createState() => _CcgCollectionStatsState();
}

class _CcgCollectionStatsState extends State<CcgCollectionStats> {
  Map<String, dynamic>? data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ApiService.collectionStatsApi();
      if (!mounted) return;
      final body = r.body;
      if (r.status == true && body is Map) {
        setState(() => data = Map<String, dynamic>.from(body));
      }
    } catch (_) {}
  }

  int _n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d == null || _n(d['totalCards']) == 0) return const SizedBox.shrink();
    final mix = Map<String, dynamic>.from(d['gradeMix'] ?? {});
    final g10 = _n(mix['10']), g9 = _n(mix['9']), g8 = _n(mix['8']), g7 = _n(mix['7_or_less']);
    final total = (g10 + g9 + g8 + g7).clamp(1, 1 << 30);
    final value = (d['estimatedValue'] is num) ? (d['estimatedValue'] as num).toDouble() : 0.0;
    const label = TextStyle(fontFamily: 'IBMPlexSans', fontSize: 13, color: Color(0xFFB9C2D0));
    Widget stat(String big, String small, {Color color = Colors.white}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(big, style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 24.sp, fontWeight: FontWeight.w700, color: color)),
              Text(small, style: label),
            ],
          ),
        );
    Widget seg(int n, Color c) => n == 0
        ? const SizedBox.shrink()
        : Expanded(flex: n, child: Container(height: 8, margin: const EdgeInsets.only(right: 2), color: c));
    Widget key(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(t, style: label.copyWith(fontSize: 12)),
        ]);
    return Container(
      margin: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(20.r)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            stat('${_n(d['totalCards'])}', 'Cards'),
            stat('$g10', 'Est. PSA 10'),
            stat('\$${value.toStringAsFixed(0)}', 'Est. value', color: AppColors.amber),
          ]),
          SizedBox(height: 14.h),
          Semantics(
            label: 'Grade mix: $g10 at 10, $g9 at 9, $g8 at 8, $g7 at 7 or below',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Row(children: [
                seg(g10, const Color(0xFF5EE0AE)),
                seg(g9, const Color(0xFF8EAEFF)),
                seg(g8, const Color(0xFFFFC46B)),
                seg(g7, const Color(0xFFFF9B85)),
                if (g10 + g9 + g8 + g7 == 0) Expanded(child: Container(height: 8, color: Colors.white24)),
              ]),
            ),
          ),
          SizedBox(height: 8.h),
          Wrap(spacing: 14, children: [
            key(const Color(0xFF5EE0AE), '10 · $g10'),
            key(const Color(0xFF8EAEFF), '9 · $g9'),
            key(const Color(0xFFFFC46B), '8 · $g8'),
            key(const Color(0xFFFF9B85), '≤7 · $g7'),
          ]),
          if (total == 0) const SizedBox.shrink(),
        ],
      ),
    );
  }
}
