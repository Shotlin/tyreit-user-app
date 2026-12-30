import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart' show Segment;
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/rigs.dart';
import '../ui/theme.dart';
import '../ui/walk.dart';
import 'shop.dart';

/// The fitting, start to finish, in seconds. Everything on stage reads its place from this one clock.
class _T {
  static const loop = 13.9;
  static const stop = 1.7, walkIn = .7, walkEnd = 3.0, liftA = 1.9, liftB = 2.8, kneel = 3.3, undo = 3.5, nut = .4, off = undo + nut * 5, on = off + .55, seat = on + 1.35, tight = seat + .1, down = tight + nut * 5 + .1, low = down + .75, thumb = low - .1, go = low + .5, rise = go + .9, out = rise + 1.75;

  /// Nuts go on crosswise, the way a wheel is really tightened.
  static const star = [0, 2, 4, 1, 3];
}

class HeroFitting extends StatefulWidget {
  const HeroFitting({super.key});
  @override
  State<HeroFitting> createState() => _HeroFittingState();
}

class _HeroFittingState extends State<HeroFitting> with Beating {
  final t = ValueNotifier(0.0), act = ValueNotifier(0), busy = ValueNotifier(0);
  Duration? last;
  bool paused = false, loud = false;
  @override
  void initState() {
    super.initState();
    if (calm()) {
      t.value = _T.tight + .3;
      act.value = 1;
    } else {
      beat(true);
    }
  }

  @override
  void onBeat(Duration d) {
    final dt = ((d - (last ?? d)).inMicroseconds / 1e6).clamp(0.0, .1);
    last = d;
    if (paused) return;
    final a = t.value, b = a + dt;
    bool at(double s) => a < s && b >= s;
    if (loud) {
      if (at(.05)) Feel.play('arrive', .5);
      if (at(_T.liftA)) Feel.play('lift', .35);
      if (at(_T.down)) Feel.play('lift', .3);
      for (var i = 0; i < 5; i++) {
        if (at(_T.undo + _T.nut * (i + .3)) || at(_T.tight + _T.nut * (i + .3))) Feel.play('nut', .4);
      }
      if (at(_T.off + .32) || at(_T.seat - .05)) Feel.play('thud', .5);
      if (at(_T.go)) Feel.play('leave', .5);
    }
    t.value = b % _T.loop;
    final s = t.value;
    act.value = s < _T.off ? 0 : s < _T.down ? 1 : s < _T.loop - .4 ? 2 : 0;
    busy.value = s > _T.undo && s < _T.off ? 1 : s > _T.seat && s < _T.down ? 2 : s > _T.thumb + .3 && s < _T.rise ? 3 : 0;
  }

  @override
  void dispose() {
    beat(false);
    t.dispose();
    act.dispose();
    busy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Watch((c, s) {
        final car = s.activeCar, v = car == null ? vehicles.first : vehicleById(car.vehicle), wide = isWide(context), vh = MediaQuery.sizeOf(context).height;
        final h = wide ? (vh - 90).clamp(560.0, 860.0) : (vh * .85 - 58).clamp(560.0, 720.0).floorToDouble();
        return SizedBox(height: h, child: LayoutBuilder(builder: (context, b) => _scene(context, b.biggest, v, car, s)));
      });

  Widget _scene(BuildContext context, Size z, Vehicle v, MyCar? car, Store s) {
    final g = _Plan(z, v, wide: isWide(context), side: gutter(context)), wide = g.wide;
    final n = tyresFor(car).length;
    final fs = wide ? math.min(z.width * .062, 92.0) : math.min(z.width * .124, 54.0);
    final actions = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Tap(onTap: () => Go.to(context, '/search'), label: t_('Search by size, brand or car'), child: Container(height: 56, padding: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(20)), child: Row(children: [const Ico('search', c: C.maroon), const SizedBox(width: 10), Expanded(child: Text(t_('Size, brand or car'), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(17, w: 550, c: const Color(0xFF8A5F5A)))), const Ico('scan', c: C.red)]))),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Btn(car == null ? t_('Pick my car') : t_('See {n} tyres that fit', {'n': n}), full: true, onTap: () {
          if (car == null) return Go.to(context, '/add-car');
          shopFilter.value = const Filter();
          Go.to(context, '/shop');
        })),
        if (car != null) ...[const SizedBox(width: 8), Tap(onTap: () => Go.to(context, '/garage'), label: t_('Change car'), child: Container(width: 60, height: 56, alignment: Alignment.center, decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(20)), child: const Ico('car', c: C.maroon)))],
      ]),
    ]);
    final say = wide ? 34.0 : 26.0;
    return ColoredBox(
        color: C.marigold,
        child: Stack(clipBehavior: Clip.hardEdge, children: [
          const Pattern(o: .07),
          Positioned.fill(child: RepaintBoundary(child: WithArt([v.img, 'fitter-back', 'w-fitter', v.seg == Segment.twoWheeler ? 'tyre-face-bike' : 'tyre-side', 'strip-fort', 'p-chai', 't-auto', 't-scooter', 'fitter-thumb'], builder: (_, im) => CustomPaint(painter: _Stage(t, g, im))))),
          // A tap on the car: it answers, and the workshop can be heard from then on.
          Positioned(
              left: g.cx, top: g.ground - g.ch - g.lift, width: g.w, height: g.ch + g.lift,
              child: GestureDetector(
                  behavior: HitTestBehavior.opaque, excludeFromSemantics: true,
                  onTap: () {
                    Feel.play('horn', .4);
                    Feel.tick();
                    loud = true;
                  })),
          ValueListenableBuilder(valueListenable: busy, builder: (_, b, _) => b == 0 ? const SizedBox() : Positioned(left: b == 3 ? g.kneelX + g.fw * .1 : g.hub.dx - g.r * 1.5, top: b == 3 ? g.floor - g.fh - say * 1.9 : g.ground - g.lift - g.ch - say * .9, child: Say(t_(b == 1 ? 'brrrt!' : b == 2 ? 'new!' : 'all yours!'), key: ValueKey(b), size: say, c: C.redDeep, delay: 0))),
          Positioned(
              left: wide ? g.side : 20, right: wide ? null : 16, width: wide ? z.width * .44 : null, top: wide ? z.height * .13 : 20,
              child: ValueListenableBuilder(
                  valueListenable: act,
                  builder: (_, h, _) {
                    final head = [t_('Tyres that fit your car.'), t_('Old ones off. New ones on.'), t_('And you drive away.')], sub = [t_('Tell us what you drive. We hide everything that does not fit.'), t_('The service partner does it while you have chai.'), t_('Your first fitting at the service partner is free.')];
                    final mine = car != null && h == 0;
                    return Column(key: ValueKey('$h${car?.id}${s.lang}'), crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Shout(mine ? t_('Your {car} wears', {'car': v.model}) : head[h], size: fs, c: C.maroon, delay: 120),
                      const SizedBox(height: 10),
                      if (mine) Shout(carSizeText(car), size: fs * 1.12, c: C.redDeep, delay: 320) else ConstrainedBox(constraints: BoxConstraints(maxWidth: wide ? 420 : z.width * .74), child: Text(sub[h], style: ts(wide ? 21 : 17, w: 600, h: 1.25))),
                    ]);
                  })),
          if (wide) Positioned(left: g.side, top: z.height * .56, width: math.min(430, z.width * .36), child: actions) else Positioned(left: 14, right: 14, bottom: 14, child: actions),
          if (!calm())
            Positioned(
                right: wide ? 20 : 8, bottom: g.panel + (wide ? 14 : 2),
                child: Tap(
                    onTap: () => setState(() => paused = !paused), label: paused ? t_('Play the fitting') : t_('Pause the fitting'),
                    child: SizedBox(width: 48, height: 48, child: Center(child: Container(width: 32, height: 32, decoration: BoxDecoration(color: C.maroon.withValues(alpha: .82), shape: BoxShape.circle), child: CustomPaint(painter: _PlayIcon(paused))))))),
        ]));
  }
}

/// `t` is the clock here, so translations get another name.
String t_(String s, [Map<String, Object>? v]) => v == null ? t(s) : t(s, v);

class _PlayIcon extends CustomPainter {
  final bool play;
  _PlayIcon(this.play);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = C.butter, o = s.center(Offset.zero);
    if (play) {
      c.drawPath(Path()..addPolygon([o + const Offset(-4, -7), o + const Offset(8, 0), o + const Offset(-4, 7)], true), p);
    } else {
      for (final x in [-6.0, 2.0]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx + x, o.dy - 6.5, 4, 13), const Radius.circular(1.5)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_PlayIcon o) => o.play != play;
}

/// All measures of the stage. The lift is exactly as high as the wrench is held.
class _Plan {
  final Size z;
  final Vehicle v;
  final bool wide;
  final double side;
  late final double panel = wide ? 0 : 150, road = wide ? 74 : 40, ground = z.height - panel - road * .62;
  late final double w = carW(v, wide ? math.min(z.width * .5, 690) : math.min(z.width * .95, 470)), ch = w / v.ar, r = v.wheels[1].$3 * w, cx = wide ? z.width - side - w - 10 : (z.width - w) / 2 - 4;
  late final double fh = w * .4, fw = fh * 660 / 900, floor = ground + road * .2;

  /// The wrench tip in the photograph: 656.7, 317.4 of 660 x 900.
  late final double tipY = fh * (897.6 - 317.4) / 900, tipX = fw * 656.7 / 660;
  late final double lift = floor - tipY - (ground - ch + v.wheels[1].$2 * ch) < 0 ? (ground - ch + v.wheels[1].$2 * ch) - (floor - tipY) : 0;
  late final Offset hub = Offset(cx + v.wheels[1].$1 * w, floor - tipY);
  late final double kneelX = hub.dx - tipX;

  /// The walking figure: a square picture, the tyre he rolls is 276/1254 of it.
  late final double wh = fh * 1.45, big = wh * 276 / 1254, walkX = kneelX + fw * .42 - wh * .297, park = kneelX - big * .55, soles = wh * rigs['fitter']!.a.sole / 860;
  _Plan(this.z, this.v, {required this.wide, required this.side});
}

class _Stage extends CustomPainter {
  final ValueNotifier<double> t;
  final _Plan g;
  final List<ui.Image> im;
  _Stage(this.t, this.g, this.im) : super(repaint: t);
  static final _p = Paint()..filterQuality = FilterQuality.medium;
  static Rect _all(ui.Image i) => Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble());
  void _pic(Canvas c, ui.Image i, Rect r, [double o = 1]) => o <= 0 ? null : c.drawImageRect(i, _all(i), r, o >= 1 ? _p : (Paint()..filterQuality = FilterQuality.medium..color = Color.fromRGBO(0, 0, 0, o)));

  /// A wheel of any size. Small it is the one on the car, big it is the tyre standing next to the fitter.
  void _wheel(Canvas c, Offset at, double q, double a) {
    final k = seg(q, g.r, g.big), thin = g.v.seg == Segment.twoWheeler, rr = mix(g.r, thin ? g.big * .8 : g.big * .82, k), s = rr / g.r, h = CarPainter.hub(g.v, 1, Size(g.w, g.ch));
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(a);
    if (k > 0 && !thin) c.drawCircle(Offset.zero, q * .6, Paint()..color = C.rubber.withValues(alpha: k));
    c.save();
    c.scale(s);
    c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: g.r)));
    c.drawImageRect(im[0], _all(im[0]), (Offset.zero & Size(g.w, g.ch)).shift(-h), _p);
    c.restore();
    _pic(c, im[3], Rect.fromCircle(center: Offset.zero, radius: q), seg(k, 0, .5));
    c.restore();
  }

  void _shade(Canvas c, double x, double y, double w, [double o = .22]) => c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: w * .09), Paint()..color = C.maroon.withValues(alpha: o));

  void _walker(Canvas c, double left, double dist, double stop, {bool flip = false, double o = 1, double squash = 1}) {
    if (o <= 0) return;
    final r = rigs['fitter']!, s = Size(g.wh, g.wh), box = Rect.fromLTWH(0, 0, g.wh, g.wh);
    c.save();
    c.translate(left, g.floor - g.soles * squash);
    c.scale(1, squash);
    if (flip) {
      c.translate(g.wh, 0);
      c.scale(-1, 1);
    }
    if (o < 1) c.saveLayer(box, Paint()..color = Color.fromRGBO(0, 0, 0, o));
    WalkPainter(r, im[2], dist, stop: stop).paint(c, s);
    if (o < 1) c.restore();
    c.restore();
  }

  @override
  void paint(Canvas c, Size z) {
    final s = t.value, w = g.w, ch = g.ch, ground = g.ground, floor = g.floor, r = g.r, hubLow = Offset(g.hub.dx, ground - ch + g.v.wheels[1].$2 * ch);
    // Sun with slow rays
    final sun = Offset(g.wide ? g.cx + w * .55 : z.width * .72, ground - w * (g.wide ? .62 : .7)), sr = w * .3;
    c.save();
    c.translate(sun.dx, sun.dy);
    c.rotate(s / _T.loop * math.pi * 2 / 12);
    for (var i = 0; i < 12; i++) {
      c.rotate(math.pi / 6);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(sr * 1.16, -sr * .035, sr * (.22 + .06 * math.sin(s * math.pi * 4 / _T.loop * 2 + i * 2)), sr * .07), Radius.circular(sr * .04)), Paint()..color = const Color(0x80FFF0D2));
    }
    c.restore();
    c.drawCircle(sun, sr, Paint()..color = const Color(0x8CFFF0D2));
    // Fort on the hill
    final fort = im[4], fhh = w * .5, fww = fort.width * fhh / fort.height;
    for (var x = -240.0, i = 0; x < z.width; x += fww, i++) {
      c.save();
      c.translate(x + (i.isOdd ? fww : 0), ground - fhh - 6);
      if (i.isOdd) c.scale(-1, 1);
      _pic(c, fort, Rect.fromLTWH(0, 0, fww + .6, fhh), .85);
      c.restore();
    }
    // The street behind goes on with its day
    void passes(ui.Image i, double at, double len, double h) {
      final k = seg(s, at, at + len);
      if (k <= 0 || k >= 1) return;
      final iw = h * i.width / i.height, bump = math.sin(s * 19) * h * .008;
      _pic(c, i, Rect.fromLTWH(mix(z.width + 20, -iw - 20, k), ground - h - g.road * .3 + bump, iw, h));
    }

    passes(im[6], 3.6, 5.2, w * .3);
    passes(im[7], 10.6, 3.6, w * .25);
    c.save();
    c.translate(0, ground - g.road * .38);
    RoadPainter(0).paint(c, Size(z.width, g.road));
    c.restore();
    if (g.panel > 0) c.drawRect(Rect.fromLTRB(0, z.height - g.panel, z.width, z.height), Paint()..color = C.maroon);

    // Car: arrives, dips on its springs, goes up, comes down, leaves
    final inn = out(seg(s, 0, _T.stop)), away = math.pow(seg(s, _T.go, _T.go + 1.9), 2.1).toDouble(), x = (inn - 1) * (g.cx + w * 1.1) + away * (z.width - g.cx + w * .2);
    final lift = g.lift * (ease(seg(s, _T.liftA, _T.liftB)) - ease(seg(s, _T.down, _T.low)));
    final dive = s > _T.stop * .7 && s < _T.stop + 1 ? math.sin((s - _T.stop * .7) * 9) * math.exp(-(s - _T.stop * .7) * 3.6) * .016 : 0.0, squat = -.018 * math.sin(seg(s, _T.go, _T.go + 1.1) * math.pi);
    if (x > -w * 1.2 && x < z.width) {
      _shade(c, g.cx + x + w * .5, ground + 1, w * (.94 - lift / w * .6), .25 - lift / w * .5);
      if (lift > 1) {
        for (final f in [.33, .64]) {
          c.save();
          c.translate(g.cx + w * f, ground - lift - ch * .1);
          _Post().paint(c, Size(w * .042, lift + ch * .1));
          c.restore();
        }
      }
      c.save();
      c.translate(g.cx + x + w * .2, ground - lift + 1);
      c.rotate(dive + squat);
      c.translate(-w * .2, -ch);
      CarPainter(im[0], g.v, turn: x == 0 ? 0 : x / r, bare: s > _T.off && s < _T.seat).paint(c, Size(w, ch));
      c.restore();
    }

    // New wheel: comes with the fitter, waits, rolls to the car and is lifted onto the studs
    final walk = seg(s, _T.walkIn, _T.walkEnd), wx = mix(-g.wh * 1.1, g.walkX, 1 - math.pow(1 - walk, 1.35).toDouble()), beside = wx + g.wh * 888 / 1254, stowed = ease(seg(s, _T.walkEnd + .05, _T.undo + .2));
    if (s > _T.walkIn && s < _T.seat) {
      final roll = ease(seg(s, _T.on, _T.seat - .5)), up = ease(seg(s, _T.seat - .55, _T.seat - .02)), px = mix(mix(beside, g.park, stowed), g.hub.dx, roll), q = mix(g.big, r, ease(seg(roll, .15, 1)));
      final y = mix(mix(floor, ground, roll) - q, g.hub.dy, up);
      _shade(c, px, mix(floor, ground, roll), q * 1.7, .24 * (1 - up));
      _wheel(c, Offset(px, y), q, (px - g.walkX) / mix(g.big, r, roll));
    }

    // Fitter
    final down = seg(s, _T.walkEnd, _T.kneel), stand = seg(s, _T.rise, _T.rise + .32), dist = wx + g.wh * 2;
    if (s > _T.walkIn && down < 1) _walker(c, wx, dist, halt(walk, .86), o: 1 - ease(seg(down, .45, 1)), squash: 1 - .24 * ease(down));
    if (down > 0 && stand < 1) {
      var e = Offset.zero;
      var hit = -1.0;
      for (final (a0, tight) in [(_T.undo, false), (_T.tight, true)]) {
        final k = (s - a0) / _T.nut;
        if (k < -.6 || k > 5.6) continue;
        Offset nut(int i) => i < 0 || i > 4 ? Offset(-r * .5, 0) : Offset.fromDirection(_T.star[i] * 2 * math.pi / 5 - math.pi / 2, r * .32);
        final i = k.floor(), f = k - i;
        e = Offset.lerp(nut(i - 1), nut(i), ease(seg(f, 0, .32)))!;
        if (k < 0) e = Offset.lerp(Offset(-r * .5, 0), nut(0), 0)!;
        if (f > .34 && i >= 0 && i < 5) hit = f;
        // Loosened nuts drop, new ones already sit
        for (var j = 0; j < 5; j++) {
          final done = tight ? k > j + .5 : k > j + .9, at = g.hub + nut(j);
          if (!tight && done) {
            final q = (k - j - .9) * _T.nut, py = at.dy + q * q * 900;
            if (py < ground) c.drawPath(_hex(Offset(at.dx + q * (14 + j * 5), py), r * .085, q * 14), Paint()..color = const Color(0xFFDAD5D0));
          } else {
            c.drawPath(_hex(at, r * .085, f * (i == j ? 9 : 0)), Paint()..color = done ? const Color(0xFFF4EFEA) : const Color(0xFFBEB7B1));
          }
        }
      }
      // While the wheels are changed he leans back to make room.
      final free = ease(seg(s, _T.off - .05, _T.off + .3)) * (1 - ease(seg(s, _T.seat - .1, _T.tight + .1))), rest = ease(seg(s, _T.down - .1, _T.down + .4));
      e = Offset(mix(e.dx, -w * .05, math.max(free, rest)), mix(e.dy, w * .012, math.max(free, rest)));
      if (hit > 0) e += Offset(math.sin(s * 170) * .8, math.sin(s * 131) * .5);
      final a = ease(seg(down, .3, .85)) * (1 - ease(seg(stand, .2, 1))), tall = 1 + .22 * (1 - ease(down)) + .2 * ease(stand) + (rest > 0 && s > _T.thumb ? math.sin(seg(s, _T.thumb + .3, _T.thumb + .9) * math.pi) * .035 : 0);
      _shade(c, g.kneelX + g.fw * .5, floor, g.fw * .95);
      c.save();
      c.translate(g.kneelX, floor);
      // Feet stay on the floor; the body leans so the wrench tip lands exactly on the nut.
      c.transform((Matrix4.identity()..setEntry(0, 1, -e.dx / g.tipY)..setEntry(1, 1, tall * (1 - e.dy / g.tipY))).storage);
      // The same pose with his thumb up, photographed from the same spot
      final thumb = ease(seg(s, _T.thumb + .12, _T.thumb + .3));
      if (thumb < 1) _pic(c, im[1], Rect.fromLTWH(0, -g.fh * 897.6 / 900, g.fw, g.fh), a);
      _pic(c, im[8], Rect.fromLTWH(0, -g.fh * 897.6 / 900, g.fh * im[8].width / im[8].height, g.fh), a * thumb);
      c.restore();
      if (hit > 0) _spark(c, g.hub + (e), s, w * .1);
    }

    // Old wheel: falls, bounces once and rolls out of the way; later it leaves with him
    if (s > _T.off && s < _T.out) {
      final q = s - _T.off, drop = Curves.bounceOut.transform(seg(q, 0, .62)), roll = ease(seg(q, .3, 1.75)), size = mix(r, g.big, ease(seg(roll, 0, .7)));
      final ex = _exit(s);
      final px = mix(g.hub.dx + r * .16 * seg(q, 0, .15), g.park, roll) - ex, y = mix(mix(g.hub.dy, hubLow.dy, drop), floor - size, ease(roll));
      _shade(c, px, mix(ground, floor, roll), size * 1.7, .24 * drop);
      _wheel(c, Offset(px, y), size, (px - g.hub.dx) / g.big);
    }
    if (stand > 0 && s < _T.out) {
      final ex = _exit(s);
      _walker(c, g.park - g.wh * (1 - 888 / 1254) - ex, ex, 1 - ease(seg(s, _T.rise + .3, _T.rise + .6)), flip: true, o: ease(seg(stand, 0, .55)), squash: 1 - .2 * (1 - ease(stand)));
    }
    // Chai for the customer
    final cup = back(seg(s, _T.off, _T.off + .45)) * (1 - ease(seg(s, _T.rise, _T.rise + .3)));
    if (cup > .01) {
      final hh = w * .15, cw = hh * im[5].width / im[5].height, o = Offset(g.wide ? g.cx - 60 : z.width * .045, floor + g.road * .1);
      c.save();
      c.translate(o.dx + cw / 2, o.dy);
      c.scale(cup);
      _pic(c, im[5], Rect.fromLTWH(-cw / 2, -hh, cw, hh));
      for (var i = 0; i < 3; i++) {
        final f = (s * .55 + i / 3) % 1;
        c.drawPath(
            Path()
              ..moveTo(cw * (i - 1) * .2, -hh - f * hh * .5)
              ..relativeQuadraticBezierTo(math.sin(s * 3 + i) * 5, -hh * .1, 0, -hh * .2),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4
              ..strokeCap = StrokeCap.round
              ..color = C.white.withValues(alpha: math.sin(f * math.pi) * .8));
      }
      c.restore();
    }
  }

  double _exit(double s) => math.pow(seg(s, _T.rise + .3, _T.out), 1.25) * (g.park + g.wh * 1.1);
  static Path _hex(Offset o, double r, double a) => Path()..addPolygon([for (var i = 0; i < 6; i++) o + Offset.fromDirection(a + i * math.pi / 3, r)], true);
  void _spark(Canvas c, Offset o, double k, double len) {
    for (var i = 0; i < 10; i++) {
      final f = (k * 3.4 + i * .37) % 1, a = -2.5 + (i * 1.7 % 3.4), q = o + Offset(math.cos(a) * f * len, math.sin(a) * f * len + f * f * len * .5);
      c.drawLine(q, q + Offset(math.cos(a), math.sin(a)) * len * .15 * (1 - f), Paint()
        ..strokeWidth = 2.6 * (1 - f)
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(C.white, C.red, f)!);
    }
  }

  @override
  bool shouldRepaint(_Stage o) => o.g.z != g.z || o.g.v != g.v || o.im != im;
}

class _Post extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(3)));
    c.drawRect(Offset.zero & s, Paint()..color = C.rubber);
    final p = Paint()..color = C.red;
    for (var y = -s.width; y < s.height + s.width; y += s.width * 1.3) {
      c.drawPath(
          Path()
            ..moveTo(0, y + s.width)
            ..lineTo(s.width, y)
            ..lineTo(s.width, y + s.width * .6)
            ..lineTo(0, y + s.width * 1.6),
          p);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
