import 'dart:convert';
import 'dart:io';

import 'package:card_centering/apptheme/app_constants.dart' show priceApiKey;
import 'package:http/http.dart' as http;

import 'api.dart' show ApiError;
import 'models.dart';

/// Card market prices from PriceCharting.
class Prices {
  Prices._();

  static Future<Map<String, dynamic>> _get(String path, Map<String, String> q) async {
    try {
      final res = await http
          .get(Uri.https('www.pricecharting.com', path, {'t': priceApiKey, ...q}))
          .timeout(const Duration(seconds: 20));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200 || body['status'] == 'error') {
        throw ApiError((body['error-message'] ?? 'Price lookup failed. Please try again.').toString());
      }
      return body;
    } on SocketException {
      throw ApiError('No internet connection.');
    } on ApiError {
      rethrow;
    } catch (_) {
      throw ApiError('Price lookup failed. Please try again.');
    }
  }

  /// Trading-card results only (PriceCharting also lists video games).
  static Future<List<PriceInfo>> search(String query) async {
    if (query.trim().length < 2) return [];
    final body = await _get('/api/products', {'q': query.trim()});
    final list = (body['products'] as List?) ?? const [];
    return list
        .map((e) => PriceInfo.fromPriceCharting((e as Map).cast<String, dynamic>()))
        .where((p) => _isCard(p.set))
        .toList();
  }

  static Future<PriceInfo> product(String id) async => PriceInfo.fromPriceCharting(await _get('/api/product', {'id': id}));

  static bool _isCard(String set) {
    final s = set.toLowerCase();
    return s.contains('card') ||
        s.contains('pokemon') ||
        s.contains('magic') ||
        s.contains('yugioh') ||
        s.contains('yu-gi-oh') ||
        s.contains('lorcana') ||
        s.contains('one piece') ||
        s.contains('baseball') ||
        s.contains('basketball') ||
        s.contains('football') ||
        s.contains('hockey') ||
        s.contains('soccer') ||
        s.contains('wrestling') ||
        s.contains('racing') ||
        s.contains('dragon ball') ||
        s.contains('digimon') ||
        s.contains('star wars') ||
        s.contains('marvel');
  }

  static String money(double? v) {
    if (v == null) return '—';
    if (v >= 1000) return '\$${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
    return '\$${v.toStringAsFixed(v >= 100 ? 0 : 2)}';
  }
}
