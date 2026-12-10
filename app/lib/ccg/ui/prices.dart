import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/prices.dart';
import '../core/theme.dart';
import 'kit.dart';
import 'scan_flow.dart';

/// Search box + live results. [onPick] decides what a tap does.
class CardSearch extends StatefulWidget {
  final String initial;
  final ValueChanged<PriceInfo> onPick;
  final bool autofocus;
  const CardSearch({super.key, this.initial = '', required this.onPick, this.autofocus = false});
  @override
  State<CardSearch> createState() => _CardSearchState();
}

class _CardSearchState extends State<CardSearch> {
  late final _q = TextEditingController(text: widget.initial);
  Timer? _debounce;
  List<PriceInfo> _results = [];
  bool _loading = false;
  String? _error;
  int _seq = 0;

  static const _ideas = ['Charizard Base Set', 'Pikachu Illustrator', 'Michael Jordan Fleer 1986', 'Black Lotus', 'Luffy One Piece', 'Blue-Eyes White Dragon'];

  @override
  void initState() {
    super.initState();
    if (widget.initial.trim().length >= 2) _search(widget.initial);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(v));
    setState(() {});
  }

  Future<void> _search(String v) async {
    final seq = ++_seq;
    if (v.trim().length < 2) {
      setState(() {
        _results = [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Prices.search(v);
      if (seq != _seq || !mounted) return;
      setState(() => _results = r);
    } on ApiError catch (e) {
      if (seq == _seq && mounted) setState(() => _error = e.message);
    } finally {
      if (seq == _seq && mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: TextField(
          controller: _q,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.search,
          onChanged: _changed,
          onSubmitted: _search,
          decoration: InputDecoration(
            hintText: 'Search any card, e.g. Charizard',
            prefixIcon: const Icon(Icons.search_rounded, color: C.mute),
            suffixIcon: _q.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded, color: C.mute),
                    onPressed: () {
                      _q.clear();
                      _search('');
                    },
                  ),
          ),
        ),
      ),
      if (_loading) const LinearProgressIndicator(minHeight: 2, color: C.blue, backgroundColor: Colors.transparent),
      Expanded(child: _body()),
    ]);
  }

  Widget _body() {
    if (_error != null) {
      return EmptyState(icon: Icons.wifi_off_rounded, title: 'Search failed', message: _error!, action: GhostButton('Try again', onTap: () => _search(_q.text)));
    }
    if (_q.text.trim().length < 2) {
      return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        Text('Try one of these', style: T.label()),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final idea in _ideas)
            ActionChip(
              label: Text(idea, style: T.body(14, w: FontWeight.w500)),
              backgroundColor: C.white,
              side: const BorderSide(color: C.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onPressed: () {
                _q.text = idea;
                _search(idea);
              },
            ),
        ]),
      ]);
    }
    if (!_loading && _results.isEmpty) {
      return const EmptyState(icon: Icons.search_off_rounded, title: 'No cards found', message: 'Check the spelling or add the set name, like "Charizard Base Set".');
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final p = _results[i];
        return Appear(
          index: i,
          child: Panel(
            onTap: () => widget.onPick(p),
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: T.body(15, w: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(p.set, style: T.body(13, color: C.slate), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(Prices.money(p.ungraded), style: T.display(17)),
                Text('raw', style: T.body(12, color: C.mute)),
              ]),
              if (p.psa10 != null) ...[
                const SizedBox(width: 14),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(Prices.money(p.psa10), style: T.display(17, color: C.green)),
                  Text('PSA 10', style: T.body(12, color: C.mute)),
                ]),
              ],
            ]),
          ),
        );
      },
    );
  }
}

/// Prices tab: look up any card's market value.
class PricesTab extends StatelessWidget {
  const PricesTab({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text('Prices', style: T.display(30)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text('Raw and graded market prices for any card.', style: T.body(15, color: C.slate)),
          ),
          Expanded(child: CardSearch(onPick: (p) => Get.to(() => PriceDetail(price: p)))),
        ]),
      );
}

/// Full-screen picker used to link a scanned card to its market prices.
Future<PriceInfo?> pickCard(BuildContext context, {String query = ''}) async => await Get.to<PriceInfo>(
      () => Scaffold(
        appBar: AppBar(title: Text('Find your card', style: T.display(20))),
        body: CardSearch(initial: query, autofocus: query.isEmpty, onPick: (p) => Get.back(result: p)),
      ),
      transition: Transition.downToUp,
    );

/// Every price for one card, as a ladder from raw to PSA 10.
class PriceDetail extends StatelessWidget {
  final PriceInfo price;
  const PriceDetail({super.key, required this.price});

  @override
  Widget build(BuildContext context) {
    final entries = price.prices.entries.toList();
    final max = entries.isEmpty ? 1.0 : entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final raw = price.ungraded;
    final top = price.psa10;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
        Text(price.name, style: T.display(26)),
        const SizedBox(height: 4),
        Text(price.set, style: T.body(15, color: C.slate)),
        const SizedBox(height: 20),
        if (raw != null && top != null)
          Panel(
            color: C.blueSoft,
            child: Row(children: [
              const Icon(Icons.auto_graph_rounded, color: C.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'A PSA 10 sells for ${(top / raw).toStringAsFixed(top / raw >= 10 ? 0 : 1)}× the raw price. Scan your copy to see which grade it could get.',
                  style: T.body(14, w: FontWeight.w500),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 20),
        const SectionTitle('Price by grade'),
        if (entries.isEmpty) Text('No recent sales for this card.', style: T.body(15, color: C.slate)),
        for (var i = 0; i < entries.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              SizedBox(width: 86, child: Text(entries[i].key, style: T.body(14, color: C.slate, w: FontWeight.w500))),
              Expanded(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (entries[i].value / max).clamp(0.03, 1)),
                  duration: Duration(milliseconds: 500 + i * 80),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: v,
                      child: Container(height: 26, decoration: BoxDecoration(color: entries[i].key == 'PSA 10' ? C.green : C.blue, borderRadius: BorderRadius.circular(8))),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(width: 64, child: Text(Prices.money(entries[i].value), style: T.mono(14), textAlign: TextAlign.right)),
            ]),
          ),
        const SizedBox(height: 16),
        Text('Prices from PriceCharting, in US dollars, based on recent sales.', style: T.body(12, color: C.mute)),
        const SizedBox(height: 24),
        PrimaryButton('Scan my copy', icon: Icons.document_scanner_rounded, onTap: () => startScan(context)),
      ]),
    );
  }
}
