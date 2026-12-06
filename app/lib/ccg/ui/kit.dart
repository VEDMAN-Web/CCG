import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 3)));
}

/// Main call to action. Shows a spinner while [busy].
class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy;
  final bool light;
  const PrimaryButton(this.label, {super.key, this.icon, this.onTap, this.busy = false, this.light = false});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    final bg = light ? C.white : C.blue;
    final fg = light ? C.blue : C.white;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: enabled || busy ? 1 : 0.45,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onTap!();
                }
              : null,
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Center(
              child: busy
                  ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 10)],
                      Text(label, style: T.body(16, color: fg, w: FontWeight.w600)),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  const GhostButton(this.label, {super.key, this.icon, this.onTap, this.color = C.ink});

  @override
  Widget build(BuildContext context) => Material(
        color: C.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, color: color, size: 20), const SizedBox(width: 10)],
              Text(label, style: T.body(16, color: color, w: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

/// White rounded surface.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color = C.white});

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: C.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Round grade badge: number in a coloured ring.
class GradeBadge extends StatelessWidget {
  final double? grade;
  final double size;
  const GradeBadge(this.grade, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final g = grade;
    final color = g == null ? C.mute : C.grade(g);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: g == null ? C.canvas : C.gradeSoft(g),
        border: Border.all(color: color, width: size > 60 ? 3 : 2),
      ),
      alignment: Alignment.center,
      child: Text(
        g == null ? '–' : (g == g.roundToDouble() ? g.toStringAsFixed(0) : g.toStringAsFixed(1)),
        style: T.display(size * 0.38, color: color),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;
  final IconData? icon;
  const Pill(this.text, {super.key, this.color = C.blue, this.bg = C.blueSoft, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(text, style: T.body(12, color: color, w: FontWeight.w600, height: 1.1)),
        ]),
      );
}

/// Card picture from the network or a file, with a soft placeholder.
class CardImage extends StatelessWidget {
  final String? url;
  final File? file;
  final double radius;
  final BoxFit fit;
  const CardImage({super.key, this.url, this.file, this.radius = 12, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          color: C.blueSoft,
          alignment: Alignment.center,
          child: const Icon(Icons.style_rounded, color: C.blue, size: 28),
        );
    Widget child;
    if (file != null) {
      child = Image.file(file!, fit: fit);
    } else if ((url ?? '').isNotEmpty) {
      child = CachedNetworkImage(
        imageUrl: url!,
        fit: fit,
        placeholder: (_, __) => placeholder(),
        errorWidget: (_, __, ___) => placeholder(),
        fadeInDuration: const Duration(milliseconds: 200),
      );
    } else {
      child = placeholder();
    }
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: C.blueSoft, shape: BoxShape.circle),
            child: Icon(icon, color: C.blue, size: 32),
          ),
          const SizedBox(height: 18),
          Text(title, style: T.display(20), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(message, style: T.body(15, color: C.slate), textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 22), action!],
        ]),
      );
}

/// Grey shimmer-free loading block (soft pulse).
class Skeleton extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;
  const Skeleton({super.key, required this.height, this.width, this.radius = 14});
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
        child: Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(widget.radius)),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(child: Text(text, style: T.display(18))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Bottom sheet with a grab handle and title.
Future<R?> showSheet<R>(BuildContext context, {required String title, required Widget child}) {
  return showModalBottomSheet<R>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(9))),
          ),
          const SizedBox(height: 18),
          Text(title, style: T.display(22)),
          const SizedBox(height: 16),
          child,
        ]),
      ),
    ),
  );
}

Future<bool> confirm(BuildContext context,
    {required String title, required String message, required String action, bool danger = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: T.display(20)),
      content: Text(message, style: T.body(15, color: C.slate)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: T.body(15, color: C.slate, w: FontWeight.w600))),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action, style: T.body(15, color: danger ? C.red : C.blue, w: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Ask for a short piece of text (names).
Future<String?> askText(BuildContext context, {required String title, String initial = '', String hint = '', String action = 'Save'}) {
  final c = TextEditingController(text: initial);
  return showSheet<String>(
    context,
    title: title,
    child: StatefulBuilder(
      builder: (ctx, setState) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: hint),
          onChanged: (_) => setState(() {}),
          onSubmitted: (v) => v.trim().isEmpty ? null : Navigator.pop(ctx, v.trim()),
        ),
        const SizedBox(height: 16),
        PrimaryButton(action, onTap: c.text.trim().isEmpty ? null : () => Navigator.pop(ctx, c.text.trim())),
      ]),
    ),
  );
}

/// Simple fade + slide in for list items.
class Appear extends StatelessWidget {
  final Widget child;
  final int index;
  const Appear({super.key, required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 320 + (index.clamp(0, 8) * 45)),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: c)),
        child: child,
      );
}
