import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';
import 'session.dart';

/// The signed-in person's cards and folders, shared by every screen.
class Store extends ChangeNotifier {
  Store._();
  static final i = Store._();

  List<CardItem> cards = [];
  List<Folder> folders = [];
  bool loading = false;
  bool loaded = false;
  String? error;

  Future<void> refresh() async {
    if (!Session.isLoggedIn) {
      cards = [];
      folders = [];
      loaded = true;
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = await Future.wait([Api.cards(), Api.folders()]);
      cards = r[0] as List<CardItem>;
      folders = (r[1] as List<Folder>).where((f) => !f.isDefault).toList();
      loaded = true;
    } on ApiError catch (e) {
      error = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void ping() => notifyListeners();

  void clear() {
    cards = [];
    folders = [];
    loaded = false;
    notifyListeners();
  }

  void upsert(CardItem c) {
    final idx = cards.indexWhere((x) => x.id == c.id);
    if (idx >= 0) {
      cards[idx] = c;
    } else {
      cards.insert(0, c);
    }
    notifyListeners();
  }

  void remove(String id) {
    cards.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // ---- numbers for the home screen --------------------------------------

  double? get averageGrade {
    final g = cards.map((c) => c.grade).whereType<double>().toList();
    if (g.isEmpty) return null;
    return g.reduce((a, b) => a + b) / g.length;
  }

  double get estimatedValue => cards.fold(0.0, (sum, c) {
        final p = c.price;
        if (p == null) return sum;
        return sum + (p.forGrade(c.grade) ?? p.ungraded ?? 0);
      });

  int get gemCandidates => cards.where((c) => (c.grade ?? 0) >= 9.5).length;
}
