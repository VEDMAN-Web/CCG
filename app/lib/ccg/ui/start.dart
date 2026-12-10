import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/session.dart';
import '../core/theme.dart';
import 'art.dart';
import 'auth.dart';
import 'kit.dart';
import 'shell.dart';

/// First screen: onboarding the first time, then straight to the app.
class StartGate extends StatelessWidget {
  const StartGate({super.key});
  @override
  Widget build(BuildContext context) => Session.onboarded ? const Shell() : const Onboarding();
}

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final _page = PageController();
  int _i = 0;

  static const _slides = [
    ('Know the grade\nbefore you submit.', 'Scan your card and get an instant AI grade, in seconds.'),
    ('Centering, corners,\nedges and surface.', 'See exactly what helps or hurts your grade, front and back.'),
    ("See what it's\nreally worth.", 'Live market prices for raw and graded copies, so you know if grading pays.'),
  ];

  Future<void> _finish({required bool signIn}) async {
    await Session.setOnboarded();
    Get.offAll(() => const Shell(), transition: Transition.fadeIn);
    if (signIn) Get.to(() => const AuthScreen(), fullscreenDialog: true);
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _slides.length - 1;
    return Scaffold(
      backgroundColor: C.white,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
            child: Row(children: [
              Image.asset('assets/images/img_logo.png', height: 30),
              const SizedBox(width: 8),
              Text('CCG', style: T.display(18)),
              const Spacer(),
              Visibility(
                visible: !last,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: TextButton(
                  onPressed: () => _page.animateToPage(_slides.length - 1, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
                  child: Text('Skip', style: T.body(15, color: C.slate, w: FontWeight.w600)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _i = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(children: [
                  Expanded(
                    child: Center(
                      child: switch (i) {
                        0 => const ScanArt(width: 180),
                        1 => const SubgradeArt(),
                        _ => const PriceArt(),
                      },
                    ),
                  ),
                  Text(_slides[i].$1, style: T.display(32), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  Text(_slides[i].$2, style: T.body(16, color: C.slate), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _i ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(color: i == _i ? C.blue : C.line, borderRadius: BorderRadius.circular(9)),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: last
                  ? Column(key: const ValueKey('last'), children: [
                      PrimaryButton('Create free account', onTap: () => _finish(signIn: true)),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => _finish(signIn: false),
                        child: Text('Try ${Session.guestFreeScans} free scans first', style: T.body(15, color: C.blue, w: FontWeight.w600)),
                      ),
                    ])
                  : Column(key: const ValueKey('next'), children: [
                      PrimaryButton('Next', onTap: () => _page.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic)),
                      const SizedBox(height: 58),
                    ]),
            ),
          ),
        ]),
      ),
    );
  }
}
