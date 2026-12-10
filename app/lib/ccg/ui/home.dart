import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/models.dart';
import '../core/prices.dart';
import '../core/session.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'art.dart';
import 'auth.dart';
import 'card_detail.dart';
import 'grade_widgets.dart';
import 'kit.dart';
import 'paywall.dart';
import 'scan_flow.dart';
import 'shell.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  String get _hello {
    final h = DateTime.now().hour;
    final part = h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
    final name = Session.user?.name.split(' ').first ?? '';
    return name.isEmpty ? part : '$part, $name';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.i,
      builder: (context, _) => RefreshIndicator(
        onRefresh: Store.i.refresh,
        child: CustomScrollView(slivers: [
          SliverSafeArea(
            bottom: false,
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
              sliver: SliverList.list(children: [
                Row(children: [
                  Image.asset('assets/images/img_logo.png', height: 34),
                  const Spacer(),
                  _PlanChip(),
                ]),
                const SizedBox(height: 22),
                Text(_hello, style: T.body(15, color: C.slate)),
                const SizedBox(height: 4),
                Text('Know the grade\nbefore you submit.', style: T.display(30)),
                const SizedBox(height: 20),
                Appear(child: _ScanHero(onTap: () => startScan(context))),
                const SizedBox(height: 16),
                if (Session.isLoggedIn) ...[
                  Appear(index: 1, child: _Stats()),
                  const SizedBox(height: 26),
                  _Recent(),
                ] else
                  Appear(index: 1, child: _GuestCard()),
                const SizedBox(height: 26),
                const SectionTitle('Get a better grade estimate'),
                Appear(index: 3, child: _Tips()),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PlanChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (Session.isPro) return const Pill('PRO', icon: Icons.workspace_premium_rounded, color: C.white, bg: C.blue);
    if (!Session.isLoggedIn) {
      return GestureDetector(
        onTap: () => askToSignIn(),
        child: Pill('${Session.guestScansLeft} free scans left', icon: Icons.bolt_rounded),
      );
    }
    final d = Session.trialDaysLeft;
    return GestureDetector(
      onTap: openPaywall,
      child: d > 0
          ? Pill('Free trial · $d ${d == 1 ? 'day' : 'days'} left', icon: Icons.timer_outlined)
          : const Pill('Go Pro', icon: Icons.workspace_premium_rounded, color: C.white, bg: C.blue),
    );
  }
}

class _ScanHero extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanHero({required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF2A66FF), Color(0xFF1240C9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 8, 20),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Grade a card', style: T.display(24, color: C.white)),
                    const SizedBox(height: 6),
                    Text('Front and back in under a minute.', style: T.body(14, color: C.white.withValues(alpha: 0.85))),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(14)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.photo_camera_rounded, color: C.blue, size: 18),
                        const SizedBox(width: 8),
                        Text('Start scan', style: T.body(15, color: C.blue, w: FontWeight.w700)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(width: 120, height: 150, child: FittedBox(child: _WhiteScanArt())),
              ]),
            ),
          ),
        ),
      );
}

class _WhiteScanArt extends StatelessWidget {
  const _WhiteScanArt();
  @override
  Widget build(BuildContext context) => const ScanArt(width: 120, accent: C.white);
}

class _Stats extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    if (s.loading && !s.loaded) return const Skeleton(height: 92, radius: 20);
    Widget stat(String value, String label) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: T.display(24)),
            const SizedBox(height: 2),
            Text(label, style: T.body(13, color: C.slate)),
          ]),
        );
    return Panel(
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        stat('${s.cards.length}', s.cards.length == 1 ? 'card graded' : 'cards graded'),
        stat(fmtGrade(s.averageGrade == null ? null : (s.averageGrade! * 2).round() / 2), 'average grade'),
        stat(s.estimatedValue > 0 ? Prices.money(s.estimatedValue) : '–', 'est. value'),
      ]),
    );
  }
}

class _Recent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cards = Store.i.cards.take(8).toList();
    if (cards.isEmpty) {
      return Panel(
        child: Row(children: [
          const Icon(Icons.collections_bookmark_outlined, color: C.blue),
          const SizedBox(width: 12),
          Expanded(child: Text('Cards you save show up here.', style: T.body(15, color: C.slate))),
        ]),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('Recent scans', trailing: TextButton(onPressed: () => Shell.tab.value = 1, child: Text('See all', style: T.body(14, color: C.blue, w: FontWeight.w600)))),
      SizedBox(
        height: 214,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: cards.length,
          clipBehavior: Clip.none,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) => _MiniCard(card: cards[i]),
        ),
      ),
    ]);
  }
}

class _MiniCard extends StatelessWidget {
  final CardItem card;
  const _MiniCard({required this.card});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => Get.to(() => CardDetail(card: card)),
        child: SizedBox(
          width: 126,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              SizedBox(height: 168, width: 126, child: CardImage(url: card.frontUrl, radius: 14)),
              Positioned(right: 6, top: 6, child: GradeBadge(card.grade, size: 36)),
            ]),
            const SizedBox(height: 8),
            Text(card.displayName, style: T.body(13, w: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
      );
}

class _GuestCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Panel(
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.cloud_done_outlined, color: C.blue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Save your grades', style: T.body(16, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Free account + 7 days of unlimited scans.', style: T.body(14, color: C.slate)),
            ]),
          ),
          TextButton(onPressed: () => askToSignIn(), child: Text('Sign in', style: T.body(15, color: C.blue, w: FontWeight.w700))),
        ]),
      );
}

class _Tips extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const tips = [
      (Icons.crop_free_rounded, 'Fill the frame', 'All four edges inside the guide.'),
      (Icons.straighten_rounded, 'Hold it level', 'Shoot when both bubbles are green.'),
      (Icons.wb_sunny_outlined, 'No glare', 'Even light, out of the sleeve.'),
    ];
    return SizedBox(
      height: 128,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: tips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => SizedBox(
          width: 190,
          child: Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(tips[i].$1, color: C.blue),
              const Spacer(),
              Text(tips[i].$2, style: T.body(15, w: FontWeight.w700)),
              Text(tips[i].$3, style: T.body(13, color: C.slate)),
            ]),
          ),
        ),
      ),
    );
  }
}
