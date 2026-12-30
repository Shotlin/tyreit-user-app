import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import 'art.dart';
import 'kit.dart';
import 'motion.dart';
import 'theme.dart';

/// The four main places, always in reach on a phone. The bar is the side of a car: one tyre in its wheel arch rolls to
/// the place you choose and picks the picture up into its middle.
class Dock extends StatelessWidget {
  final int at;
  const Dock(this.at, {super.key});
  static const height = 72.0, stops = [('/', 'Home', 'i-home'), ('/shop', 'Shop', 'i-shop'), ('/orders', 'Orders', 'i-orders'), ('/account', 'Account', 'i-account')];

  /// Fires when the place you are already at is pressed: the page goes back to its top.
  static final again = ValueNotifier(0);

  /// Where the tyre stood last, so it rolls on from there on the next page.
  static double _stood = 0;

  /// Paying, logging in and the camera keep one clear way forward.
  static const _without = ['/welcome', '/scan', '/pay', '/checkout', '/login', '/waiting', '/done'];
  static const _shop = ['/shop', '/tyre', '/brands', '/size', '/search', '/saved', '/compare', '/choose', '/cart'], _orders = ['/orders', '/order', '/track'];

  /// Which place a page belongs to; null when it has no bar, or already stands inside a main page.
  static int? of(BuildContext c) {
    if (isWide(c) || MediaQuery.viewInsetsOf(c).bottom > 0) return null;
    final String p;
    try {
      p = GoRouterState.of(c).uri.path;
    } catch (_) {
      return null;
    }
    bool on(List<String> l) => l.any((q) => p == q || p.startsWith('$q/'));
    if (stops.any((s) => s.$1 == p) || on(_without)) return null;
    return on(_shop) ? 1 : on(_orders) ? 2 : 3;
  }

  void _go(BuildContext c, int i) {
    if (GoRouterState.of(c).uri.path == stops[i].$1) {
      Feel.tick();
      again.value++;
      return;
    }
    Feel.tick();
    Feel.play('roll', .3);
    c.go(stops[i].$1);
  }

  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final low = MediaQuery.paddingOf(context).bottom, going = s.orders.where((o) => o.subs.any((x) => x.status == SubStatus.active && x.stage != Stage.completed && x.stage != Stage.done)).length, from = _stood;
        _stood = at.toDouble();
        return SizedBox(
            height: height + low,
            child: LayoutBuilder(builder: (_, b) {
              final cell = (b.maxWidth - 20) / 4;
              return Spring(
                  from: from, to: at.toDouble(), spring: const SpringDescription(mass: 1, stiffness: 150, damping: 19.5),
                  builder: (context, v, _) {
                    final x = 10 + cell * (v + .5);
                    return Stack(clipBehavior: Clip.none, children: [
                      Positioned.fill(child: WithArt(const ['tyre-side'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _Arch(k, x, im[0]))))),
                      for (final (i, d) in stops.indexed) () {
                        // 1 = the tyre is right here
                        final near = (1 - (v - i).abs()).clamp(0.0, 1.0), up = ease(near), on = i == at, ride = Offset((v - i).clamp(-1.0, 1.0) * cell * up, 0);
                        return Positioned(
                            left: 10 + cell * i, top: 0, width: cell, height: height,
                            child: Tap(
                                onTap: () => _go(context, i), label: t(d.$2), selected: on, squash: .9, radius: BorderRadius.circular(20),
                                child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                                  Positioned(top: mix(8, 0, up), child: Transform.translate(offset: ride, child: Transform.scale(scale: 1 + math.sin(up * math.pi) * .12, child: SizedBox(width: 46, height: mix(36, 32, up), child: Center(child: Pic(d.$3, h: mix(35, 26, up), cache: 110)))))),
                                  if (i == 2 && going > 0) Positioned(top: mix(4, -9, up), left: cell / 2 + mix(11, 16, up) + ride.dx, child: ExcludeSemantics(child: Container(height: 20, constraints: const BoxConstraints(minWidth: 20), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 5), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.maroon, width: 2)), child: Text('$going', style: ts(11.5, w: 800, c: C.white, h: 1))))),
                                  Positioned(bottom: 7, left: 0, right: 0, child: Text(t(d.$2), maxLines: 1, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: ts(13.5, w: on ? 800 : 650, h: 1.1, c: Color.lerp(C.butter, C.marigold, up)))),
                                ])));
                      }(),
                    ]);
                  });
            }));
      });
}

class _Arch extends CustomPainter {
  final ValueListenable<double> k;
  final double x;
  final ui.Image tyre;
  _Arch(this.k, this.x, this.tyre) : super(repaint: k);
  static const r = 28.0, mid = 16.0;
  @override
  void paint(Canvas c, Size s) {
    // The edge of the bodywork swells over the wheel and travels with it
    final edge = Path()
      ..moveTo(-60, 0)
      ..lineTo(x - 50, 0)
      ..cubicTo(x - 34, 0, x - 32, -18, x, -18)
      ..cubicTo(x + 32, -18, x + 34, 0, x + 50, 0)
      ..lineTo(s.width + 60, 0);
    final body = Path.from(edge)
      ..lineTo(s.width + 60, s.height)
      ..lineTo(-60, s.height)
      ..close();
    c.save();
    c.clipRect(Rect.fromLTRB(0, -30, s.width, s.height));
    c.drawPath(body.shift(const Offset(0, -4)), Paint()
      ..color = const Color(0x334B0D16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawPath(body, Paint()..color = C.maroon);
    c.drawPath(edge.shift(const Offset(0, 1.5)), Paint()
      ..color = C.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    c.restore();
    final o = Offset(x, mid);
    c.drawCircle(o, r + 2, Paint()..color = const Color(0xFF24060B));
    c.save();
    c.translate(o.dx, o.dy);
    // Rolls exactly as far as it travels, and never quite stands still
    c.rotate(x / r + k.value * .8);
    drawPic(c, tyre, Rect.fromCircle(center: Offset.zero, radius: r));
    c.restore();
    c.drawCircle(o, r * .68, Paint()..color = C.butter);
  }

  @override
  bool shouldRepaint(_Arch o) => o.x != x || o.tyre != tyre;
}
