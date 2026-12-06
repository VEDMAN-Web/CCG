import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../core/api.dart';
import '../core/auth.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'kit.dart';

/// Sign-in screen. Returns true through Get.back when the person signed in.
class AuthScreen extends StatefulWidget {
  final String? reason;
  const AuthScreen({super.key, this.reason});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String? _busy;

  Future<void> _run(String which, Future<bool> Function() signIn) async {
    setState(() => _busy = which);
    try {
      final ok = await signIn();
      if (ok && mounted) Get.back(result: true);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, 'Sign-in failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.white,
      appBar: AppBar(
        backgroundColor: C.white,
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Get.back(result: false)),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Image.asset('assets/images/img_logo.png', height: 52),
            const SizedBox(height: 22),
            Text(widget.reason ?? 'Save every card\nyou grade.', style: T.display(32)),
            const SizedBox(height: 12),
            Text('Free account. Your collection stays safe on any phone.', style: T.body(16, color: C.slate)),
            const SizedBox(height: 28),
            for (final (icon, text) in const [
              (Icons.workspace_premium_rounded, '7 days of unlimited scans, free'),
              (Icons.collections_bookmark_rounded, 'Your collection, grades and prices synced'),
              (Icons.trending_up_rounded, 'Know which cards are worth grading'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: C.blueSoft, borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: C.blue, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Text(text, style: T.body(15, w: FontWeight.w500))),
                ]),
              ),
            const Spacer(),
            _SocialButton(
              label: 'Continue with Google',
              icon: SvgPicture.asset('assets/icons/ic_google.svg', height: 20),
              busy: _busy == 'google',
              onTap: _busy != null ? null : () => _run('google', Auth.google),
            ),
            if (Auth.appleAvailable) ...[
              const SizedBox(height: 12),
              _SocialButton(
                label: 'Continue with Apple',
                icon: const Icon(Icons.apple_rounded, color: C.white, size: 24),
                dark: true,
                busy: _busy == 'apple',
                onTap: _busy != null ? null : () => _run('apple', Auth.apple),
              ),
            ],
            const SizedBox(height: 14),
            Center(
              child: Text(
                'By continuing you agree to the Terms of Use and Privacy Policy.',
                style: T.body(12, color: C.mute),
                textAlign: TextAlign.center,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final VoidCallback? onTap;
  final bool busy;
  final bool dark;
  const _SocialButton({required this.label, required this.icon, this.onTap, this.busy = false, this.dark = false});

  @override
  Widget build(BuildContext context) => Material(
        color: dark ? C.ink : C.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: dark ? C.ink : C.line, width: 1.4)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Center(
              child: busy
                  ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: dark ? C.white : C.blue))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      icon,
                      const SizedBox(width: 12),
                      Text(label, style: T.body(16, color: dark ? C.white : C.ink, w: FontWeight.w600)),
                    ]),
            ),
          ),
        ),
      );
}

/// Opens sign-in; returns true when signed in.
Future<bool> askToSignIn({String? reason}) async {
  final ok = (await Get.to<bool>(() => AuthScreen(reason: reason), fullscreenDialog: true, transition: Transition.downToUp)) == true;
  if (ok) Store.i.refresh(); // every tab listens to the store, so they all update
  return ok;
}
