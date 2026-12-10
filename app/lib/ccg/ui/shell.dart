import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/session.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'collection.dart';
import 'home.dart';
import 'prices.dart';
import 'profile.dart';
import 'scan_flow.dart';

/// Main app frame: four tabs and the scan button in the middle.
class Shell extends StatefulWidget {
  const Shell({super.key});
  static final tab = ValueNotifier<int>(0);
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  @override
  void initState() {
    super.initState();
    Shell.tab.value = 0;
    if (Session.isLoggedIn) Store.i.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Shell.tab,
      builder: (context, tab, _) => PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Shell.tab.value = 0;
        },
        child: Scaffold(
          body: IndexedStack(index: tab, children: const [HomeTab(), CollectionTab(), PricesTab(), ProfileTab()]),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          floatingActionButton: MediaQuery.viewInsetsOf(context).bottom > 0 ? null : _ScanFab(onTap: () => startScan(context)),
          bottomNavigationBar: _NavBar(tab: tab, onTap: (i) {
            HapticFeedback.selectionClick();
            Shell.tab.value = i;
          }),
        ),
      ),
    );
  }
}

class _ScanFab extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanFab({required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: GestureDetector(
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: C.blue,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: C.blue.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: const Icon(Icons.document_scanner_rounded, color: C.white, size: 30),
          ),
        ),
      );
}

class _NavBar extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTap;
  const _NavBar({required this.tab, required this.onTap});

  @override
  Widget build(BuildContext context) {
    Widget item(int i, IconData icon, IconData active, String label) {
      final on = tab == i;
      return Expanded(
        child: InkResponse(
          onTap: () => onTap(i),
          radius: 36,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedScale(
              scale: on ? 1.08 : 1,
              duration: const Duration(milliseconds: 180),
              child: Icon(on ? active : icon, color: on ? C.blue : C.mute, size: 25),
            ),
            const SizedBox(height: 4),
            Text(label, style: T.body(11.5, color: on ? C.blue : C.mute, w: on ? FontWeight.w700 : FontWeight.w500, height: 1)),
          ]),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(color: C.white, border: Border(top: BorderSide(color: C.line))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: [
            item(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
            item(1, Icons.grid_view_outlined, Icons.grid_view_rounded, 'Collection'),
            const SizedBox(width: 72),
            item(2, Icons.sell_outlined, Icons.sell_rounded, 'Prices'),
            item(3, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
          ]),
        ),
      ),
    );
  }
}
