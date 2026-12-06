import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide Store;

import '../core/purchases.dart';
import '../core/session.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'kit.dart';
import 'profile.dart' show openLegal;

Future<void> openPaywall() async {
  await Get.to(() => const Paywall(), fullscreenDialog: true, transition: Transition.downToUp);
  Store.i.ping();
}

class Paywall extends StatefulWidget {
  const Paywall({super.key});
  @override
  State<Paywall> createState() => _PaywallState();
}

class _PaywallState extends State<Paywall> {
  List<Package>? _plans;
  Package? _pick;
  bool _buying = false;

  @override
  void initState() {
    super.initState();
    Pro.plans().then((p) {
      if (!mounted) return;
      setState(() {
        _plans = p;
        _pick = p.isEmpty ? null : p.firstWhere((x) => x.packageType == PackageType.annual, orElse: () => p.first);
      });
    });
  }

  Future<void> _buy() async {
    if (_pick == null) return;
    setState(() => _buying = true);
    try {
      if (await Pro.buy(_pick!)) {
        if (!mounted) return;
        toast(context, 'Welcome to CCG Pro!');
        Get.back();
      }
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  Future<void> _restore() async {
    final ok = await Pro.restore();
    if (!mounted) return;
    toast(context, ok ? 'CCG Pro is active.' : 'No purchase found for this store account.');
    if (ok) Get.back();
  }

  String _period(Package p) => switch (p.packageType) {
        PackageType.annual => 'Yearly',
        PackageType.monthly => 'Monthly',
        PackageType.weekly => 'Weekly',
        PackageType.lifetime => 'Lifetime',
        _ => p.storeProduct.title.split('(').first.trim(),
      };

  String? _perMonth(Package p) {
    if (p.packageType != PackageType.annual) return null;
    final m = p.storeProduct.price / 12;
    return '${p.storeProduct.currencyCode} ${m.toStringAsFixed(2)} / month';
  }

  int? _saving() {
    final m = _plans?.where((p) => p.packageType == PackageType.monthly).firstOrNull;
    final y = _plans?.where((p) => p.packageType == PackageType.annual).firstOrNull;
    if (m == null || y == null || m.storeProduct.price <= 0) return null;
    final pct = (1 - y.storeProduct.price / (m.storeProduct.price * 12)) * 100;
    return pct >= 5 ? pct.round() : null;
  }

  String? _trial(Package p) {
    final intro = p.storeProduct.introductoryPrice;
    if (intro == null || intro.price > 0) return null;
    final n = intro.periodNumberOfUnits;
    final unit = switch (intro.periodUnit) {
      PeriodUnit.day => n == 1 ? 'day' : 'days',
      PeriodUnit.week => n == 1 ? 'week' : 'weeks',
      PeriodUnit.month => n == 1 ? 'month' : 'months',
      _ => 'days',
    };
    return '$n $unit free';
  }

  @override
  Widget build(BuildContext context) {
    final trialLeft = Session.isLoggedIn ? Session.trialDaysLeft : 0;
    return Scaffold(
      backgroundColor: C.white,
      appBar: AppBar(
        backgroundColor: C.white,
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Get.back()),
        actions: [TextButton(onPressed: _restore, child: Text('Restore', style: T.body(15, color: C.slate, w: FontWeight.w600)))],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 16), children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: C.blue, borderRadius: BorderRadius.circular(20)),
                child: const Icon(Icons.workspace_premium_rounded, color: C.white, size: 34),
              ),
              const SizedBox(height: 18),
              Text('Grade every card\nwith CCG Pro', style: T.display(32)),
              const SizedBox(height: 10),
              Text(
                trialLeft > 0 ? 'Your free trial ends in $trialLeft ${trialLeft == 1 ? 'day' : 'days'}. Keep unlimited scans after that.' : 'Unlimited scans, grades and price checks.',
                style: T.body(16, color: C.slate),
              ),
              const SizedBox(height: 22),
              for (final (icon, title, text) in const [
                (Icons.all_inclusive_rounded, 'Unlimited scans', 'Grade your whole collection, front and back.'),
                (Icons.analytics_outlined, 'Full grade breakdown', 'Centering, corners, edges, surface and likely PSA, BGS, CGC and SGC grades.'),
                (Icons.trending_up_rounded, 'Worth-grading check', 'See the price gap between raw and graded before you pay to submit.'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, color: C.blue),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: T.body(16, w: FontWeight.w700)),
                        Text(text, style: T.body(14, color: C.slate)),
                      ]),
                    ),
                  ]),
                ),
              const SizedBox(height: 8),
              if (_plans == null)
                const Skeleton(height: 84, radius: 18)
              else if (_plans!.isEmpty)
                Panel(child: Text("Plans couldn't load. Check your connection and Google Play sign-in, then try again.", style: T.body(14, color: C.slate)))
              else
                for (final p in _plans!) _planTile(p),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Column(children: [
              PrimaryButton(
                _pick != null && _trial(_pick!) != null ? 'Start ${_trial(_pick!)}' : 'Continue',
                busy: _buying,
                onTap: _pick == null ? null : _buy,
              ),
              const SizedBox(height: 10),
              Text('Renews automatically. Cancel anytime in Google Play.', style: T.body(12, color: C.mute), textAlign: TextAlign.center),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton(onPressed: () => openLegal('terms'), child: Text('Terms', style: T.body(12, color: C.slate))),
                Text('·', style: T.body(12, color: C.mute)),
                TextButton(onPressed: () => openLegal('privacy'), child: Text('Privacy', style: T.body(12, color: C.slate))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _planTile(Package p) {
    final on = _pick == p;
    final save = p.packageType == PackageType.annual ? _saving() : null;
    final trial = _trial(p);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => setState(() => _pick = p),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: on ? C.blueSoft : C.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on ? C.blue : C.line, width: on ? 2 : 1.2),
          ),
          child: Row(children: [
            Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: on ? C.blue : C.mute),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(_period(p), style: T.body(16, w: FontWeight.w700)),
                  if (save != null) ...[const SizedBox(width: 8), Pill('Save $save%', color: C.white, bg: C.green)],
                ]),
                if (_perMonth(p) != null || trial != null)
                  Text([if (trial != null) trial, if (_perMonth(p) != null) _perMonth(p)!].join(' · '), style: T.body(13, color: C.slate)),
              ]),
            ),
            Text(p.storeProduct.priceString, style: T.display(18)),
          ]),
        ),
      ),
    );
  }
}
