import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/motion.dart';
import '../ui/rigs.dart';
import '../ui/theme.dart';
import '../ui/walk.dart';

Paint _pen(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// A slow sun with rays that breathe.
void drawSun(Canvas c, Offset o, double r, double s, Color col, {double disc = .32, double ray = .3}) {
  c.drawCircle(o, r, Paint()..color = col.withValues(alpha: disc));
  final p = _pen(col.withValues(alpha: ray), r * .075);
  for (var i = 0; i < 14; i++) {
    final a = i * math.pi / 7 + s * .13, l = r * (1.16 + .04 * math.sin(s * 2 + i));
    c.drawLine(o + Offset.fromDirection(a, l), o + Offset.fromDirection(a, l + r * .18), p);
  }
}

void drawLane(Canvas c, Rect r, double x, {Color road = C.maroon, Color dash = C.marigold}) {
  c.drawRect(r, Paint()..color = road);
  for (var q = -(x % 52) - 52; q < r.width; q += 52) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + q, r.top + r.height * .5 - 2, 28, 4), const Radius.circular(2)), Paint()..color = dash);
  }
}

/// ------------------------------------------------------------------ Shop banner: five tyres take turns on the stage, or the chosen one stays
class ShopStage extends StatelessWidget {
  final String? brand;
  final Color bg;
  final double size, right, bottom;
  const ShopStage({super.key, this.brand, required this.bg, required this.size, this.right = 0, this.bottom = 0});
  static const each = 3.4;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (_, b) => Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned.fill(child: Live(builder: (_, k) => CustomPaint(painter: _ShopFloor(k, Offset(b.maxWidth - right - size / 2, b.maxHeight - bottom - size * .5), size * .56, C.ink(bg) == C.maroon ? C.butter : C.white)))),
            Clock(builder: (context, k) {
              final n = brand != null ? brands.indexWhere((x) => x.id == brand) : (k / each).floor() % brands.length, q = calm() ? 1.6 : brand != null ? math.min(k, each * .5) : k % each, inn = back(seg(q, 0, .75)), off = brand != null ? 0.0 : math.pow(seg(q, each - .45, each), 2).toDouble(), x = (1 - inn) * (size + right + 40) + off * -(size * .9), o = 1 - off;
              return Positioned(
                  right: right - x, bottom: bottom,
                  child: Opacity(
                      opacity: o.clamp(0, 1),
                      child: Transform.rotate(angle: x / size * 1.4, child: SeqView(Seq(brands[n].id, spinFrames, width: seqWidth(context, size, 640), reach: 4), at: spinFrame(.3 + k * .11), w: size, h: size, filter: brands[n].id == 'mrf' || brand == 'bridgestone' ? brighter : null))));
            }),
          ]));
}

class _ShopFloor extends CustomPainter {
  final ValueListenable<double> k;
  final Offset o;
  final double r;
  final Color col;
  _ShopFloor(this.k, this.o, this.r, this.col) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) {
    drawSun(c, o, r, k.value * 1.4, col, disc: .34, ray: .55);
    drawLane(c, Rect.fromLTRB(0, s.height - 26, s.width, s.height), k.value * 46);
  }

  @override
  bool shouldRepaint(_ShopFloor x) => x.o != o || x.col != col || x.r != r;
}

/// ------------------------------------------------------------------ One order as a moving street
class OrderFilm extends StatelessWidget {
  final Service service;
  final int stage;
  final bool moving;
  final Vehicle v;
  const OrderFilm({super.key, required this.service, required this.stage, required this.moving, required this.v});
  @override
  Widget build(BuildContext context) => WithArt(switch (service) { Service.showroom => [v.img, 'showroom', 'tyre-side', 'strip-city', 'w-fitter'], Service.pickup => [v.img, 'strip-city', 'n-lamp', 'n-tree', 'w-driver'], Service.delivery => const ['van', 'strip-fort', 'n-lamp', 'n-tree', 'w-courier'] }, builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _OrderP(k, im, service, stage, moving, v))));
}

class _OrderP extends CustomPainter {
  final ValueListenable<double> k;
  final List<ui.Image> im;
  final Service service;
  final int stage;
  final bool moving;
  final Vehicle v;
  _OrderP(this.k, this.im, this.service, this.stage, this.moving, this.v) : super(repaint: k);
  void _stand(Canvas c, String who, ui.Image a, Offset feet, double h, double s) {
    final r = rigs[who]!, z = Size(r.size.width * h / r.size.height, h), sole = r.a.sole / r.size.height * h;
    drawShade(c, feet, z.width * .55);
    c.save();
    c.translate(feet.dx - z.width / 2, feet.dy - sole);
    WalkPainter(r, a, math.sin(s * 1.4) * 1.5, stop: 1).paint(c, z);
    c.restore();
  }

  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 2.0 : k.value, shop = service == Service.showroom, floor = z.height - 34, x = moving ? s * 120 : 0.0, wide = z.width > 620;
    drawSun(c, Offset(z.width * .74, floor - z.height * .42), z.height * .24, s, C.butter);
    if (shop) {
      drawStrip(c, im[3], Rect.fromLTWH(0, floor - 98, z.width, 92), 160, o: .75, f: const ColorFilter.mode(Color(0x66E0301E), BlendMode.srcATop));
    } else {
      drawStrip(c, im[1], Rect.fromLTWH(0, floor - 104, z.width, 98), x * .3 + 120, o: .85, f: ColorFilter.mode(service == Service.pickup ? const Color(0x55FFB52E) : const Color(0x6613794A), BlendMode.srcATop));
      for (var i = ((x - 200) / 260).floor(); i * 260 - x < z.width; i++) {
        final a = im[i.isEven ? 2 : 3], h = i.isEven ? 150.0 : 128.0;
        drawPic(c, a, Rect.fromLTWH(i * 260 - x + 60, floor - 8 - h, h * a.width / a.height, h));
      }
    }
    drawLane(c, Rect.fromLTRB(0, floor - 8, z.width, z.height), x);
    if (shop) {
      final bw = math.min(z.width * .74, 430.0), r = Rect.fromLTWH(z.width - bw * .86, floor - 8 - bw / shopAspect, bw, bw / shopAspect);
      drawShop(c, im[1], im[2], r, s * 1.7);
      final cw = math.min(z.width * .46, 260.0), ch = cw / v.ar, pos = stage >= 5 ? z.width * .62 : stage >= 3 ? z.width * .3 : z.width * (.02 + stage * .05), go = out(seg(s, .2, 1.8)), cx = pos - (1 - go) * (cw + pos + 20);
      drawShade(c, Offset(cx + cw / 2, floor + 12), cw * .9, .3);
      c.save();
      c.translate(cx, floor + 12 - ch);
      CarPainter(im[0], v, turn: cx / (v.wheels[0].$3 * cw)).paint(c, Size(cw, ch));
      c.restore();
      return;
    }
    final van_ = service == Service.delivery, ar = van_ ? van.ar : v.ar, cw = math.min(z.width * (van_ ? .56 : .6), wide ? 420.0 : 250.0), ch = cw / ar, go = out(seg(s, .1, 1.7)), rest = z.width * (wide ? .5 : .36), cx = rest - (1 - go) * (cw + rest + 20) + (moving ? math.sin(s * .8) * 6 : 0), bump = moving ? math.sin(s * 17) * .7 : 0.0;
    drawShade(c, Offset(cx + cw / 2, floor + 12), cw * .92, .3);
    if (moving) {
      for (var i = 0; i < 3; i++) {
        final f = (s * .9 + i / 3) % 1, y = floor + 12 - ch * (.3 + i * .2);
        c.drawLine(Offset(cx - 10 - f * 60, y), Offset(cx - 30 - f * 60 - 22 * (1 - f), y), _pen(C.white.withValues(alpha: .8 * math.sin(f * math.pi)), 3.2));
      }
    }
    c.save();
    c.translate(cx, floor + 12 - ch + bump);
    if (van_) {
      drawVan(c, im[0], cw, roll: x + cx, spin: s * 1.7);
    } else {
      CarPainter(im[0], v, turn: (x + cx) / (v.wheels[0].$3 * cw)).paint(c, Size(cw, ch));
    }
    c.restore();
    if (!moving && s > 1.6) _stand(c, van_ ? 'courier' : 'driver', im[4], Offset(cx + cw * .96, floor + 18), math.min(ch * 1.35, z.height * .62), s);
  }

  @override
  bool shouldRepaint(_OrderP o) => o.stage != stage || o.moving != moving || o.im != im || o.v != v;
}

/// Six stops on a road; the tyre has rolled as far as the order has come.
class StageLine extends StatelessWidget {
  final int at;
  final Color ink;
  const StageLine(this.at, {super.key, this.ink = C.maroon});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
        final w = b.maxWidth - 34;
        return SizedBox(
            height: 34,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(left: 14, right: 14, top: 14, height: 6, child: DecoratedBox(decoration: BoxDecoration(color: ink.withValues(alpha: .2), borderRadius: BorderRadius.circular(3)))),
              Spring(from: 0, to: w * at / 5, spring: Springs.slow, delay: const Duration(milliseconds: 260), builder: (_, x, _) => Positioned(left: 14, top: 14, height: 6, width: math.max(0, x + 3), child: DecoratedBox(decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(3))))),
              for (var i = 0; i < 6; i++) Positioned(left: 17 + w * i / 5 - 6, top: 11, child: Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: i <= at ? ink : Color.lerp(ink, C.butter, .7)))),
              Spring(from: 0, to: w * at / 5, spring: Springs.slow, delay: const Duration(milliseconds: 260), builder: (_, x, _) => Positioned(left: x, top: 0, child: Container(width: 34, height: 34, padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, color: C.butter), child: Live(builder: (_, k) => AnimatedBuilder(animation: k, builder: (_, p) => Transform.rotate(angle: x / 17 + k.value * 1.4, child: p), child: const Pic('tyre-side', w: 30, h: 30, cache: 90)))))),
            ]));
      });
}

/// ------------------------------------------------------------------ Service bay: every job you tick starts happening on the lift
class LiftFilm extends StatelessWidget {
  final Vehicle v;
  final Set<String> on;
  const LiftFilm(this.v, this.on, {super.key});
  @override
  Widget build(BuildContext context) => Spring(
      to: on.isEmpty ? 0 : 1, spring: const SpringDescription(mass: 1, stiffness: 46, damping: 12),
      builder: (_, up, _) => Spring(
          to: on.contains('balancing') ? 1 : 0, spring: Springs.slow,
          builder: (_, bal, _) => Spring(
              to: on.contains('alignment') ? 1 : 0, spring: Springs.slow,
              builder: (_, ali, _) => Spring(to: on.contains('nitrogen') ? 1 : 0, spring: Springs.slow, builder: (_, nit, _) => WithArt([v.img, 'i-check', 'i-tools'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _Lift(k, v, im, up, bal, ali, nit, [t('spins true'), t('straight ahead'), t('topped up')]))))))));
}

class _Lift extends CustomPainter {
  final ValueListenable<double> k;
  final Vehicle v;
  final List<ui.Image> im;
  final double up, bal, ali, nit;
  final List<String> say;
  _Lift(this.k, this.v, this.im, this.up, this.bal, this.ali, this.nit, this.say) : super(repaint: k);
  static double _spin = 0, _last = 0;
  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 1.0 : k.value, dt = (s - _last).clamp(0.0, .05);
    _last = s;
    _spin += dt * bal * 16;
    final floor = z.height - 40, cw = math.min(z.width * .74, 460.0), ch = cw / v.ar, cx = (z.width - cw) / 2, rise = up * ch * .42 + (up > .1 ? math.sin(s * 2) * .8 : 0), base = floor + 8 - rise, r = v.wheels[0].$3 * cw;
    drawSun(c, Offset(z.width / 2, floor - ch * .72), ch * .72, s, C.butter);
    drawLane(c, Rect.fromLTRB(0, floor - 10, z.width, z.height), 0);
    // Two posts with warning stripes, the arms follow the car
    for (final d in const [0, 1]) {
      final x = d == 0 ? cx - 20 : cx + cw + 8, h = ch * 1.42 * (.35 + .65 * up), p = RRect.fromRectAndRadius(Rect.fromLTWH(x, floor - h, 13, h), const Radius.circular(5));
      c.drawRRect(p, Paint()..color = C.red);
      c.save();
      c.clipRRect(p);
      for (var y = floor - h - 20; y < floor; y += 22) {
        c.drawPath(Path()..addPolygon([Offset(x - 2, y + 14), Offset(x + 15, y), Offset(x + 15, y + 9), Offset(x - 2, y + 23)], true), Paint()..color = C.rubber);
      }
      c.restore();
    }
    if (up > .02) c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 14, base - ch * .17, cw + 28, 7), const Radius.circular(4)), Paint()..color = C.redDeep.withValues(alpha: up.clamp(0, 1)));
    drawShade(c, Offset(z.width / 2, floor + 9), cw * (.92 - .2 * up), .25);
    c.save();
    c.translate(cx, base - ch);
    CarPainter(im[0], v, turn: _spin).paint(c, Size(cw, ch));
    c.restore();
    for (final (i, w) in v.wheels.indexed) {
      final o = Offset(cx + w.$1 * cw, base - ch + w.$2 * ch);
      if (bal > .02) {
        for (var q = 0; q < 3; q++) {
          c.drawArc(Rect.fromCircle(center: o, radius: r * (1.25 + q * .16)), s * 9 + q * 2.1, 1.0, false, _pen(C.white.withValues(alpha: .8 * bal.clamp(0, 1)), 3));
        }
      }
      if (nit > .02) {
        for (var q = 0; q < 7; q++) {
          final f = (s * .7 + q / 7) % 1, a = -math.pi / 2 + (q - 3) * .28;
          c.drawCircle(o + Offset.fromDirection(a, r * (1.1 + f * 1.1)), (3 + q % 3 * 1.6) * (1 - f * .6), Paint()..color = C.mint.withValues(alpha: nit.clamp(0, 1) * (1 - f)));
        }
      }
      if (ali > .02 && i == 1) {
        final e = Offset(z.width + 10, o.dy), b = .55 + .45 * math.sin(s * 7).abs();
        c.drawLine(o, Offset.lerp(o, e, ali.clamp(0, 1))!, _pen(C.red.withValues(alpha: .3 * b), 11));
        c.drawLine(o, Offset.lerp(o, e, ali.clamp(0, 1))!, _pen(C.red, 3));
        c.drawCircle(o, 6, Paint()..color = C.red);
      }
      if (ali > .02 && i == 0) {
        c.drawLine(o, Offset.lerp(o, Offset(cx + v.wheels[1].$1 * cw, base - ch + v.wheels[1].$2 * ch), ali.clamp(0, 1))!, _pen(C.red, 3));
        c.drawCircle(o, 6, Paint()..color = C.red);
      }
    }
    if (nit > .02) {
      final h = ch * .72 * nit.clamp(0, 1.1), a = im[1];
      drawPic(c, a, Rect.fromLTWH(cx + cw * .42, floor + 12 - h, h * a.width / a.height, h));
    }
  }

  @override
  bool shouldRepaint(_Lift o) => o.up != up || o.bal != bal || o.ali != ali || o.nit != nit || o.v != v;
}

/// ------------------------------------------------------------------ Our own car on our own street, for headers
class DriveBy extends StatelessWidget {
  final Vehicle v;
  final String strip;
  final Color tint;
  const DriveBy(this.v, {super.key, this.strip = 'strip-fort', this.tint = const Color(0x55E0301E)});
  @override
  Widget build(BuildContext context) => WithArt([v.img, strip, 'n-tree', 'n-lamp', 't-auto', 't-scooter'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _Drive(k, v, im, tint))));
}

class _Drive extends CustomPainter {
  final ValueListenable<double> k;
  final Vehicle v;
  final List<ui.Image> im;
  final Color tint;
  _Drive(this.k, this.v, this.im, this.tint) : super(repaint: k);
  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 1.0 : k.value, x = s * 110, floor = z.height - 30, cw = math.min(z.width * .56, 330.0), ch = cw / v.ar, cx = z.width * .5 - cw / 2 + math.sin(s * .6) * 8, h = math.min(z.height * .55, 130.0);
    drawStrip(c, im[1], Rect.fromLTWH(0, floor - 6 - h, z.width, h), x * .3, o: .8, f: ColorFilter.mode(tint, BlendMode.srcATop));
    for (var i = ((x - 200) / 230).floor(); i * 230 - x < z.width; i++) {
      final a = im[i.isEven ? 2 : 3], q = h * (i.isEven ? .95 : 1.1);
      drawPic(c, a, Rect.fromLTWH(i * 230 - x, floor - 4 - q, q * a.width / a.height, q));
    }
    drawLane(c, Rect.fromLTRB(0, floor - 6, z.width, z.height), x);
    final g = z.width + 640;
    for (var i = 0; i < 2; i++) {
      final a = im[4 + i], q = ch * (i == 0 ? .9 : .78), px = z.width + 60 - ((x * 2 + i * g * .5) % g);
      drawPic(c, a, Rect.fromLTWH(px, floor + 1 - q, q * a.width / a.height, q));
    }
    drawShade(c, Offset(cx + cw / 2, floor + 14), cw * .92, .3);
    c.save();
    c.translate(cx, floor + 14 - ch + math.sin(s * 17) * .7);
    CarPainter(im[0], v, turn: x / (v.wheels[0].$3 * cw)).paint(c, Size(cw, ch));
    c.restore();
  }

  @override
  bool shouldRepaint(_Drive o) => o.v != v || o.im != im;
}

/// ------------------------------------------------------------------ Two sizes on one road: the smaller tyre has to hurry
class RollPair extends StatelessWidget {
  final double a, b;
  final int na, nb;
  const RollPair(this.a, this.b, this.na, this.nb, {super.key});
  @override
  Widget build(BuildContext context) => Spring(to: a, builder: (_, x, _) => Spring(to: b, builder: (_, y, _) => WithArt(const ['tyre-side', 'strip-highway'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _Pair(k, im, x, y, t('turns')))))));
}

class _Pair extends CustomPainter {
  final ValueListenable<double> k;
  final List<ui.Image> im;
  final double a, b;
  final String word;
  _Pair(this.k, this.im, this.a, this.b, this.word) : super(repaint: k);
  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 1.0 : k.value, floor = z.height - 34, unit = math.min((z.height - 84) / 740, z.width * .44 / 740), x = s * 90;
    drawStrip(c, im[1], Rect.fromLTWH(0, floor - z.height * .42, z.width, z.height * .4), x * .3, o: .35);
    drawLane(c, Rect.fromLTRB(0, floor, z.width, z.height), x);
    final ra = a / 2 * unit, rb = b / 2 * unit;
    for (final (i, r) in [ra, rb].indexed) {
      final o = Offset(z.width * (i == 0 ? .27 : .74), floor - r), turn = x / r;
      drawShade(c, Offset(o.dx, floor + 1), r * 1.8);
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(turn);
      drawPic(c, im[0], Rect.fromCircle(center: Offset.zero, radius: r));
      // A white mark so the eye can count the turns
      c.drawLine(Offset(0, -r * .62), Offset(0, -r * .92), _pen(i == 0 ? C.butter : C.red, 6));
      c.restore();
      final mm = x / unit, n = mm / (math.pi * (i == 0 ? a : b)) % 100, w = TextPainter(text: TextSpan(text: n.toStringAsFixed(0), style: ts(27, w: 800, c: C.maroon, h: 1, tab: true)), textDirection: TextDirection.ltr)..layout(), u = TextPainter(text: TextSpan(text: word, style: ts(13, w: 650, c: C.maroon, h: 1)), textDirection: TextDirection.ltr)..layout();
      w.paint(c, o - Offset(w.width / 2, w.height * .72));
      u.paint(c, o - Offset(u.width / 2, -w.height * .3));
    }
    // Height lines across, the difference in red
    final ya = floor - ra * 2, yb = floor - rb * 2;
    for (var q = 8.0; q < z.width - 8; q += 11) {
      c.drawLine(Offset(q, ya), Offset(q + 5, ya), _pen(C.maroon.withValues(alpha: .7), 2));
    }
    if ((ya - yb).abs() > 1.5) {
      c.drawRect(Rect.fromLTRB(z.width * .74 - rb, math.min(ya, yb), z.width * .74 + rb, math.max(ya, yb)), Paint()..color = C.red.withValues(alpha: .4));
    }
  }

  @override
  bool shouldRepaint(_Pair o) => o.a != a || o.b != b || o.word != word;
}
