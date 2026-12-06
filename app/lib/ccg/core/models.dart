double? _d(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().split(' ').first);
}

class AppUser {
  final String id;
  final String email;
  final String name;
  final String? photo;
  final DateTime? createdAt;

  AppUser({required this.id, required this.email, required this.name, this.photo, this.createdAt});

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: (j['_id'] ?? j['id'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        name: (j['fullname'] ?? j['name'] ?? '').toString(),
        photo: (j['profileImage'] as String?)?.isNotEmpty == true ? j['profileImage'] : null,
        createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()),
      );

  Map<String, dynamic> toJson() => {
        '_id': id,
        'email': email,
        'fullname': name,
        'profileImage': photo,
        'createdAt': createdAt?.toIso8601String(),
      };

  String get initials {
    final src = name.trim().isNotEmpty ? name.trim() : email;
    final parts = src.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase();
    return src.isNotEmpty ? src[0].toUpperCase() : '?';
  }
}

/// Centering split such as 48/52, stored as the two percentages.
class CenterSplit {
  final double a;
  final double b;
  const CenterSplit(this.a, this.b);

  static CenterSplit? parse(dynamic raw) {
    if (raw == null) return null;
    final parts = raw.toString().split(RegExp(r'[/,]')).map((s) => double.tryParse(s.trim())).toList();
    if (parts.length < 2 || parts[0] == null || parts[1] == null) return null;
    final sum = parts[0]! + parts[1]!;
    if (sum <= 0) return null;
    return CenterSplit(parts[0]! * 100 / sum, parts[1]! * 100 / sum);
  }

  String get label => '${a.round()}/${b.round()}';

  /// How close to perfect 50/50 (100 = perfect).
  double get score => 100 - (a - 50).abs() * 2;
}

/// The AI result for one side of a card.
class SideGrade {
  final CenterSplit? leftRight;
  final CenterSplit? topBottom;
  final double? centering;
  final double? corners;
  final double? edges;
  final double? surface;
  final double? overall;
  final String? condition;
  final String? side;
  final String? category;
  final String? croppedUrl;

  const SideGrade({
    this.leftRight,
    this.topBottom,
    this.centering,
    this.corners,
    this.edges,
    this.surface,
    this.overall,
    this.condition,
    this.side,
    this.category,
    this.croppedUrl,
  });

  /// From one Ximilar record.
  factory SideGrade.fromXimilar(Map<String, dynamic> rec) {
    final grades = (rec['grades'] as Map?)?.cast<String, dynamic>() ?? {};
    final cards = (rec['card'] as List?) ?? const [];
    final card = cards.isNotEmpty ? (cards.first as Map).cast<String, dynamic>() : <String, dynamic>{};
    final c = (card['centering'] as Map?)?.cast<String, dynamic>() ?? {};
    final tags = (card['_tags'] as Map?)?.cast<String, dynamic>() ?? {};
    String? tag(String k) {
      final l = tags[k];
      if (l is List && l.isNotEmpty && l.first is Map) return (l.first as Map)['name']?.toString();
      return null;
    }

    return SideGrade(
      leftRight: CenterSplit.parse(c['left/right']),
      topBottom: CenterSplit.parse(c['top/bottom']),
      centering: _d(grades['centering']),
      corners: _d(grades['corners']),
      edges: _d(grades['edges']),
      surface: _d(grades['surface']),
      overall: _d(grades['final']),
      condition: grades['condition']?.toString(),
      side: tag('Side'),
      category: tag('Category'),
      croppedUrl: rec['_exact_url_card']?.toString(),
    );
  }

  /// From what we saved on the server.
  factory SideGrade.fromSaved(Map<String, dynamic> j) => SideGrade(
        leftRight: CenterSplit.parse(j['left_right']),
        topBottom: CenterSplit.parse(j['bottom_top']),
        centering: _d(j['centering']),
        corners: _d(j['corners']),
        edges: _d(j['edges']),
        surface: _d(j['surface']),
        overall: _d(j['final'] ?? j['ai_Grade']),
        condition: j['condition']?.toString(),
        side: j['card_side']?.toString(),
        category: j['category']?.toString(),
      );

  Map<String, dynamic> toSaved() => {
        'left_right': leftRight == null ? '' : '${leftRight!.a.toStringAsFixed(1)}/${leftRight!.b.toStringAsFixed(1)}',
        'bottom_top': topBottom == null ? '' : '${topBottom!.a.toStringAsFixed(1)}/${topBottom!.b.toStringAsFixed(1)}',
        'centering': centering,
        'corners': corners,
        'edges': edges,
        'surface': surface,
        'final': overall,
        'ai_Grade': overall == null ? '' : '$overall ${condition ?? ''}'.trim(),
        'condition': condition,
        'card_side': side,
        'category': category,
      };

  bool get isEmpty => overall == null && leftRight == null;
}

/// Estimated grade per grading company (from our server's centering rules).
class Estimates {
  final Map<String, String> byCompany;
  const Estimates(this.byCompany);

  factory Estimates.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const Estimates({});
    final out = <String, String>{};
    for (final k in const ['PSA', 'BGS', 'Beckett', 'CGC', 'SGC', 'TAG']) {
      final v = j[k];
      if (v != null && v.toString().isNotEmpty && v.toString() != 'null') {
        out[k == 'Beckett' ? 'BGS' : k] = v.toString();
      }
    }
    return Estimates(out);
  }

  Map<String, dynamic> toJson() => byCompany;

  /// "9 MINT" → 9
  static double? number(String? s) => s == null ? null : double.tryParse(s.split(' ').first);
  static String words(String s) => s.split(' ').skip(1).join(' ').split(' - ').first;
}

/// Market prices for one PriceCharting product (in US dollars).
class PriceInfo {
  final String id;
  final String name;
  final String set;
  final Map<String, double> prices;

  const PriceInfo({required this.id, required this.name, required this.set, required this.prices});

  static const _labels = <String, String>{
    'loose-price': 'Ungraded',
    'cib-price': 'Grade 7',
    'new-price': 'Grade 8',
    'graded-price': 'Grade 9',
    'box-only-price': 'Grade 9.5',
    'manual-only-price': 'PSA 10',
    'bgs-10-price': 'BGS 10',
  };

  factory PriceInfo.fromPriceCharting(Map<String, dynamic> j) {
    final prices = <String, double>{};
    _labels.forEach((key, label) {
      final v = j[key];
      if (v is num && v > 0) prices[label] = v / 100.0;
    });
    return PriceInfo(
      id: (j['id'] ?? '').toString(),
      name: (j['product-name'] ?? '').toString(),
      set: (j['console-name'] ?? '').toString(),
      prices: prices,
    );
  }

  factory PriceInfo.fromSaved(Map<String, dynamic> j) => PriceInfo(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        set: (j['set'] ?? '').toString(),
        prices: ((j['prices'] as Map?) ?? {}).map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
      );

  Map<String, dynamic> toSaved() => {'id': id, 'name': name, 'set': set, 'prices': prices};

  double? get ungraded => prices['Ungraded'];
  double? get psa10 => prices['PSA 10'];

  /// Price that matches an estimated grade (e.g. 9 → "Grade 9").
  double? forGrade(double? g) {
    if (g == null) return ungraded;
    if (g >= 10) return prices['PSA 10'] ?? prices['Grade 9.5'];
    if (g >= 9.5) return prices['Grade 9.5'] ?? prices['Grade 9'];
    if (g >= 9) return prices['Grade 9'];
    if (g >= 8) return prices['Grade 8'];
    if (g >= 7) return prices['Grade 7'];
    return ungraded;
  }
}

class CardItem {
  final String id;
  final String name;
  final String? frontUrl;
  final String? backUrl;
  final SideGrade front;
  final SideGrade back;
  final Estimates estimates;
  final PriceInfo? price;
  final bool favorite;
  final List<String> folderIds;
  final DateTime? createdAt;

  CardItem({
    required this.id,
    required this.name,
    this.frontUrl,
    this.backUrl,
    required this.front,
    required this.back,
    required this.estimates,
    this.price,
    this.favorite = false,
    this.folderIds = const [],
    this.createdAt,
  });

  factory CardItem.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> m(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
    final fd = m(j['frontDetails']);
    final pd = m(j['priceCheckerDetails']);
    final hasPrice = pd['prices'] is Map && (pd['prices'] as Map).isNotEmpty;
    return CardItem(
      id: (j['_id'] ?? '').toString(),
      name: (j['cardName'] ?? pd['name'] ?? '').toString(),
      frontUrl: j['frontImageUrl'],
      backUrl: j['backImageUrl'],
      front: SideGrade.fromSaved(fd),
      back: SideGrade.fromSaved(m(j['backDetails'])),
      estimates: Estimates.fromJson(m(fd['estimates'])),
      price: hasPrice ? PriceInfo.fromSaved(pd) : null,
      favorite: j['isFavorite'] == true,
      folderIds: ((j['storeCollection'] as List?) ?? []).map((e) => (e is Map ? e['id'] : e).toString()).toList(),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()),
    );
  }

  /// Headline grade: the AI overall grade (front side drives it).
  double? get grade => front.overall ?? Estimates.number(estimates.byCompany['PSA']);
  String get displayName => name.trim().isEmpty ? 'Untitled card' : name;
}

class Folder {
  final String id;
  final String name;
  final int count;
  final bool isDefault;
  Folder({required this.id, required this.name, required this.count, this.isDefault = false});

  factory Folder.fromJson(Map<String, dynamic> j) => Folder(
        id: (j['_id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        count: (j['itemCount'] as num?)?.toInt() ?? 0,
        isDefault: j['isDefault'] == true,
      );
}
