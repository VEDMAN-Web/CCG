import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Everything the app remembers on the phone.
class Session {
  Session._();
  static late SharedPreferences _p;

  static const _token = 'ccg_token';
  static const _user = 'ccg_user';
  static const _onboarded = 'ccg_onboarded';
  static const _guestScans = 'ccg_guest_scans';
  static const _scanTips = 'ccg_scan_tips_seen';
  static const _pro = 'ccg_pro';

  static const guestFreeScans = 3;
  static const trialDays = 7;

  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static String? get token => _p.getString(_token);
  static bool get isLoggedIn => (token ?? '').isNotEmpty;

  static AppUser? get user {
    final raw = _p.getString(_user);
    if (raw == null) return null;
    try {
      return AppUser.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<void> signIn(String token, AppUser user) async {
    await _p.setString(_token, token);
    await saveUser(user);
  }

  static Future<void> saveUser(AppUser user) => _p.setString(_user, jsonEncode(user.toJson()));

  static Future<void> signOut() async {
    await _p.remove(_token);
    await _p.remove(_user);
    await _p.remove(_pro);
  }

  static bool get onboarded => _p.getBool(_onboarded) ?? false;
  static Future<void> setOnboarded() => _p.setBool(_onboarded, true);

  static bool get scanTipsSeen => _p.getBool(_scanTips) ?? false;
  static Future<void> setScanTipsSeen() => _p.setBool(_scanTips, true);

  static int get guestScansUsed => _p.getInt(_guestScans) ?? 0;
  static int get guestScansLeft => (guestFreeScans - guestScansUsed).clamp(0, guestFreeScans);
  static Future<void> countGuestScan() => _p.setInt(_guestScans, guestScansUsed + 1);

  static bool get isPro => _p.getBool(_pro) ?? false;
  static Future<void> setPro(bool v) => _p.setBool(_pro, v);

  /// Days left in the free week after sign-up (0 when over).
  static int get trialDaysLeft {
    final created = user?.createdAt;
    if (created == null) return 0;
    final left = trialDays - DateTime.now().difference(created).inDays;
    return left.clamp(0, trialDays);
  }

  /// May this person run a scan right now?
  static bool get canScan {
    if (!isLoggedIn) return guestScansLeft > 0;
    return isPro || trialDaysLeft > 0;
  }
}
