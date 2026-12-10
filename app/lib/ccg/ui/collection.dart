import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/prices.dart';
import '../core/session.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'auth.dart';
import 'card_detail.dart';
import 'kit.dart';
import 'scan_flow.dart';

enum _Sort { newest, grade, value, name }

class CollectionTab extends StatefulWidget {
  const CollectionTab({super.key});
  @override
  State<CollectionTab> createState() => _CollectionTabState();
}

class _CollectionTabState extends State<CollectionTab> {
  String _filter = 'all'; // all | fav | <folderId>
  String _q = '';
  _Sort _sort = _Sort.newest;

  List<CardItem> _visible(List<CardItem> all) {
    var list = all.where((c) {
      if (_filter == 'fav' && !c.favorite) return false;
      if (_filter != 'all' && _filter != 'fav' && !c.folderIds.contains(_filter)) return false;
      if (_q.isNotEmpty && !c.displayName.toLowerCase().contains(_q.toLowerCase())) return false;
      return true;
    }).toList();
    double value(CardItem c) => c.price?.forGrade(c.grade) ?? c.price?.ungraded ?? -1;
    switch (_sort) {
      case _Sort.newest:
        break;
      case _Sort.grade:
        list.sort((a, b) => (b.grade ?? 0).compareTo(a.grade ?? 0));
      case _Sort.value:
        list.sort((a, b) => value(b).compareTo(value(a)));
      case _Sort.name:
        list.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    }
    return list;
  }

  Future<void> _newFolder() async {
    final name = await askText(context, title: 'New folder', hint: 'e.g. To submit', action: 'Create');
    if (name == null) return;
    try {
      await Api.createFolder(name);
      await Store.i.refresh();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _folderMenu(Folder f) async {
    final choice = await showSheet<String>(context, title: f.name, child: Column(children: [
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.edit_outlined), title: const Text('Rename'), onTap: () => Navigator.pop(context, 'rename')),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.delete_outline_rounded, color: C.red),
        title: Text('Delete folder', style: T.body(16, color: C.red)),
        subtitle: const Text('Cards stay in your collection.'),
        onTap: () => Navigator.pop(context, 'delete'),
      ),
    ]));
    try {
      if (choice == 'rename' && mounted) {
        final name = await askText(context, title: 'Rename folder', initial: f.name);
        if (name != null) await Api.renameFolder(f.id, name);
      } else if (choice == 'delete') {
        await Api.deleteFolder(f.id);
        if (_filter == f.id) setState(() => _filter = 'all');
      }
      await Store.i.refresh();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.i,
      builder: (context, _) {
        if (!Session.isLoggedIn) {
          return SafeArea(
            child: Center(
              child: EmptyState(
                icon: Icons.collections_bookmark_outlined,
                title: 'Your collection lives here',
                message: 'Sign in to save graded cards, sort them into folders and track their value.',
                action: SizedBox(width: 220, child: PrimaryButton('Sign in', onTap: () async {
                  await askToSignIn();
                })),
              ),
            ),
          );
        }
        final s = Store.i;
        final cards = _visible(s.cards);
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: s.refresh,
            child: CustomScrollView(slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Collection', style: T.display(30)),
                        Text('${s.cards.length} ${s.cards.length == 1 ? 'card' : 'cards'}${s.estimatedValue > 0 ? ' · ${Prices.money(s.estimatedValue)} est.' : ''}',
                            style: T.body(14, color: C.slate)),
                      ]),
                    ),
                    PopupMenuButton<_Sort>(
                      tooltip: 'Sort',
                      initialValue: _sort,
                      color: C.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      icon: const Icon(Icons.sort_rounded),
                      onSelected: (v) => setState(() => _sort = v),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: _Sort.newest, child: Text('Newest first')),
                        PopupMenuItem(value: _Sort.grade, child: Text('Highest grade')),
                        PopupMenuItem(value: _Sort.value, child: Text('Highest value')),
                        PopupMenuItem(value: _Sort.name, child: Text('Name A–Z')),
                      ],
                    ),
                  ]),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                  child: TextField(
                    onChanged: (v) => setState(() => _q = v),
                    decoration: const InputDecoration(hintText: 'Search your cards', prefixIcon: Icon(Icons.search_rounded, color: C.mute)),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      _chip('All', 'all'),
                      _chip('Favorites', 'fav', icon: Icons.star_rounded),
                      for (final f in s.folders) _chip('${f.name} · ${f.count}', f.id, icon: Icons.folder_rounded, onLong: () => _folderMenu(f)),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 18, color: C.blue),
                          label: Text('New folder', style: T.body(14, color: C.blue, w: FontWeight.w600)),
                          backgroundColor: C.white,
                          side: const BorderSide(color: C.line),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onPressed: _newFolder,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (s.loading && !s.loaded)
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.62,
                    children: List.generate(4, (_) => const Skeleton(height: 260, radius: 18)),
                  ),
                )
              else if (s.error != null && s.cards.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(icon: Icons.wifi_off_rounded, title: "Couldn't load your cards", message: s.error!, action: GhostButton('Try again', onTap: s.refresh)),
                )
              else if (cards.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: s.cards.isEmpty
                      ? EmptyState(
                          icon: Icons.document_scanner_outlined,
                          title: 'No cards yet',
                          message: 'Grade your first card and save it here.',
                          action: SizedBox(width: 220, child: PrimaryButton('Scan a card', onTap: () => startScan(context))),
                        )
                      : const EmptyState(icon: Icons.filter_alt_off_outlined, title: 'Nothing here', message: 'No cards match this filter yet.'),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  sliver: SliverGrid.builder(
                    itemCount: cards.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 16, crossAxisSpacing: 14, childAspectRatio: 0.6),
                    itemBuilder: (_, i) => Appear(index: i, child: _Tile(card: cards[i])),
                  ),
                ),
            ]),
          ),
        );
      },
    );
  }

  Widget _chip(String label, String id, {IconData? icon, VoidCallback? onLong}) {
    final on = _filter == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onLongPress: onLong,
        child: ChoiceChip(
          selected: on,
          showCheckmark: false,
          avatar: icon == null ? null : Icon(icon, size: 16, color: on ? C.white : C.slate),
          label: Text(label, style: T.body(14, color: on ? C.white : C.ink, w: FontWeight.w600)),
          selectedColor: C.ink,
          backgroundColor: C.white,
          side: BorderSide(color: on ? C.ink : C.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onSelected: (_) => setState(() => _filter = id),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final CardItem card;
  const _Tile({required this.card});
  @override
  Widget build(BuildContext context) {
    final value = card.price?.forGrade(card.grade) ?? card.price?.ungraded;
    return GestureDetector(
      onTap: () => Get.to(() => CardDetail(card: card)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Stack(fit: StackFit.expand, children: [
            Hero(tag: 'card-${card.id}-0', child: CardImage(url: card.frontUrl, radius: 16)),
            Positioned(right: 8, top: 8, child: GradeBadge(card.grade, size: 40)),
            if (card.favorite) const Positioned(left: 8, top: 8, child: Icon(Icons.star_rounded, color: C.amber, size: 24)),
          ]),
        ),
        const SizedBox(height: 8),
        Text(card.displayName, style: T.body(14, w: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(value == null ? 'No price yet' : Prices.money(value), style: T.body(13, color: value == null ? C.mute : C.slate)),
      ]),
    );
  }
}
