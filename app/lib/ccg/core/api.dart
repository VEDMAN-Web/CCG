import 'dart:convert';
import 'dart:io';

import 'package:card_centering/apptheme/app_constants.dart' show baseUrl;
import 'package:http/http.dart' as http;

import 'models.dart';
import 'session.dart';

/// A server answer the user can read.
class ApiError implements Exception {
  final String message;
  final int? status;
  ApiError(this.message, [this.status]);
  @override
  String toString() => message;
}

/// Talks to the CCG server. Every method throws [ApiError] with a readable message.
class Api {
  Api._();
  static const _timeout = Duration(seconds: 30);

  static Map<String, String> _headers({bool json = true}) => {
        if (json) 'Content-Type': 'application/json',
        if (Session.isLoggedIn) 'Authorization': 'Bearer ${Session.token}',
      };

  static Future<dynamic> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(_timeout);
    } on SocketException {
      throw ApiError("Can't reach CCG. Check your internet and try again.");
    } on Exception {
      throw ApiError('The server took too long to answer. Please try again.');
    }
    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}
    final ok = res.statusCode >= 200 && res.statusCode < 300 && body['status'] != false;
    if (!ok) {
      if (res.statusCode == 401 && Session.isLoggedIn) {
        throw ApiError('Your session ended. Please sign in again.', 401);
      }
      throw ApiError((body['message'] ?? 'Something went wrong. Please try again.').toString(), res.statusCode);
    }
    return body['body'] ?? body['data'];
  }

  static Uri _u(String path, [Map<String, String>? q]) => Uri.parse('$baseUrl$path').replace(queryParameters: q);

  static Future<dynamic> get(String path, [Map<String, String>? q]) => _send(() => http.get(_u(path, q), headers: _headers()));
  static Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _send(() => http.post(_u(path), headers: _headers(), body: jsonEncode(body)));
  static Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _send(() => http.put(_u(path), headers: _headers(), body: jsonEncode(body)));
  static Future<dynamic> patch(String path) => _send(() => http.patch(_u(path), headers: _headers()));
  static Future<dynamic> delete(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.delete(_u(path), headers: _headers(), body: body == null ? null : jsonEncode(body)));

  // ---- Auth -------------------------------------------------------------

  static Future<void> _finishSignIn(dynamic data) async {
    final token = (data?['token'] ?? '').toString();
    if (token.isEmpty) throw ApiError('Sign-in failed. Please try again.');
    await Session.signIn(token, AppUser.fromJson((data['user'] as Map).cast<String, dynamic>()));
  }

  static Future<void> googleLogin(String idToken) async =>
      _finishSignIn(await post('/auth/google-login', {'idToken': idToken}));

  static Future<void> appleLogin(String firebaseToken) async =>
      _finishSignIn(await post('/auth/apple-login', {'token': firebaseToken}));

  static Future<void> emailLogin(String email, String password) async =>
      _finishSignIn(await post('/auth/login-by-email', {'email': email, 'password': password}));

  static Future<void> register(String name, String email, String password) =>
      post('/auth/register-by-email', {'fullname': name, 'email': email, 'password': password});

  static Future<void> verifyOtp(String email, String otp) async =>
      _finishSignIn(await post('/auth/verify-email-otp', {'email': email, 'otp': otp}));

  static Future<void> resendOtp(String email) => post('/auth/resend-email-otp', {'email': email});
  static Future<void> forgotPassword(String email) => post('/auth/forgot-password', {'email': email});

  static Future<AppUser> profile() async {
    final data = await get('/user/profile');
    final u = AppUser.fromJson((data as Map).cast<String, dynamic>());
    final merged = AppUser(id: u.id, email: u.email, name: u.name, photo: u.photo, createdAt: u.createdAt ?? Session.user?.createdAt);
    await Session.saveUser(merged);
    return merged;
  }

  static Future<void> updateName(String name) async {
    final req = http.MultipartRequest('PUT', _u('/user/profile'))
      ..headers.addAll(_headers(json: false))
      ..fields['fullname'] = name;
    await _send(() async => http.Response.fromStream(await req.send()));
  }

  static Future<void> deleteAccount() => delete('/user/delete-account', {'isPermanentlyDelete': true});

  // ---- Cards ------------------------------------------------------------

  static Future<List<CardItem>> cards({String search = ''}) async {
    final data = await get('/card-detect/list', {'search': search, 'limit': '200'});
    final list = (data is Map ? data['data'] : data) as List? ?? [];
    return list.map((e) => CardItem.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  static Future<CardItem> card(String id) async =>
      CardItem.fromJson(((await get('/card-detect/detail/$id')) as Map).cast<String, dynamic>());

  static Future<CardItem> saveCard({
    required File front,
    File? back,
    required String name,
    required SideGrade frontGrade,
    required SideGrade backGrade,
    required Estimates estimates,
    PriceInfo? price,
  }) async {
    final req = http.MultipartRequest('POST', _u('/card-detect/add'))
      ..headers.addAll(_headers(json: false))
      ..fields['cardName'] = name
      ..fields['frontDetails'] = jsonEncode({...frontGrade.toSaved(), 'estimates': estimates.toJson()})
      ..fields['backDetails'] = jsonEncode(backGrade.toSaved())
      ..fields['priceCheckerDetails'] = jsonEncode(price?.toSaved() ?? {})
      ..files.add(await http.MultipartFile.fromPath('frontImageFile', front.path));
    if (back != null) req.files.add(await http.MultipartFile.fromPath('backImageFile', back.path));
    final data = await _send(() async => http.Response.fromStream(await req.send().timeout(const Duration(seconds: 90))));
    return CardItem.fromJson((data as Map).cast<String, dynamic>());
  }

  static Future<void> updateCard(String id, {String? name, PriceInfo? price}) => put('/card-detect/update/$id', {
        if (name != null) 'cardName': name,
        if (price != null) 'priceCheckerDetails': jsonEncode(price.toSaved()),
      });

  static Future<void> deleteCard(String id) => delete('/card-detect/delete/$id');
  static Future<bool> toggleFavorite(String id) async =>
      ((await patch('/card-detect/toggle-favorite/$id')) as Map?)?['isFavorite'] == true;

  // ---- Folders ----------------------------------------------------------

  static Future<List<Folder>> folders() async {
    final data = await get('/collection/list');
    return ((data as List?) ?? []).map((e) => Folder.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  static Future<void> createFolder(String name) => post('/collection/add', {'name': name});
  static Future<void> renameFolder(String id, String name) => put('/collection/update/$id', {'name': name});
  static Future<void> deleteFolder(String id) => delete('/collection/delete/$id');
  static Future<void> addToFolder(String cardId, String folderId) =>
      post('/card-detect/add-to-collection', {'cardId': cardId, 'collectionId': folderId});
  static Future<void> removeFromFolder(String cardId, String folderId) =>
      post('/card-detect/remove-card-from-collection', {'cardId': cardId, 'collectionId': folderId});
}

class Support {
  Support._();
  static Future<void> send(String email, String subject, String message) =>
      Api.post('/support/support-request/add', {'email': email, 'subject': subject, 'description': message});
}
