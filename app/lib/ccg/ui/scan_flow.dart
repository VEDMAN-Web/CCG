import 'dart:io';

import 'package:card_centering/pages/dashboard/pages/cardscanning/card_scanner_page.dart';
import 'package:card_centering/pages/dashboard/pages/cardscanning/handlers/perspective_capture_pipeline.dart';
import 'package:card_centering/pages/dashboard/pages/cardscanning/models/card_scan_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../core/api.dart';
import '../core/grading.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import 'auth.dart';
import 'kit.dart';
import 'paywall.dart';
import 'result.dart';

/// Entry point for every "scan a card" button.
Future<void> startScan(BuildContext context) async {
  if (!Session.canScan) {
    if (!Session.isLoggedIn) {
      final ok = await askToSignIn(reason: "You've used your\n${Session.guestFreeScans} free scans.");
      if (!ok || !Session.canScan) {
        if (ok && context.mounted) await openPaywall();
        return;
      }
    } else {
      await openPaywall();
      if (!Session.canScan) return;
    }
  }
  if (!Session.scanTipsSeen && context.mounted) {
    await showScanTips(context);
    await Session.setScanTipsSeen();
  }
  final front = await captureSide(isFront: true);
  if (front == null) return;
  Get.to(() => ScanSession(front: front), transition: Transition.rightToLeft);
}

/// Opens the camera and returns a photo of one side, cropped to the card when possible.
Future<File?> captureSide({required bool isFront}) async {
  final scan = await Get.to<CardScanResult?>(() => const CardScannerPage(), fullscreenDialog: true, transition: Transition.downToUp);
  if (scan == null || scan.imagePath.isEmpty) return null;
  final photo = File(scan.imagePath);
  try {
    final auto = await PerspectiveCapturePipeline.autoWarpIfDetected(
      imageFile: photo,
      cardOuterRect: scan.cardOuterRect,
      hintImageSize: scan.imageSize,
      detectedStreamRect: scan.detectedStreamRect,
      streamSize: scan.streamSize,
    );
    return auto?.warpedFile ?? photo;
  } catch (_) {
    return photo; // the grader finds the card on the full photo too
  }
}

Future<void> showScanTips(BuildContext context) => showSheet(
      context,
      title: 'For the most accurate grade',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (icon, title, text) in const [
          (Icons.crop_free_rounded, 'Fill the frame', 'Lay the card flat on a plain, dark surface and keep all four edges inside the guide.'),
          (Icons.straighten_rounded, 'Hold the phone level', 'Wait until both level bubbles turn green, then take the photo.'),
          (Icons.wb_sunny_outlined, 'Even light, no glare', 'Avoid shadows and reflections. Take the card out of its sleeve if you can.'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: C.blue),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: T.body(16, w: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(text, style: T.body(14, color: C.slate)),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 8),
        PrimaryButton('Got it', onTap: () => Navigator.pop(context)),
      ]),
    );

/// Front is captured. Grades it in the background while asking for the back.
class ScanSession extends StatefulWidget {
  final File front;
  const ScanSession({super.key, required this.front});
  @override
  State<ScanSession> createState() => _ScanSessionState();
}

enum _Stage { askBack, grading, failed }

class _ScanSessionState extends State<ScanSession> {
  late Future<SideGrade> _frontJob = Grader.gradeSide(widget.front);
  Future<SideGrade>? _backJob;
  File? _back;
  _Stage _stage = _Stage.askBack;
  String _error = '';
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _frontJob.ignore(); // errors are read when we wait on it
  }

  Future<void> _scanBack() async {
    final back = await captureSide(isFront: false);
    if (back == null) return;
    setState(() {
      _back = back;
      _backJob = Grader.gradeSide(back)..ignore();
    });
    _finish();
  }

  Future<void> _finish() async {
    setState(() {
      _stage = _Stage.grading;
      _step = 0;
    });
    _tickSteps();
    try {
      final front = await _frontJob;
      SideGrade back = const SideGrade();
      if (_backJob != null) {
        try {
          back = await _backJob!;
        } catch (_) {
          back = const SideGrade(); // a failed back doesn't block the result
        }
      }
      if (!Session.isLoggedIn) await Session.countGuestScan();
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      Get.off(
        () => ResultScreen(front: widget.front, back: _back, frontGrade: front, backGrade: back, estimates: Grader.estimate(front, back)),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 400),
      );
    } on ApiError catch (e) {
      setState(() {
        _stage = _Stage.failed;
        _error = e.message;
      });
    } catch (_) {
      setState(() {
        _stage = _Stage.failed;
        _error = 'Grading failed. Please try again.';
      });
    }
  }

  Future<void> _tickSteps() async {
    for (var i = 1; i < 4 && mounted && _stage == _Stage.grading; i++) {
      await Future.delayed(const Duration(milliseconds: 1400));
      if (mounted && _stage == _Stage.grading) setState(() => _step = i);
    }
  }

  Future<void> _retakeFront() async {
    final f = await captureSide(isFront: true);
    if (f == null) return;
    Get.off(() => ScanSession(front: f), transition: Transition.fadeIn);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.white,
      appBar: AppBar(
        backgroundColor: C.white,
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Get.back()),
        title: Text(_stage == _Stage.askBack ? 'Step 2 of 2' : 'Grading', style: T.body(16, w: FontWeight.w600)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: switch (_stage) {
            _Stage.askBack => _askBack(),
            _Stage.grading => _grading(),
            _Stage.failed => _failed(),
          },
        ),
      ),
    );
  }

  Widget _thumbs() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _Thumb(file: widget.front, label: 'Front', done: true),
        const SizedBox(width: 16),
        _Thumb(file: _back, label: 'Back', done: _back != null),
      ]);

  Widget _askBack() => Padding(
        key: const ValueKey('ask'),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Column(children: [
          const SizedBox(height: 12),
          _thumbs(),
          const Spacer(),
          const Icon(Icons.flip_rounded, color: C.blue, size: 40),
          const SizedBox(height: 14),
          Text('Now flip the card', style: T.display(28), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(
            'Grading companies check the back too. Scan it for a full, accurate grade. We are already grading the front.',
            style: T.body(15, color: C.slate),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          PrimaryButton('Scan the back', icon: Icons.photo_camera_rounded, onTap: _scanBack),
          const SizedBox(height: 10),
          TextButton(onPressed: _finish, child: Text('Skip, grade the front only', style: T.body(15, color: C.slate, w: FontWeight.w600))),
        ]),
      );

  Widget _grading() {
    const steps = ['Finding the card edges', 'Measuring centering', 'Checking corners and edges', 'Inspecting the surface'];
    return Padding(
      key: const ValueKey('grading'),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(children: [
        const SizedBox(height: 12),
        _thumbs(),
        const SizedBox(height: 40),
        const SizedBox(width: 56, height: 56, child: CircularProgressIndicator(strokeWidth: 4, color: C.blue, backgroundColor: C.blueSoft)),
        const SizedBox(height: 22),
        Text('Grading your card', style: T.display(24)),
        const SizedBox(height: 6),
        Text('This takes about 10 seconds.', style: T.body(15, color: C.slate)),
        const SizedBox(height: 28),
        for (var i = 0; i < steps.length; i++)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: i <= _step ? 1 : 0.35,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: i < _step
                      ? const Icon(Icons.check_circle_rounded, color: C.green, size: 22, key: ValueKey('ok'))
                      : i == _step
                          ? const SizedBox(width: 22, height: 22, child: Padding(padding: EdgeInsets.all(3), child: CircularProgressIndicator(strokeWidth: 2.4)))
                          : const Icon(Icons.circle_outlined, color: C.line, size: 22),
                ),
                const SizedBox(width: 12),
                Text(steps[i], style: T.body(15, w: FontWeight.w500)),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _failed() => Padding(
        key: const ValueKey('failed'),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Column(children: [
          const Spacer(),
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: C.redSoft, shape: BoxShape.circle),
            child: const Icon(Icons.image_not_supported_outlined, color: C.red, size: 32),
          ),
          const SizedBox(height: 18),
          Text("Let's try that again", style: T.display(26), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(_error, style: T.body(15, color: C.slate), textAlign: TextAlign.center),
          const Spacer(),
          PrimaryButton('Retake the front', icon: Icons.photo_camera_rounded, onTap: _retakeFront),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              setState(() => _frontJob = Grader.gradeSide(widget.front)..ignore());
              _finish();
            },
            child: Text('Try the same photo again', style: T.body(15, color: C.slate, w: FontWeight.w600)),
          ),
        ]),
      );
}

class _Thumb extends StatelessWidget {
  final File? file;
  final String label;
  final bool done;
  const _Thumb({this.file, required this.label, required this.done});

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          width: 112,
          height: 156,
          decoration: BoxDecoration(
            color: C.canvas,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: done ? C.blue : C.line, width: done ? 2 : 1.4),
          ),
          child: file != null
              ? CardImage(file: file, radius: 12)
              : const Center(child: Icon(Icons.add_a_photo_outlined, color: C.mute)),
        ),
        const SizedBox(height: 8),
        Row(mainAxisSize: MainAxisSize.min, children: [
          if (done) const Icon(Icons.check_circle_rounded, color: C.green, size: 16),
          if (done) const SizedBox(width: 4),
          Text(label, style: T.body(13, color: done ? C.ink : C.mute, w: FontWeight.w600)),
        ]),
      ]);
}
