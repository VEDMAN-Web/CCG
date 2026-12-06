import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/prices.dart';
import '../core/theme.dart';
import 'kit.dart';

String fmtGrade(double? g) => g == null ? '–' : (g == g.roundToDouble() ? g.toStringAsFixed(0) : g.toStringAsFixed(1));

String gradeWords(double? g) {
  if (g == null) return 'Not graded';
  if (g >= 10) return 'Gem Mint';
  if (g >= 9) return 'Mint';
  if (g >= 8) return 'Near Mint–Mint';
  if (g >= 7) return 'Near Mint';
  if (g >= 6) return 'Excellent–Mint';
  if (g >= 5) return 'Excellent';
  return 'Played';
}

/// Big headline: AI grade with a one-line verdict.
class GradeHero extends StatelessWidget {
  final double? grade;
  final String? condition;
  final bool frontOnly;
  const GradeHero({super.key, required this.grade, this.condition, this.frontOnly = false});

  String get _verdict {
    final g = grade ?? 0;
    if (g >= 9.5) return 'Gem mint candidate. Worth submitting.';
    if (g >= 8.5) return 'Strong card. A 9 is realistic.';
    if (g >= 7) return 'Solid condition with a few flaws.';
    return 'Visible wear. Grading may not pay off.';
  }

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(20),
        child: Row(children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            builder: (_, s, c) => Transform.scale(scale: s, child: c),
            child: GradeBadge(grade, size: 84),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('CCG GRADE', style: T.label()),
              const SizedBox(height: 4),
              Text(condition?.isNotEmpty == true ? _title(condition!) : gradeWords(grade), style: T.display(22)),
              const SizedBox(height: 6),
              Text(_verdict, style: T.body(14, color: C.slate)),
              if (frontOnly) ...[
                const SizedBox(height: 8),
                const Pill('Front only', color: C.amber, bg: C.amberSoft, icon: Icons.info_outline_rounded),
              ],
            ]),
          ),
        ]),
      );

  static String _title(String s) => s.split(RegExp(r'[\s_]+')).map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
}

/// Likely grade at PSA, BGS, CGC and SGC.
class CompanyGrades extends StatelessWidget {
  final Estimates estimates;
  const CompanyGrades(this.estimates, {super.key});

  @override
  Widget build(BuildContext context) {
    final entries = estimates.byCompany.entries.where((e) => e.key != 'TAG').toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('Likely grade by company', trailing: Tooltip(
        message: 'Estimate from centering limits and the AI condition grade. Not an official grade.',
        triggerMode: TooltipTriggerMode.tap,
        child: const Icon(Icons.info_outline_rounded, size: 20, color: C.mute),
      )),
      Row(children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Builder(builder: (_) {
              final g = Estimates.number(entries[i].value);
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: g == null ? C.canvas : C.gradeSoft(g),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(children: [
                  Text(entries[i].key, style: T.label(color: C.slate)),
                  const SizedBox(height: 4),
                  Text(fmtGrade(g), style: T.display(24, color: g == null ? C.mute : C.grade(g))),
                ]),
              );
            }),
          ),
        ],
      ]),
    ]);
  }
}

/// Centering / corners / edges / surface bars, with a front-back switch.
class SubGrades extends StatefulWidget {
  final SideGrade front;
  final SideGrade back;
  const SubGrades({super.key, required this.front, required this.back});
  @override
  State<SubGrades> createState() => _SubGradesState();
}

class _SubGradesState extends State<SubGrades> {
  bool _back = false;

  @override
  Widget build(BuildContext context) {
    final s = _back ? widget.back : widget.front;
    final rows = [('Centering', s.centering), ('Corners', s.corners), ('Edges', s.edges), ('Surface', s.surface)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('Condition', trailing: widget.back.isEmpty ? null : _SideSwitch(back: _back, onChanged: (v) => setState(() => _back = v))),
      Panel(
        child: Column(children: [
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                SizedBox(width: 90, child: Text(label, style: T.body(15, color: C.slate, w: FontWeight.w500))),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('$label$_back'),
                    tween: Tween(begin: 0, end: ((value ?? 0) / 10).clamp(0, 1)),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: LinearProgressIndicator(
                        value: v,
                        minHeight: 10,
                        backgroundColor: C.canvas,
                        valueColor: AlwaysStoppedAnimation(value == null ? C.line : C.grade(value)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(width: 34, child: Text(fmtGrade(value), style: T.mono(15), textAlign: TextAlign.right)),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _SideSwitch extends StatelessWidget {
  final bool back;
  final ValueChanged<bool> onChanged;
  const _SideSwitch({required this.back, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    Widget seg(String t, bool on, VoidCallback tap) => GestureDetector(
          onTap: tap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: on ? C.white : Colors.transparent, borderRadius: BorderRadius.circular(9), boxShadow: on ? [BoxShadow(color: C.ink.withValues(alpha: 0.08), blurRadius: 6)] : null),
            child: Text(t, style: T.body(13, color: on ? C.ink : C.slate, w: FontWeight.w600)),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: C.line.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(11)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('Front', !back, () => onChanged(false)),
        seg('Back', back, () => onChanged(true)),
      ]),
    );
  }
}

/// Left/right and top/bottom splits for each side.
class CenteringPanel extends StatelessWidget {
  final SideGrade front;
  final SideGrade back;
  const CenteringPanel({super.key, required this.front, required this.back});

  @override
  Widget build(BuildContext context) {
    Widget split(String label, CenterSplit? s) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(label, style: T.body(14, color: C.slate, w: FontWeight.w500)),
              const Spacer(),
              Text(s?.label ?? '–', style: T.mono(15)),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 8,
                child: s == null
                    ? Container(color: C.canvas)
                    : Row(children: [
                        Expanded(flex: (s.a * 10).round(), child: Container(color: C.blue)),
                        Container(width: 2, color: C.white),
                        Expanded(flex: (s.b * 10).round(), child: Container(color: C.blue.withValues(alpha: 0.35))),
                      ]),
              ),
            ),
          ]),
        );

    Widget side(String title, SideGrade g) => Expanded(
          child: Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: T.body(15, w: FontWeight.w700)),
              split('Left / Right', g.leftRight),
              split('Top / Bottom', g.topBottom),
            ]),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionTitle('Centering'),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        side('Front', front),
        if (!back.isEmpty) ...[const SizedBox(width: 12), side('Back', back)],
      ]),
      const SizedBox(height: 8),
      Text('Perfect is 50/50. PSA 10 needs 55/45 or better on the front.', style: T.body(13, color: C.mute)),
    ]);
  }
}

/// Market prices with the value at this card's likely grade.
class PricePanel extends StatelessWidget {
  final PriceInfo? price;
  final double? likelyGrade;
  final VoidCallback onFind;
  const PricePanel({super.key, required this.price, required this.likelyGrade, required this.onFind});

  @override
  Widget build(BuildContext context) {
    final p = price;
    if (p == null) {
      return Panel(
        onTap: onFind,
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.sell_rounded, color: C.blue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('What is it worth?', style: T.body(16, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Find this card to see raw and graded prices.', style: T.body(14, color: C.slate)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: C.mute),
        ]),
      );
    }
    final atGrade = p.forGrade(likelyGrade);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('Value', trailing: TextButton(onPressed: onFind, child: Text('Change card', style: T.body(14, color: C.blue, w: FontWeight.w600)))),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, style: T.body(16, w: FontWeight.w700)),
          Text(p.set, style: T.body(13, color: C.slate)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _bigPrice('Raw today', Prices.money(p.ungraded), C.ink)),
            Expanded(child: _bigPrice('At grade ${fmtGrade(likelyGrade)}', Prices.money(atGrade), C.blue)),
          ]),
          const SizedBox(height: 14),
          const Divider(color: C.line, height: 1),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in p.prices.entries)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: C.canvas, borderRadius: BorderRadius.circular(10)),
                child: Text('${e.key}  ${Prices.money(e.value)}', style: T.body(13, w: FontWeight.w600)),
              ),
          ]),
          const SizedBox(height: 10),
          Text('Prices from PriceCharting, in US dollars.', style: T.body(12, color: C.mute)),
        ]),
      ),
    ]);
  }

  Widget _bigPrice(String label, String value, Color color) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: T.body(13, color: C.slate)),
        const SizedBox(height: 2),
        Text(value, style: T.display(26, color: color)),
      ]);
}
