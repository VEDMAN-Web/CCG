import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'api.dart';
import 'session.dart';

/// Google / Apple sign-in through Firebase, then our server.
class Auth {
  Auth._();
  static bool _googleReady = false;

  /// Returns false if the person closed the Google window.
  static Future<bool> google() async {
    final g = GoogleSignIn.instance;
    if (!_googleReady) {
      await g.initialize();
      _googleReady = true;
    }
    GoogleSignInAccount account;
    try {
      account = await g.authenticate(scopeHint: const ['email', 'profile']);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) return false;
      throw ApiError('Google sign-in failed. Please try again.');
    }
    final cred = fb.GoogleAuthProvider.credential(idToken: account.authentication.idToken);
    final user = (await fb.FirebaseAuth.instance.signInWithCredential(cred)).user;
    final token = await user?.getIdToken();
    if (token == null) throw ApiError('Google sign-in failed. Please try again.');
    await Api.googleLogin(token);
    return true;
  }

  static bool get appleAvailable => Platform.isIOS;

  static Future<bool> apple() async {
    AuthorizationCredentialAppleID apple;
    try {
      apple = await SignInWithApple.getAppleIDCredential(scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName]);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return false;
      throw ApiError('Apple sign-in failed. Please try again.');
    }
    final cred = fb.OAuthProvider('apple.com').credential(idToken: apple.identityToken, accessToken: apple.authorizationCode);
    final token = await (await fb.FirebaseAuth.instance.signInWithCredential(cred)).user?.getIdToken();
    if (token == null) throw ApiError('Apple sign-in failed. Please try again.');
    await Api.appleLogin(token);
    return true;
  }

  static Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    try {
      await fb.FirebaseAuth.instance.signOut();
    } catch (_) {}
    await Session.signOut();
  }
}
