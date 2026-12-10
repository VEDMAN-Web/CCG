import 'package:card_centering/apptheme/app_constants.dart' show baseUrl;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart';
import '../core/auth.dart';
import '../core/purchases.dart';
import '../core/session.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'auth.dart';
import 'kit.dart';
import 'paywall.dart';
import 'shell.dart';

String get _site => baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '');
const _storeUrl = 'https://play.google.com/store/apps/details?id=com.center.grade';

Future<void> openLegal(String page) => launchUrl(Uri.parse('$_site/legal/$page'), mode: LaunchMode.inAppBrowserView);

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  void _refresh() => setState(() {});

  Future<void> _signIn() async {
    if (await askToSignIn()) _refresh();
  }

  Future<void> _editName() async {
    final name = await askText(context, title: 'Your name', initial: Session.user?.name ?? '');
    if (name == null) return;
    try {
      await Api.updateName(name);
      await Api.profile();
      _refresh();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _signOut() async {
    if (!await confirm(context, title: 'Sign out?', message: 'Your cards stay saved in your account.', action: 'Sign out')) return;
    await Auth.signOut();
    Store.i.clear();
    Shell.tab.value = 0;
    _refresh();
  }

  Future<void> _deleteAccount() async {
    final ok = await confirm(
      context,
      title: 'Delete your account?',
      message: 'This permanently deletes your account and every saved card. It cannot be undone. A store subscription must be cancelled separately in Google Play.',
      action: 'Delete forever',
      danger: true,
    );
    if (!ok) return;
    try {
      await Api.deleteAccount();
      await Auth.signOut();
      Store.i.clear();
      Shell.tab.value = 0;
      _refresh();
      if (mounted) toast(context, 'Your account was deleted.');
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _restore() async {
    final pro = await Pro.restore();
    if (!mounted) return;
    toast(context, pro ? 'CCG Pro is active.' : 'No purchase found for this store account.');
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Store.i, builder: (context, _) => _body(context));
  }

  Widget _body(BuildContext context) {
    final u = Session.user;
    final signedIn = Session.isLoggedIn;
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 110), children: [
        Text('Profile', style: T.display(30)),
        const SizedBox(height: 18),
        if (signedIn && u != null)
          Panel(
            onTap: _editName,
            child: Row(children: [
              CircleAvatar(radius: 28, backgroundColor: C.blue, child: Text(u.initials, style: T.display(20, color: C.white))),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.name.isEmpty ? 'Add your name' : u.name, style: T.body(17, w: FontWeight.w700)),
                  Text(u.email, style: T.body(14, color: C.slate), overflow: TextOverflow.ellipsis),
                ]),
              ),
              const Icon(Icons.edit_outlined, color: C.mute, size: 20),
            ]),
          )
        else
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("You're using CCG as a guest", style: T.body(17, w: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${Session.guestScansLeft} of ${Session.guestFreeScans} free scans left. Sign in to save cards and get 7 days of unlimited scans.', style: T.body(14, color: C.slate)),
              const SizedBox(height: 14),
              PrimaryButton('Sign in', onTap: _signIn),
            ]),
          ),
        const SizedBox(height: 14),
        _PlanCard(onChanged: _refresh),
        const SizedBox(height: 24),
        _group('App', [
          _row(Icons.help_outline_rounded, 'Help & support', () => Get.to(() => const SupportScreen())),
          _row(Icons.star_outline_rounded, 'Rate CCG', () => launchUrl(Uri.parse(_storeUrl), mode: LaunchMode.externalApplication)),
          _row(Icons.ios_share_rounded, 'Share CCG with a friend', () => SharePlus.instance.share(ShareParams(text: 'I grade my cards with CCG before submitting: $_storeUrl'))),
          _row(Icons.restore_rounded, 'Restore purchase', _restore),
        ]),
        const SizedBox(height: 18),
        _group('Legal', [
          _row(Icons.privacy_tip_outlined, 'Privacy policy', () => openLegal('privacy')),
          _row(Icons.description_outlined, 'Terms of use', () => openLegal('terms')),
        ]),
        if (signedIn) ...[
          const SizedBox(height: 18),
          _group('Account', [
            _row(Icons.logout_rounded, 'Sign out', _signOut),
            _row(Icons.delete_outline_rounded, 'Delete account', _deleteAccount, danger: true),
          ]),
        ],
        const SizedBox(height: 24),
        Center(child: Text('CCG – Card Centering & Grading', style: T.body(12, color: C.mute))),
      ]),
    );
  }

  Widget _group(String title, List<Widget> rows) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(title.toUpperCase(), style: T.label())),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 56, color: C.line),
              rows[i],
            ],
          ]),
        ),
      ]);

  Widget _row(IconData icon, String text, VoidCallback onTap, {bool danger = false}) => ListTile(
        onTap: onTap,
        leading: Icon(icon, color: danger ? C.red : C.ink),
        title: Text(text, style: T.body(15.5, color: danger ? C.red : C.ink, w: FontWeight.w500)),
        trailing: danger ? null : const Icon(Icons.chevron_right_rounded, color: C.mute),
      );
}

class _PlanCard extends StatelessWidget {
  final VoidCallback onChanged;
  const _PlanCard({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final pro = Session.isPro;
    final trial = Session.isLoggedIn ? Session.trialDaysLeft : 0;
    final title = pro ? 'CCG Pro' : (trial > 0 ? 'Free trial' : 'Free plan');
    final sub = pro
        ? 'Unlimited scans. Thank you for supporting CCG.'
        : trial > 0
            ? '$trial ${trial == 1 ? 'day' : 'days'} of unlimited scans left.'
            : 'Upgrade for unlimited scans and grades.';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2A66FF), Color(0xFF1240C9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(children: [
        const Icon(Icons.workspace_premium_rounded, color: C.white, size: 32),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: T.display(20, color: C.white)),
            const SizedBox(height: 2),
            Text(sub, style: T.body(14, color: C.white.withValues(alpha: 0.85))),
          ]),
        ),
        if (!pro)
          TextButton(
            style: TextButton.styleFrom(backgroundColor: C.white, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              await openPaywall();
              onChanged();
            },
            child: Text('Upgrade', style: T.body(14, color: C.blue, w: FontWeight.w700)),
          ),
      ]),
    );
  }
}

/// Send a message to the CCG team.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  late final _email = TextEditingController(text: Session.user?.email ?? '');
  final _subject = TextEditingController();
  final _msg = TextEditingController();
  bool _busy = false;

  bool get _valid => _email.text.contains('@') && _subject.text.trim().isNotEmpty && _msg.text.trim().length >= 10;

  Future<void> _send() async {
    if (!Session.isLoggedIn) {
      if (!await askToSignIn(reason: 'Sign in to\ncontact support.')) return;
    }
    setState(() => _busy = true);
    try {
      await Support.send(_email.text.trim(), _subject.text.trim(), _msg.text.trim());
      if (!mounted) return;
      toast(context, "Thanks! We'll reply by email.");
      Get.back();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Help & support', style: T.display(20))),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          Text('Tell us what happened and we will get back to you by email.', style: T.body(15, color: C.slate)),
          const SizedBox(height: 18),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Your email')),
          const SizedBox(height: 12),
          TextField(controller: _subject, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Subject')),
          const SizedBox(height: 12),
          TextField(controller: _msg, minLines: 5, maxLines: 10, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Your message (at least 10 characters)')),
          const SizedBox(height: 20),
          PrimaryButton('Send', icon: Icons.send_rounded, busy: _busy, onTap: _valid ? _send : null),
        ]),
      );
}
