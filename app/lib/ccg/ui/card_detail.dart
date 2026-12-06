import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/prices.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'grade_widgets.dart';
import 'kit.dart';
import 'prices.dart';

/// One saved card.
class CardDetail extends StatefulWidget {
  final CardItem card;
  const CardDetail({super.key, required this.card});
  @override
  State<CardDetail> createState() => _CardDetailState();
}

class _CardDetailState extends State<CardDetail> {
  late CardItem _c = widget.card;
  int _side = 0;

  Future<void> _reload() async {
    try {
      final fresh = await Api.card(_c.id);
      Store.i.upsert(fresh);
      if (mounted) setState(() => _c = fresh);
    } catch (_) {}
  }

  Future<void> _rename() async {
    final name = await askText(context, title: 'Card name', initial: _c.name, hint: 'e.g. Charizard Base Set');
    if (name == null) return;
    try {
      await Api.updateCard(_c.id, name: name);
      await _reload();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _findPrice() async {
    final p = await pickCard(context, query: _c.name);
    if (p == null) return;
    try {
      await Api.updateCard(_c.id, price: p, name: _c.name.trim().isEmpty ? p.name : null);
      await _reload();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _favorite() async {
    try {
      await Api.toggleFavorite(_c.id);
      await _reload();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _folders() async {
    await showSheet(context, title: 'Add to folder', child: _FolderPicker(card: _c));
    await _reload();
  }

  Future<void> _delete() async {
    final ok = await confirm(context, title: 'Delete this card?', message: 'Its photos and grade will be removed for good.', action: 'Delete', danger: true);
    if (!ok) return;
    try {
      await Api.deleteCard(_c.id);
      Store.i.remove(_c.id);
      Get.back();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  void _share() {
    final g = fmtGrade(_c.grade);
    final psa = _c.estimates.byCompany['PSA'];
    SharePlus.instance.share(ShareParams(
      text: '${_c.displayName}: CCG grade $g${psa != null ? ' (likely PSA $psa)' : ''}. Graded with CCG – Card Centering & Grading.',
    ));
  }

  @override
  Widget build(BuildContext context) {
    final urls = [_c.frontUrl, if ((_c.backUrl ?? '').isNotEmpty) _c.backUrl];
    final likely = Estimates.number(_c.estimates.byCompany['PSA']) ?? _c.grade;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: _c.favorite ? 'Remove from favorites' : 'Add to favorites',
            icon: Icon(_c.favorite ? Icons.star_rounded : Icons.star_outline_rounded, color: _c.favorite ? C.amber : C.ink),
            onPressed: _favorite,
          ),
          IconButton(tooltip: 'Share', icon: const Icon(Icons.ios_share_rounded), onPressed: _share),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            color: C.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (v) => switch (v) {
              'rename' => _rename(),
              'folder' => _folders(),
              'delete' => _delete(),
              _ => null,
            },
            itemBuilder: (_) => [
              _menu('rename', Icons.edit_outlined, 'Rename'),
              _menu('folder', Icons.create_new_folder_outlined, 'Add to folder'),
              _menu('delete', Icons.delete_outline_rounded, 'Delete', danger: true),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            SizedBox(
              height: 330,
              child: PageView.builder(
                itemCount: urls.length,
                controller: PageController(viewportFraction: 0.72),
                onPageChanged: (i) => setState(() => _side = i),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: GestureDetector(
                    onTap: () => Get.to(() => ZoomImage(url: urls[i]), fullscreenDialog: true),
                    child: Hero(tag: 'card-${_c.id}-$i', child: CardImage(url: urls[i], radius: 16)),
                  ),
                ),
              ),
            ),
            if (urls.length > 1) ...[
              const SizedBox(height: 10),
              Center(child: Text(_side == 0 ? 'Front · swipe for back' : 'Back', style: T.body(13, color: C.slate))),
            ],
            const SizedBox(height: 18),
            GestureDetector(
              onTap: _rename,
              child: Row(children: [
                Flexible(child: Text(_c.displayName, style: T.display(26))),
                const SizedBox(width: 6),
                const Icon(Icons.edit_outlined, size: 18, color: C.mute),
              ]),
            ),
            if (_c.price != null) Text(_c.price!.set, style: T.body(14, color: C.slate)),
            const SizedBox(height: 16),
            GradeHero(grade: _c.grade, frontOnly: _c.back.isEmpty),
            const SizedBox(height: 24),
            CompanyGrades(_c.estimates),
            const SizedBox(height: 24),
            SubGrades(front: _c.front, back: _c.back),
            const SizedBox(height: 24),
            CenteringPanel(front: _c.front, back: _c.back),
            const SizedBox(height: 24),
            PricePanel(price: _c.price, likelyGrade: likely, onFind: _findPrice),
            if (_c.price != null) ...[
              const SizedBox(height: 16),
              _WorthIt(price: _c.price!, grade: likely),
            ],
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menu(String v, IconData i, String t, {bool danger = false}) => PopupMenuItem(
        value: v,
        child: Row(children: [
          Icon(i, size: 20, color: danger ? C.red : C.ink),
          const SizedBox(width: 12),
          Text(t, style: T.body(15, color: danger ? C.red : C.ink, w: FontWeight.w500)),
        ]),
      );
}

/// "Is grading worth it?" from the price gap and a typical grading cost.
class _WorthIt extends StatelessWidget {
  final PriceInfo price;
  final double? grade;
  const _WorthIt({required this.price, required this.grade});
  static const _cost = 25.0;

  @override
  Widget build(BuildContext context) {
    final raw = price.ungraded;
    final graded = price.forGrade(grade);
    if (raw == null || graded == null || grade == null) return const SizedBox.shrink();
    final gain = graded - raw - _cost;
    final good = gain > 0;
    return Panel(
      color: good ? C.greenSoft : C.amberSoft,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(good ? Icons.trending_up_rounded : Icons.trending_flat_rounded, color: good ? C.green : C.amber),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(good ? 'Grading looks worth it' : 'Grading may not pay off', style: T.body(16, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              good
                  ? 'At grade ${fmtGrade(grade)} it could sell for about ${Prices.money(gain)} more than raw, after a typical \$25 grading fee.'
                  : 'At grade ${fmtGrade(grade)} the price gap is smaller than a typical \$25 grading fee.',
              style: T.body(14, color: C.slate),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _FolderPicker extends StatefulWidget {
  final CardItem card;
  const _FolderPicker({required this.card});
  @override
  State<_FolderPicker> createState() => _FolderPickerState();
}

class _FolderPickerState extends State<_FolderPicker> {
  late final Set<String> _in = {...widget.card.folderIds};
  String? _busy;

  Future<void> _toggle(Folder f) async {
    setState(() => _busy = f.id);
    try {
      if (_in.contains(f.id)) {
        await Api.removeFromFolder(widget.card.id, f.id);
        _in.remove(f.id);
      } else {
        await Api.addToFolder(widget.card.id, f.id);
        _in.add(f.id);
      }
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _new() async {
    final name = await askText(context, title: 'New folder', hint: 'e.g. To submit', action: 'Create');
    if (name == null) return;
    try {
      await Api.createFolder(name);
      await Store.i.refresh();
      if (mounted) setState(() {});
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final folders = Store.i.folders;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final f in folders)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.folder_rounded, color: C.blue),
          title: Text(f.name, style: T.body(16, w: FontWeight.w500)),
          trailing: _busy == f.id
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(_in.contains(f.id) ? Icons.check_circle_rounded : Icons.circle_outlined, color: _in.contains(f.id) ? C.blue : C.line),
          onTap: _busy == null ? () => _toggle(f) : null,
        ),
      if (folders.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('No folders yet.', style: T.body(15, color: C.slate))),
      const SizedBox(height: 8),
      GhostButton('New folder', icon: Icons.add_rounded, onTap: _new, color: C.blue),
    ]);
  }
}

/// Full-screen pinch-to-zoom photo.
class ZoomImage extends StatelessWidget {
  final String? url;
  final File? file;
  const ZoomImage({super.key, this.url, this.file});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: InteractiveViewer(
          maxScale: 6,
          child: Center(child: CardImage(url: url, file: file, radius: 0, fit: BoxFit.contain)),
        ),
      );
}
