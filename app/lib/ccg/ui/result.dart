import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'auth.dart';
import 'card_detail.dart';
import 'grade_widgets.dart';
import 'kit.dart';
import 'prices.dart';
import 'scan_flow.dart';

/// Shown right after grading. Lets the person name, price and save the card.
class ResultScreen extends StatefulWidget {
  final File front;
  final File? back;
  final SideGrade frontGrade;
  final SideGrade backGrade;
  final Estimates estimates;
  const ResultScreen({super.key, required this.front, this.back, required this.frontGrade, required this.backGrade, required this.estimates});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  PriceInfo? _price;
  final _name = TextEditingController();
  bool _saving = false;
  bool _saved = false;

  double? get _grade {
    final a = widget.frontGrade.overall;
    final b = widget.backGrade.overall;
    if (a == null) return b;
    if (b == null) return a;
    // Graders weigh the front far more; the back can only pull it down a little.
    return ((a * 0.8 + b * 0.2) * 2).round() / 2;
  }

  double? get _likely => Estimates.number(widget.estimates.byCompany['PSA']) ?? _grade;

  Future<void> _find() async {
    final p = await pickCard(context, query: _name.text);
    if (p == null) return;
    setState(() {
      _price = p;
      if (_name.text.trim().isEmpty) _name.text = p.name;
    });
  }

  Future<void> _save() async {
    if (!Session.isLoggedIn) {
      final ok = await askToSignIn(reason: 'Sign in to save\nthis card.');
      if (!ok) return;
      Store.i.refresh();
    }
    setState(() => _saving = true);
    try {
      final card = await Api.saveCard(
        front: widget.front,
        back: widget.back,
        name: _name.text.trim().isEmpty ? (_price?.name ?? '') : _name.text.trim(),
        frontGrade: _withGrade(widget.frontGrade),
        backGrade: widget.backGrade,
        estimates: widget.estimates,
        price: _price,
      );
      Store.i.upsert(card);
      _saved = true;
      if (!mounted) return;
      toast(context, 'Saved to your collection');
      Get.off(() => CardDetail(card: card), transition: Transition.fadeIn);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Stores the combined grade as the card's headline grade.
  SideGrade _withGrade(SideGrade f) => SideGrade(
        leftRight: f.leftRight,
        topBottom: f.topBottom,
        centering: f.centering,
        corners: f.corners,
        edges: f.edges,
        surface: f.surface,
        overall: _grade,
        condition: f.condition,
        side: f.side,
        category: f.category,
      );

  Future<bool> _confirmLeave() async {
    if (_saved) return true;
    return confirm(context, title: 'Leave without saving?', message: 'This grade will be lost.', action: 'Leave', danger: true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave()) Get.back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () async {
            if (await _confirmLeave()) Get.back();
          }),
          title: Text('Your grade', style: T.display(20)),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Appear(index: 0, child: _images()),
            const SizedBox(height: 16),
            Appear(index: 1, child: GradeHero(grade: _grade, frontOnly: widget.backGrade.isEmpty)),
            const SizedBox(height: 24),
            Appear(index: 2, child: CompanyGrades(widget.estimates)),
            const SizedBox(height: 24),
            Appear(index: 3, child: SubGrades(front: widget.frontGrade, back: widget.backGrade)),
            const SizedBox(height: 24),
            Appear(index: 4, child: CenteringPanel(front: widget.frontGrade, back: widget.backGrade)),
            const SizedBox(height: 24),
            Appear(index: 5, child: PricePanel(price: _price, likelyGrade: _likely, onFind: _find)),
            const SizedBox(height: 24),
            Text('Card name', style: T.body(14, color: C.slate, w: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'e.g. Charizard Base Set')),
            const SizedBox(height: 10),
            Text('AI estimate. Real grades from PSA, BGS, CGC or SGC can differ.', style: T.body(12, color: C.mute)),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: const BoxDecoration(color: C.white, border: Border(top: BorderSide(color: C.line))),
            child: Row(children: [
              SizedBox(
                width: 56,
                height: 56,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: const BorderSide(color: C.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: () async {
                    if (await _confirmLeave()) {
                      Get.back();
                      startScan(Get.context!);
                    }
                  },
                  child: const Icon(Icons.refresh_rounded, color: C.ink),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(Session.isLoggedIn ? 'Save to collection' : 'Sign in to save', icon: Icons.bookmark_add_rounded, busy: _saving, onTap: _save),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _images() => SizedBox(
        height: 210,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _photo(widget.front, 'Front'),
          if (widget.back != null) ...[const SizedBox(width: 14), _photo(widget.back!, 'Back')],
        ]),
      );

  Widget _photo(File f, String label) => GestureDetector(
        onTap: () => Get.to(() => ZoomImage(file: f), fullscreenDialog: true),
        child: Column(children: [
          Expanded(child: AspectRatio(aspectRatio: 0.72, child: CardImage(file: f, radius: 14))),
          const SizedBox(height: 6),
          Text(label, style: T.body(12, color: C.slate, w: FontWeight.w600)),
        ]),
      );
}
