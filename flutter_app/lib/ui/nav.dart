import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import 'dock.dart';
import 'icons.dart';
import 'kit.dart';
import 'logo.dart';
import 'motion.dart';
import 'theme.dart';

/// Where the last press happened. The next page grows out of it.
class Origin {
  static Rect? last;
  static final _of = <LocalKey, Rect?>{};
  static Rect? take(LocalKey k) {
    if (_of.containsKey(k)) return _of[k];
    if (_of.length > 40) _of.clear();
    final r = _of[k] = last;
    last = null;
    return r;
  }
}

class Go {
  static const tabs = ['/', '/shop', '/orders', '/account'];
  static void to(BuildContext c, String path) => tabs.contains(path) ? c.go(path) : c.push(path);
  static void swap(BuildContext c, String path) => c.canPop() ? c.pushReplacement(path) : c.go(path);
  static void back(BuildContext c) => c.canPop() ? c.pop() : c.go('/');
}

/// The page opens as a window cut around the thing you pressed.
Page<void> grow(GoRouterState s, Widget child) {
  final from = Origin.take(s.pageKey);
  return CustomTransitionPage(
      key: s.pageKey, child: child, transitionDuration: Duration(milliseconds: calm() ? 0 : 520), reverseTransitionDuration: Duration(milliseconds: calm() ? 0 : 340),
      transitionsBuilder: (c, a, b, k) {
        final under = CurvedAnimation(parent: b, curve: Curves.easeOutCubic);
        return AnimatedBuilder(
            animation: Listenable.merge([a, b]),
            child: k,
            builder: (_, k) {
              final size = MediaQuery.sizeOf(c), v = a.status == AnimationStatus.reverse ? Curves.easeInOutCubic.transform(a.value) : Curves.easeOutQuart.transform(a.value);
              if (a.isCompleted && b.value == 0) return k!;
              final r0 = from ?? Rect.fromLTWH(0, size.height, size.width, size.height * .4), r = Rect.lerp(r0, Offset.zero & size, v)!;
              return Transform.scale(scale: 1 - under.value * .05, child: ClipRRect(clipper: _Win(RRect.fromRectAndRadius(r, Radius.circular(28 * (1 - v)))), child: Opacity(opacity: (a.value * 5).clamp(0, 1), child: Transform.translate(offset: Offset(0, from == null ? 0 : (1 - v) * math.min(60, r0.top * .12)), child: k))));
            });
      });
}

class _Win extends CustomClipper<RRect> {
  final RRect r;
  _Win(this.r);
  @override
  RRect getClip(Size s) => r;
  @override
  bool shouldReclip(_Win o) => o.r != r;
}

/// Four main pages. Each keeps its place while the others are open; the bar at the bottom and the side menu move between them.
class Shell extends StatelessWidget {
  final StatefulNavigationShell nav;
  const Shell(this.nav, {super.key});
  @override
  Widget build(BuildContext context) => PopScope(
      canPop: nav.currentIndex == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) nav.goBranch(0);
      },
      child: Scaffold(backgroundColor: nav.currentIndex == 0 ? C.maroon : C.butter, body: nav, bottomNavigationBar: isWide(context) || MediaQuery.viewInsetsOf(context).bottom > 0 ? null : Dock(nav.currentIndex)));
}

/// Fades and slides the new tab in while the old one keeps its state offstage.
class TabStack extends StatelessWidget {
  final int index;
  final List<Widget> children;
  const TabStack({super.key, required this.index, required this.children});
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        for (var i = 0; i < children.length; i++)
          Offstage(offstage: i != index, child: TickerMode(enabled: i == index, child: Spring(to: i == index ? 1 : 0, spring: Springs.soft, builder: (_, v, k) => v > .995 ? k! : Opacity(opacity: v.clamp(0, 1), child: Transform.translate(offset: Offset(0, (1 - v) * 34), child: k)), child: children[i]))),
      ]);
}

/// Header of the website next to the side bar: search first, then language and cart.
class WebTop extends StatelessWidget {
  const WebTop({super.key});
  @override
  Widget build(BuildContext context) => Watch((c, s) => Container(
      color: C.butter, height: 78, padding: EdgeInsets.symmetric(horizontal: gutter(context)),
      child: DefaultTextStyle(
          style: ts(17, c: C.maroon),
          child: Row(children: [
            Tap(onTap: () => context.go('/'), label: 'Tyre It', child: const Logo(h: 42)),
            const SizedBox(width: 30),
            Expanded(
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Tap(onTap: () => Go.to(context, '/search'), label: t('Search by size, brand or car'), radius: BorderRadius.circular(24), child: Container(height: 48, padding: const EdgeInsets.symmetric(horizontal: 18), decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(24)), child: Row(children: [const Ico('search', s: 21), const SizedBox(width: 10), Expanded(child: Text(t('Size, brand or car'), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(16, w: 550, c: C.mute)))])))))),
            const SizedBox(width: 16),
            Tap(onTap: () { Feel.tick(); s.set((s) => s.lang = s.lang == 'en' ? 'hi' : 'en'); }, label: t('Language'), child: Padding(padding: const EdgeInsets.all(12), child: Text(s.lang == 'en' ? 'हिंदी' : 'English', style: ts(17, w: 700)))),
            const SizedBox(width: 8),
            const CartBtn(),
          ]))));
}
