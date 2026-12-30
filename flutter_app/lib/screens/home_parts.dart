import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/cards.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/logo.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/rigs.dart';
import '../ui/theme.dart';
import '../ui/walk.dart';

TextPainter _tp(String s, TextStyle st, [double max = double.infinity]) => TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr, maxLines: 1)..layout(maxWidth: max);
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// ------------------------------------------------------------------ Promises on two belts of tread that wave across each other
class Ribbon extends StatefulWidget {
  const Ribbon({super.key});
  @override
  State<Ribbon> createState() => _RibbonState();
}

class _RibbonState extends State<Ribbon> {
  List<TextPainter>? front, rear;
  String lang = '';
  @override
  Widget build(BuildContext context) {
    if (front == null || lang != store.lang) {
      lang = store.lang;
      List<TextPainter> cut(List<String> l, TextStyle st) => [for (final s in l) ...[for (final w in s.split(' ')) _tp('$w ', st), _tp('\u0000', st)]];
      front = cut([t('Exact size only'), t('GST in the price'), t('Invoice with every tyre'), t('Pay after stock is sure')], ts(27, w: 800, c: C.butter, h: 1.1));
      rear = cut([for (final b in brands) b.name.toUpperCase()], ts(21, w: 800, c: C.maroon, h: 1.1));
    }
    return Semantics(
        label: [t('Exact size only'), t('GST in the price'), t('Invoice with every tyre'), t('Pay after stock is sure')].join('. '),
        child: SizedBox(
            height: 172,
            child: ClipRect(
                child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: C.butter),
              const Pattern(o: .05),
              // The hero's floor goes on behind the belts
              Positioned(left: 0, right: 0, top: 0, height: 40, child: ColoredBox(color: isWide(context) ? C.marigold : C.maroon)),
              Passing(builder: (_, p, _) => WithArt(const ['tyre-side'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(painter: _Belts(k, p, front!, rear!, im[0]))))),
            ]))));
  }
}

class _Belts extends CustomPainter {
  final ValueListenable<double> k;
  final double p;
  final List<TextPainter> front, rear;
  final ui.Image tyre;
  _Belts(this.k, this.p, this.front, this.rear, this.tyre) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) {
    _belt(c, s, rear, y0: 124, tilt: -.05, amp: 8, h: 40, bg: C.marigold, x: -(k.value * 38 + p * 420), gap: 44, tyreC: C.maroon);
    _belt(c, s, front, y0: 64, tilt: .03, amp: 12, h: 60, bg: C.red, x: k.value * 62 + p * 640, gap: 62, tyreC: C.butter);
  }

  void _belt(Canvas c, Size s, List<TextPainter> words, {required double y0, required double tilt, required double amp, required double h, required Color bg, required double x, required double gap, required Color tyreC}) {
    double y(double px) => y0 + (px - s.width / 2) * tilt + math.sin(px / 105 + k.value * 1.5) * amp;
    double a(double px) => math.atan((y(px + 2) - y(px - 2)) / 4);
    final path = Path()..moveTo(-20, y(-20));
    for (var q = -20.0; q <= s.width + 20; q += 12) {
      path.lineTo(q, y(q));
    }
    c.drawPath(path.shift(const Offset(0, 7)), _line(C.maroon.withValues(alpha: .16), h));
    c.drawPath(path, _line(bg, h));
    // Tread blocks along both edges, running with the words
    final block = _line(Color.lerp(bg, C.maroon, .22)!, 4);
    final marks = <Offset>[];
    for (var q = -(x % 15) - 15; q < s.width + 15; q += 15) {
      final r = a(q), co = math.cos(r), si = math.sin(r), o = Offset(q, y(q));
      for (final m in [Offset(0, -h / 2 + 2), Offset(4, -h / 2 + 7), Offset(4, h / 2 - 7), Offset(0, h / 2 - 2)]) {
        marks.add(o + Offset(m.dx * co - m.dy * si, m.dx * si + m.dy * co));
      }
    }
    c.drawPoints(ui.PointMode.lines, marks, block);
    var len = 0.0;
    for (final w in words) {
      len += w.plainText == '\u0000' ? gap : w.width;
    }
    for (var at = -((x % len + len) % len); at < s.width; at += len) {
      var q = at;
      for (final w in words) {
        final dot = w.plainText == '\u0000', ww = dot ? gap : w.width;
        if (q + ww > -30 && q < s.width + 30) {
          final m = q + ww / 2;
          c.save();
          c.translate(m, y(m));
          c.rotate(a(m));
          if (dot) {
            final r = h * .3;
            c.translate(-4, 0);
            c.drawCircle(Offset.zero, r * 1.06, Paint()..color = tyreC);
            c.rotate((q + x) / r * 0 + x / r);
            drawPic(c, tyre, Rect.fromCircle(center: Offset.zero, radius: r));
          } else {
            w.paint(c, Offset(-ww / 2, -w.height / 2));
          }
          c.restore();
        }
        q += ww;
      }
    }
  }

  @override
  bool shouldRepaint(_Belts o) => o.p != p || o.front != front;
}

/// ------------------------------------------------------------------ Four doors, each one a small film of what happens behind it
class Doors extends StatelessWidget {
  const Doors({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final wide = isWide(context), h = wide ? 270.0 : 224.0, size = carSize(s.activeCar) ?? '185/65 R15';
        Widget door(Color bg, String title, String sub, String path, List<String> art, CustomPainter Function(ValueListenable<double>, List<ui.Image>) film, int i) => Reveal(
            from: Offset(i.isEven ? -60 : 60, 60), turn: i.isEven ? -.05 : .05,
            child: Tile(
                bg: bg, height: h, padding: EdgeInsets.zero, label: '$title. $sub', onTap: () => Go.to(context, path),
                child: Stack(fit: StackFit.expand, children: [
                  RepaintBoundary(child: WithArt(art, builder: (_, im) => Live(builder: (_, k) => CustomPaint(painter: film(k, im))))),
                  Positioned(left: 17, top: 15, right: 14, child: Text(title, style: ts(wide ? 27 : 22, w: 800, c: C.ink(bg), h: 1.05))),
                ])));
        final d = [
          door(C.mint, t('Scan my old tyre'), t('Your phone reads the size'), '/scan', const ['sidewall'], (k, im) => _ScanFilm(k, im[0], size), 0),
          door(C.maroon, t('Spin for a brand'), t('Five brands on one wheel'), '/brands', const ['tyre-side'], (k, im) => _SpinFilm(k, im[0]), 1),
          door(C.red, t('I know my size'), t('Width, height, rim'), '/size', const ['tyre-side', 'car-swift'], (k, im) => _SizeFilm(k, im, size, t('I know my size'), wide ? 27 : 22), 2),
          door(C.marigold, t('Help me choose'), t('Three easy questions'), '/choose', const ['i-sign', 'tyre-side'], (k, im) => _ChooseFilm(k, im), 3),
        ];
        return Padding(padding: const EdgeInsets.only(top: 8), child: Cols(wide ? 4 : 2, d));
      });
}

/// A phone passes over a real sidewall. Behind its glass the rubber lights up and the size lifts off.
class _ScanFilm extends CustomPainter {
  final ValueListenable<double> k;
  final ui.Image wall;
  final String size;
  _ScanFilm(this.k, this.wall, this.size) : super(repaint: k);
  static final _t = <String, TextPainter>{};
  @override
  void paint(Canvas c, Size s) {
    final q = calm() ? 3.4 : k.value % 5.4, move = ease(seg(q, 0, 1.5)) - ease(seg(q, 4.6, 5.4)), hold = seg(q, 1.5, 1.7) * (1 - seg(q, 4.5, 4.7));
    final big = s.width * 1.9, o = Offset(s.width * .5, s.height * .4 + big / 2), turn = -.5 + move * .5 + k.value * .02 * 0;
    void rubber(ColorFilter? f) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(turn);
      final cover = wall.width / wall.height, r = Rect.fromCenter(center: Offset.zero, width: big * math.max(1, cover), height: big * math.max(1, 1 / cover));
      c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: big / 2)));
      drawPic(c, wall, r, f: f);
      c.restore();
    }

    rubber(const ColorFilter.mode(Color(0x59CFE8DC), BlendMode.srcATop));
    final pw = s.width * .5, ph = pw * 1.46, px = mix(-pw * .9, (s.width - pw) / 2, back(seg(q, 0, 1.3)) * 1 - ease(seg(q, 4.6, 5.4)) * 0) + ease(seg(q, 4.6, 5.4)) * s.width * 1.1, bob = math.sin(k.value * 2.2) * 2, phone = Rect.fromLTWH(px, s.height * .37 + bob, pw, ph), glass = phone.deflate(5);
    c.save();
    c.translate(phone.center.dx, phone.center.dy);
    c.rotate(-.05 + math.sin(k.value * 1.6) * .012);
    c.translate(-phone.center.dx, -phone.center.dy);
    c.drawRRect(RRect.fromRectAndRadius(phone.shift(const Offset(0, 6)), const Radius.circular(20)), Paint()..color = const Color(0x334B0D16));
    c.drawRRect(RRect.fromRectAndRadius(phone, const Radius.circular(20)), Paint()..color = C.maroon);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(glass, const Radius.circular(15)));
    c.drawRect(glass, Paint()..color = const Color(0xFFE9F6F0));
    c.translate(glass.center.dx, glass.center.dy);
    c.scale(1.18);
    c.translate(-glass.center.dx, -glass.center.dy);
    rubber(brighter);
    c.restore();
    // Corners close in on the size, then the light runs over it
    final box = Rect.fromCenter(center: Offset(glass.center.dx, glass.top + glass.height * .36), width: glass.width * mix(.96, .84, hold), height: mix(glass.height * .5, 44, hold)), pen = _line(C.marigold, 3.4);
    for (final (x, y) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      final a = Offset(box.center.dx + x * box.width / 2, box.center.dy + y * box.height / 2);
      c.drawPath(Path()..moveTo(a.dx - x * 12, a.dy)..lineTo(a.dx, a.dy)..lineTo(a.dx, a.dy - y * 12), pen);
    }
    final scan = seg(q, 1.6, 2.5);
    if (scan > 0 && scan < 1) {
      final x = box.left + box.width * scan;
      c.drawRect(Rect.fromLTRB(math.max(box.left, x - 26), box.top, x, box.bottom), Paint()..shader = ui.Gradient.linear(Offset(x - 26, 0), Offset(x, 0), const [Color(0x00FFB52E), Color(0xAAFFB52E)]));
      c.drawLine(Offset(x, box.top - 4), Offset(x, box.bottom + 4), _line(C.white, 2.6));
    }
    final up = back(seg(q, 2.35, 2.85)) * (1 - seg(q, 4.5, 4.7));
    if (up > .02) {
      final w = _t[size] ??= _tp(size, ts(17, w: 800, c: C.maroon, h: 1.1)), r = Rect.fromCenter(center: Offset(box.center.dx, box.center.dy), width: w.width + 24, height: 36);
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.scale(up, up);
      c.translate(-r.center.dx, -r.center.dy);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..color = C.butter);
      w.paint(c, r.center - Offset(w.width / 2, w.height / 2));
      c.restore();
      final ok = back(seg(q, 2.9, 3.2)) * (1 - seg(q, 4.5, 4.7));
      if (ok > .02) {
        final m = Offset(glass.center.dx, box.bottom + 27);
        c.drawCircle(m, 14 * ok, Paint()..color = C.leaf);
        c.drawPath(Path()..moveTo(m.dx - 6 * ok, m.dy)..relativeLineTo(4 * ok, 4.5 * ok)..relativeLineTo(8 * ok, -9 * ok), _line(C.white, 3));
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_ScanFilm o) => o.size != size || o.wall != wall;
}

/// The tyre as a wheel of fortune. It ticks past the pointer and stops on a brand.
class _SpinFilm extends CustomPainter {
  final ValueListenable<double> k;
  final ui.Image tyre;
  _SpinFilm(this.k, this.tyre) : super(repaint: k);
  static final _names = <TextPainter>[];
  @override
  void paint(Canvas c, Size s) {
    if (_names.isEmpty) _names.addAll([for (final b in brands) _tp(b.name, ts(24, w: 800, c: C.ink(C.brand(b.id)), h: 1.1))]);
    const len = 3.6;
    final n = (k.value / len).floor(), f = calm() ? 1.0 : (k.value / len) % 1, go = Curves.easeOutQuart.transform(seg(f, 0, .62)), step = 2 * math.pi / 5, turn = (n * 7 + go * 7) * step, on = (n * 7 + (go * 7).round()) % 5, slow = 1 - go;
    final r = s.width * .5, o = Offset(s.width * .5, s.height + r * .02);
    // Coloured fields inside the tyre, one per brand
    for (var i = 0; i < 5; i++) {
      c.drawArc(Rect.fromCircle(center: o, radius: r * .62), -math.pi / 2 - step / 2 - i * step + turn, step, true, Paint()..color = i == on && f > .6 ? C.brand(brands[i].id) : Color.lerp(C.brand(brands[i].id), C.maroon, .25)!);
    }
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(turn);
    drawPic(c, tyre, Rect.fromCircle(center: Offset.zero, radius: r), f: brighter);
    c.restore();
    c.drawCircle(o, r * .13, Paint()..color = C.butter);
    // Pointer bends when a tread block passes
    final flick = slow > .01 ? (math.sin(turn * 5 / 2).abs()) * math.min(1, slow * 4) : 0.0;
    c.save();
    c.translate(o.dx, o.dy - r * 1.13);
    c.rotate(-flick * .5);
    c.drawPath(Path()..moveTo(0, 21)..lineTo(-9, -4)..quadraticBezierTo(0, -13, 9, -4)..close(), Paint()..color = C.marigold);
    c.restore();
    final show = back(seg(f, .6, .74)) * (1 - ease(seg(f, .94, 1)));
    if (show > .02) {
      final w = _names[on], y = o.dy - r * 1.13 - 32, m = Rect.fromCenter(center: Offset(s.width / 2, y), width: w.width + 30, height: 40);
      c.save();
      c.translate(m.center.dx, m.center.dy);
      c.scale(show);
      c.rotate(-.04);
      c.translate(-m.center.dx, -m.center.dy);
      c.drawRRect(RRect.fromRectAndRadius(m, const Radius.circular(14)), Paint()..color = brands[on].id == 'bridgestone' ? C.butter : C.brand(brands[on].id));
      (brands[on].id == 'bridgestone' ? (_tpB ??= _tp(brands[on].name, ts(24, w: 800, c: C.maroon, h: 1.1))) : w).paint(c, m.center - Offset(w.width / 2, w.height / 2));
      c.restore();
    }
  }

  static TextPainter? _tpB;
  @override
  bool shouldRepaint(_SpinFilm o) => o.tyre != tyre;
}

/// Each number of the size shows its own place on the tyre.
class _SizeFilm extends CustomPainter {
  final ValueListenable<double> k;
  final List<ui.Image> im;
  final String size;
  /// The title above the plates: when it needs two lines, the plates make room.
  final String title;
  final double font;
  _SizeFilm(this.k, this.im, this.size, this.title, this.font) : super(repaint: k);
  static final _t = <String, TextPainter>{};
  static final _rows = <String, double>{};
  @override
  void paint(Canvas c, Size s) {
    final part = size.split(RegExp(r'[/ ]')), q = calm() ? 1.0 : k.value % 6, on = (q / 2).floor().clamp(0, 2), f = (q / 2) % 1, show = ease(seg(f, 0, .22)) * (1 - ease(seg(f, .9, 1)));
    final r = s.width * .33, o = Offset(s.width * .5, s.height - r * .98);
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(k.value * .25);
    drawPic(c, im[0], Rect.fromCircle(center: Offset.zero, radius: r));
    c.restore();
    c.drawCircle(o, r * .575, Paint()..color = const Color(0xFFFFE1DA));
    c.drawCircle(o, r * .08, Paint()..color = C.maroon);
    final pen = _line(C.marigold, 4), thin = _line(C.marigold, 2);
    void arrow(Offset a, Offset b) {
      final m = Offset.lerp(a, b, .5)!, p = Offset.lerp(m, a, show)!, w = Offset.lerp(m, b, show)!, d = (b - a) / (b - a).distance, n = Offset(-d.dy, d.dx);
      c.drawLine(p, w, pen);
      if (show > .5) {
        for (final (e, g) in [(p, d), (w, -d)]) {
          c.drawPath(Path()..moveTo(e.dx + (g.dx * 7 + n.dx * 6), e.dy + (g.dy * 7 + n.dy * 6))..lineTo(e.dx, e.dy)..lineTo(e.dx + (g.dx * 7 - n.dx * 6), e.dy + (g.dy * 7 - n.dy * 6)), pen);
        }
      }
    }

    if (on == 0) {
      // Width: the tyre as seen from the front, unrolled below it
      final w = r * .9;
      final b = RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: w * show.clamp(.02, 1), height: r * 1.9), const Radius.circular(16));
      c.drawRRect(b, Paint()..color = C.rubber);
      c.save();
      c.clipRRect(b);
      for (var y = -r + (k.value * 40 % 17); y < r; y += 17) {
        for (final d in const [-1, 1]) {
          c.drawLine(o + Offset(d * w * .08, y), o + Offset(d * w * .4, y - 9), _line(const Color(0xFF55504C), 4));
        }
      }
      c.drawLine(o + Offset(0, -r), o + Offset(0, r), _line(const Color(0xFF55504C), 5));
      c.restore();
      arrow(o + Offset(-w / 2, 0), o + Offset(w / 2, 0));
    } else if (on == 1) {
      c.drawCircle(o, r * .78, _line(C.marigold.withValues(alpha: .35 * show), r * .38));
      arrow(o + Offset(0, -r * .98), o + Offset(0, -r * .58));
      c.drawLine(o + Offset(-12, -r * .98), o + Offset(12, -r * .98), thin);
    } else {
      c.drawCircle(o, r * .575, _line(C.marigold.withValues(alpha: show), 5));
      arrow(o + Offset(-r * .55, 0), o + Offset(r * .55, 0));
    }
    // The size as three plates; the one being explained stands up
    final txt = [part[0], '/${part[1]}', part[2]], ws = <double>[], tps = <TextPainter>[];
    for (var i = 0; i < 3; i++) {
      final hot = i == on, w = _t['${txt[i]}$hot'] ??= _tp(txt[i], ts(21, w: 800, c: hot ? C.maroon : C.white, h: 1.1));
      tps.add(w);
      ws.add(w.width + (i == on ? 18 : 6));
    }
    final under = _rows['$title${s.width.round()}'] ??= (TextPainter(text: TextSpan(text: title, style: ts(font, w: 800, h: 1.05)), textDirection: TextDirection.ltr)..layout(maxWidth: s.width - 31)).height, top = math.max(49.0, 15 + under + 6);
    var x = 17.0;
    for (var i = 0; i < 3; i++) {
      final hot = i == on, rc = Rect.fromLTWH(x, top - (hot ? show * 2 : 0), ws[i], 32);
      if (hot) c.drawRRect(RRect.fromRectAndRadius(rc, const Radius.circular(10)), Paint()..color = C.marigold);
      tps[i].paint(c, rc.center - Offset(tps[i].width / 2, tps[i].height / 2));
      x += ws[i];
    }
  }

  @override
  bool shouldRepaint(_SizeFilm o) => o.size != size || o.title != title;
}

/// Three questions get their ticks and the answer rolls in past the signpost.
class _ChooseFilm extends CustomPainter {
  final ValueListenable<double> k;
  final List<ui.Image> im;
  _ChooseFilm(this.k, this.im) : super(repaint: k);
  static final _t = <String, TextPainter>{};
  @override
  void paint(Canvas c, Size s) {
    final q = calm() ? 3.6 : k.value % 6, bye = ease(seg(q, 5.4, 5.9)), road = s.height - 34;
    c.drawRect(Rect.fromLTRB(0, road, s.width, s.height), Paint()..color = C.maroon);
    for (var x = -(k.value * 30 % 40); x < s.width; x += 40) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, road + 15, 22, 3.5), const Radius.circular(2)), Paint()..color = C.marigold);
    }
    final sh = s.height * .6, sw = sh * im[0].width / im[0].height, sway = math.sin(k.value * 2) * .02 + (q > 3.1 ? math.sin((q - 3.1) * 13) * math.exp(-(q - 3.1) * 2.4) * .12 : 0);
    c.save();
    c.translate(s.width - sw * .56, road + 5);
    c.rotate(sway);
    drawPic(c, im[0], Rect.fromLTWH(-sw / 2, -sh, sw, sh));
    c.restore();
    final rows = [t('City'), t('Rain'), t('Highway')], y0 = s.height * .3;
    for (var i = 0; i < 3; i++) {
      final inn = back(seg(q, .15 + i * .55, .55 + i * .55)) * (1 - bye), ok = back(seg(q, .65 + i * .55, .9 + i * .55)) * (1 - bye);
      if (inn <= .02) continue;
      final yes = i != 1, w = _t[rows[i]] ??= _tp(rows[i], ts(16, w: 750, c: C.maroon, h: 1.1)), r = Rect.fromLTWH(14 - (1 - inn) * 130, y0 + i * 38, w.width + 50, 32);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(16)), Paint()..color = C.butter);
      final m = Offset(r.left + 18, r.center.dy);
      c.drawCircle(m, 10, Paint()..color = const Color(0x224B0D16));
      if (ok > .02) {
        c.drawCircle(m, 10 * ok, Paint()..color = yes ? C.leaf : C.red);
        yes ? c.drawPath(Path()..moveTo(m.dx - 4.5, m.dy)..relativeLineTo(3, 3.5)..relativeLineTo(6, -7), _line(C.white, 2.6)) : c.drawPath(Path()..moveTo(m.dx - 3.5, m.dy - 3.5)..relativeLineTo(7, 7)..moveTo(m.dx + 3.5, m.dy - 3.5)..relativeLineTo(-7, 7), _line(C.white, 2.6));
      }
      w.paint(c, Offset(r.left + 36, r.center.dy - w.height / 2));
    }
    final go = out(seg(q, 2.3, 3.2)), r = s.height * .125, x = mix(-r * 2, s.width * .8, go) + math.pow(seg(q, 5.1, 5.9), 2) * s.width;
    drawShade(c, Offset(x, road + 6), r * 1.8);
    c.save();
    c.translate(x, road + 5 - r - (q > 2.3 && q < 3.6 ? (math.sin(seg(q, 3.1, 3.5) * math.pi) * 9) : 0));
    c.rotate(x / r);
    drawPic(c, im[1], Rect.fromCircle(center: Offset.zero, radius: r));
    c.restore();
  }

  @override
  bool shouldRepaint(_ChooseFilm o) => false;
}

/// ------------------------------------------------------------------ One car, three roads, a world that never stands still
class Roads extends StatelessWidget {
  const Roads({super.key});
  static const zonesOf = [('City', 'Every day in the city', 'strip-city', C.cream), ('Highway', 'Long hours on the highway', 'strip-highway', C.mint), ('Rain', 'When the rain comes down', 'strip-monsoon', Color(0xFF8FB0B8))];
  static const art = ['strip-city', 'strip-highway', 'strip-monsoon', 'n-lamp', 'n-chai', 'n-cow', 'n-tree', 'n-stone', 'n-pole', 'n-bush', 'n-walker', 't-auto', 't-scooter', 't-truck', 't-bus', 't-cycle'];
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final car = s.activeCar, v = car == null ? vehicleById('nexon') : vehicleById(car.vehicle), size = carSegment(car) == Segment.passengerCar ? carSize(car)! : '185/65 R15';
        final pick = [for (final q in zonesOf) (newIn(size).where((t) => t.use == q.$1 && t.stock != Stock.out).toList()..sort((a, b) => a.price - b.price)).firstOrNull];
        return PinStage(
            extra: 2.8,
            builder: (context, p, z) {
              final x = p * 2, i = x.floor().clamp(0, 1), at = i + ease(seg(x - i, .3, .8)), on = at.round(), wide = z.width >= wideAt, t0 = pick[on], ink = on == 2 ? C.night : C.maroon;
              final bg = Color.lerp(zonesOf[at.floor().clamp(0, 2)].$4, zonesOf[at.ceil().clamp(0, 2)].$4, at - at.floor())!;
              return ColoredBox(
                  color: bg,
                  child: Stack(clipBehavior: Clip.hardEdge, children: [
                    Pattern(o: .06, c: ink, wind: const Offset(-26, -3)),
                    Positioned.fill(child: RepaintBoundary(child: WithArt([v.img, ...art], builder: (_, im) => Live(builder: (_, k) => CustomPaint(painter: _RoadFilm(k, p, at, v, im, wide)))))),
                    Positioned(left: wide ? gutter(context) : 20, right: 20, top: wide ? z.height * .1 : 26, child: Column(key: ValueKey(on), crossAxisAlignment: CrossAxisAlignment.start, children: [ConstrainedBox(constraints: BoxConstraints(maxWidth: wide ? 760 : 340), child: Shout(t(zonesOf[on].$2), size: wide ? 84 : math.min(50, z.width * .122), c: ink))])),
                    if (t0 != null)
                      Positioned(
                          left: wide ? null : 14, right: wide ? gutter(context) : 14, bottom: wide ? null : 22, top: wide ? z.height * .1 : null, width: wide ? 380 : null,
                          child: Spring(key: ValueKey('c$on'), from: 1, to: 0, spring: Springs.drop, builder: (_, v, k) => Transform.translate(offset: Offset(0, v * 150), child: k), child: Tile(padding: const EdgeInsets.fromLTRB(12, 10, 14, 10), onTap: () => Go.to(context, '/tyre/${t0.sku}'), label: '${t0.maker.name} ${t0.name}, ${rupee(t0.price)}', child: Row(children: [TyrePic(t0.img, h: 88), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t0.maker.name, style: ts(15, w: 650, c: C.mute)), Text(t0.name, style: ts(21, w: 800, h: 1.1)), Text(rupee(t0.price), style: ts(18, w: 700))])), Container(width: 46, height: 46, alignment: Alignment.center, decoration: const BoxDecoration(shape: BoxShape.circle, color: C.red), child: const Ico('next', s: 21, c: C.white))])))),
                  ]));
            });
      });
}

class _RoadFilm extends CustomPainter {
  final ValueListenable<double> k;
  final double p, at;
  final Vehicle v;
  final List<ui.Image> im;
  final bool wide;
  _RoadFilm(this.k, this.p, this.at, this.v, this.im, this.wide) : super(repaint: k);

  /// Things at the roadside (index into [Roads.art] + 1, height of the car) and what comes the other way.
  static const side = [[(4, 2.1), (5, 1.5), (6, .9), (9, 2.2), (8, .55), (4, 2.1), (7, 2.0)], [(7, 2.2), (8, .6), (10, .55), (9, 2.3), (7, 2.5), (6, .85), (10, .6)], [(11, 1.25), (4, 2.1), (7, 2.2), (10, .55), (11, 1.2), (9, 2.2)]];
  static const other = [[(12, .98), (13, .8), (16, .95), (12, 1.0)], [(14, 1.7), (15, 1.75), (14, 1.65)], [(15, 1.75), (12, .98), (13, .82)]];
  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 0.0 : k.value, go = p * z.width * 3.2 + s * 150, card = wide ? 0.0 : 128.0, ground = z.height - card - 46, cw = math.min(z.width * (wide ? .38 : .9), 560.0), ch = cw / v.ar, sh = math.min(z.width * (wide ? .24 : .66), 350.0);
    final wet = seg(at, 1.3, 2), road = Color.lerp(C.maroon, C.night, seg(at, 1, 2))!;
    // Sun goes down as the rain comes
    final sr = sh * .42, sun = Offset(z.width * (.76 - p * .3), ground - sh * (1.2 - math.sin(p * math.pi) * .2)), sc = Color.lerp(const Color(0xB3FFB52E), const Color(0x33FFFFFF), wet)!;
    c.drawCircle(sun, sr, Paint()..color = sc);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + s * .12, l = sr * (1.18 + .04 * math.sin(s * 2 + i));
      c.drawLine(sun + Offset.fromDirection(a, l), sun + Offset.fromDirection(a, l + sr * .2), _line(sc.withValues(alpha: sc.a * (1 - wet)), sr * .07));
    }
    // Birds
    for (var i = 0; i < 4; i++) {
      final bx = z.width - ((s * (24 + i * 3) + i * 90) % (z.width + 160)) + 60, by = ground - sh * (1.35 + i % 2 * .16) + math.sin(s + i) * 8, w = 8 + math.sin(s * 9 + i) * 4;
      c.drawPath(Path()..moveTo(bx - 9, by - w * .5)..quadraticBezierTo(bx - 4, by - w, bx, by)..quadraticBezierTo(bx + 4, by - w, bx + 9, by - w * .5), _line(C.maroon.withValues(alpha: .5 * (1 - wet)), 2.4));
    }
    c.save();
    c.clipRect(Offset.zero & z);
    for (var q = 0; q < 3; q++) {
      final off = (q - at) * z.width;
      if (off.abs() >= z.width) continue;
      c.save();
      c.translate(off, 0);
      drawStrip(c, im[q + 1], Rect.fromLTWH(0, ground - sh - 8, z.width, sh), go * .3);
      c.restore();
    }
    c.drawRect(Rect.fromLTRB(0, ground - 24, z.width, z.height), Paint()..color = road);
    c.drawRect(Rect.fromLTRB(0, ground - 24, z.width, ground - 20), Paint()..color = C.butter.withValues(alpha: .25));
    for (var q = 0; q < 3; q++) {
      final off = (q - at) * z.width;
      if (off.abs() >= z.width) continue;
      c.save();
      c.translate(off, 0);
      final step = math.max(230.0, cw * .72), l = side[q];
      for (var i = ((go - 300) / step).floor(); i * step - go < z.width + 60; i++) {
        final (id, h) = l[(i % l.length + l.length) % l.length];
        final a = im[id], hh = ch * h * .8, ww = hh * a.width / a.height, walk = id == 11 ? s * 22 : 0.0, hop = id == 11 || id == 6 ? math.sin(s * 5).abs() * 2 : 0.0;
        drawPic(c, a, Rect.fromLTWH(i * step - go + walk % 60, ground - 20 - hh - hop, ww, hh));
      }
      final o = other[q], gap2 = z.width * 1.5 + 260;
      for (var i = ((go * 2.1) / gap2).floor(); i * gap2 - go * 2.1 < z.width + 60; i++) {
        final (id, h) = o[(i % o.length + o.length) % o.length];
        final a = im[id], hh = ch * h * .92, ww = hh * a.width / a.height;
        drawPic(c, a, Rect.fromLTWH(i * gap2 - go * 2.1, ground - 6 - hh + math.sin(s * 21 + i) * .8, ww, hh));
      }
      c.restore();
    }
    // Lane marks
    for (var x = -(go % 62) - 62; x < z.width; x += 62) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, ground + 21, 34, 4.5), const Radius.circular(2)), Paint()..color = C.butter);
    }
    final cx = (z.width - cw) / 2 + math.sin(s * .7) * 7, bump = math.sin(s * 17) * .7 + math.sin(s * 5.3) * .8, r = v.wheels[0].$3 * cw, base = ground + 9;
    if (wet > 0) {
      // The road is a mirror when it is wet
      c.save();
      c.translate(cx, base);
      c.scale(1, -.5);
      drawPic(c, im[0], Rect.fromLTWH(0, -ch, cw, ch), o: .2 * wet);
      c.restore();
      final beam = Path()..moveTo(cx + cw * .96, base - ch * .47)..lineTo(cx + cw * 1.75, base - ch * .1)..lineTo(cx + cw * 1.75, base + 14)..lineTo(cx + cw * .96, base - ch * .38)..close();
      c.drawPath(beam, Paint()..shader = ui.Gradient.linear(Offset(cx + cw * .95, 0), Offset(cx + cw * 1.6, 0), [Color.fromRGBO(255, 240, 190, .6 * wet), const Color(0x00FFF0BE)]));
    }
    drawShade(c, Offset(cx + cw / 2, base), cw * .94, .3);
    c.save();
    c.translate(cx, base - ch + bump);
    c.translate(cw / 2, ch);
    c.rotate(math.sin(s * 3.1) * .0035);
    c.translate(-cw / 2, -ch);
    CarPainter(im[0], v, turn: go / r).paint(c, Size(cw, ch));
    c.restore();
    // Air in the dry, spray in the wet
    for (final w in v.wheels) {
      final o = Offset(cx + w.$1 * cw, base - 3);
      for (var i = 0; i < 9; i++) {
        final f = (s * 2.2 + i / 9 + w.$1) % 1, d = o + Offset(-r * (.6 + f * 2.1), -math.sin(f * math.pi) * r * (.35 + i % 3 * .28) * wet);
        if (wet > 0) c.drawCircle(d, 3.4 * (1 - f) + .6, Paint()..color = C.white.withValues(alpha: .85 * wet * (1 - f)));
      }
    }
    if (wet < 1) {
      for (var i = 0; i < 3; i++) {
        final f = (s * .9 + i / 3) % 1, y = base - ch * (.3 + i * .2);
        c.drawLine(Offset(cx - 14 - f * cw * .3, y), Offset(cx - 40 - f * cw * .3 - 30 * (1 - f), y), _line(C.white.withValues(alpha: (1 - wet) * .75 * math.sin(f * math.pi)), 3.4));
      }
    }
    // Close to the eye, fast
    for (var i = ((go * 1.7) / 900).floor(); i * 900 - go * 1.7 < z.width + 200; i++) {
      final a = im[i.isEven ? 10 : 8], hh = ch * (i.isEven ? .55 : .5);
      drawPic(c, a, Rect.fromLTWH(i * 900 - go * 1.7, z.height - card - hh * .42 + (wide ? 0 : 8), hh * a.width / a.height, hh));
    }
    if (wet > 0) {
      final pen = _line(C.white.withValues(alpha: .5 * wet), 2.2);
      for (var i = 0; i < 80; i++) {
        final vv = 1.2 + (i * .6180339 % .8), y = ((s * vv + i * .7548777) % 1) * (z.height + 60) - 40, x = (i * .5698403 % 1) * (z.width + 220) - y * .24;
        c.drawLine(Offset(x, y), Offset(x - 7, y + 28), pen);
      }
      for (var i = 0; i < 12; i++) {
        final f = (s * 1.4 + i * .31) % 1, x = (i * 131.7 - go * .0 + 40 * i) % z.width;
        c.drawOval(Rect.fromCenter(center: Offset(x, ground + 14 + i % 3 * 9), width: 26 * f, height: 6 * f), _line(C.white.withValues(alpha: .5 * wet * (1 - f)), 1.6));
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_RoadFilm o) => o.p != p || o.at != at || o.v != v;
}

/// ------------------------------------------------------------------ Three services. Every card plays its own story, over and over
class Ways extends StatelessWidget {
  const Ways({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final v = s.activeCar == null ? vehicles.first : vehicleById(s.activeCar!.vehicle);
        return PinStage(
            extra: 2,
            builder: (context, p, z) {
              final wide = z.width >= wideAt, g = gutter(context), h = z.height - (wide ? 60 : 34);
              final data = [
                (C.red, t('Come to us'), t('Book a time. We fit all four while you have chai.'), t('First fitting free')),
                (C.marigold, t('We collect your car'), t('Our driver picks it up, we fit the tyres and drive it back.'), t('{p} both ways', {'p': rupee(Config.pickupFee)})),
                (C.mint, t('Tyres to your door'), t('Unfitted, with invoice and warranty card.'), t('From {p} a tyre', {'p': rupee(Config.minPerTyre)})),
              ];
              return Stack(clipBehavior: Clip.hardEdge, children: [
                for (var i = 0; i < 3; i++)
                  () {
                    final inn = i == 0 ? 1.0 : ease(seg(p, (i - 1) * .5 + .06, i * .5 - .1)), over = i == 2 ? 0.0 : ease(seg(p, i * .5 + .06, i * .5 + .4)), d = data[i];
                    if (inn <= 0) return const SizedBox();
                    return Positioned(
                        left: g, right: g, top: 10 + i * 12 + (1 - inn) * (h + 60), height: h - 30,
                        child: Transform.scale(
                            scale: 1 - over * .06, alignment: Alignment.topCenter,
                            child: TickerMode(
                                enabled: over < .98,
                                child: Tile(
                                    bg: d.$1, height: h - 30, r: 34, padding: EdgeInsets.zero, pattern: .07,
                                    child: Stack(clipBehavior: Clip.hardEdge, children: [
                                      Positioned.fill(child: RepaintBoundary(child: WayFilm(i, v))),
                                      Positioned(
                                          left: wide ? 46 : 22, top: wide ? 40 : 24, width: wide ? z.width * .36 : z.width - 80,
                                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.$2, style: ts(wide ? 68 : math.min(42, z.width * .105), w: 800, c: C.ink(d.$1))), const SizedBox(height: 10), ConstrainedBox(constraints: BoxConstraints(maxWidth: wide ? 420 : 290), child: Text(d.$3, style: ts(wide ? 21 : 17, w: 600, c: C.ink(d.$1), h: 1.22))), const SizedBox(height: 12), Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(14)), child: Text(d.$4, style: ts(18, w: 750, c: C.butter)))])),
                                    ])))));
                  }(),
              ]);
            });
      });
}

/// 0 = a fitter walks your tyre to the showroom, 1 = your car comes and the driver hands you the key, 2 = the van brings tyres to the door.
class WayFilm extends StatelessWidget {
  final int kind;
  final Vehicle v;
  const WayFilm(this.kind, this.v, {super.key});
  @override
  Widget build(BuildContext context) => WithArt(switch (kind) { 0 => const ['w-fitter', 'tyre-side', 'showroom', 'strip-city', 'p-chai', 'n-lamp', 'n-chai', 'n-tree'], 1 => ['w-driver', v.img, 'strip-city', 'n-tree', 'n-lamp'], _ => const ['w-courier', 'van', 'strip-fort', 'n-tree', 'n-lamp'] }, builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _Way(kind, k, im, v))));
}

class _Way extends CustomPainter {
  final int kind;
  final ValueListenable<double> k;
  final List<ui.Image> im;
  final Vehicle v;
  _Way(this.kind, this.k, this.im, this.v) : super(repaint: k);
  static final _words = <String, TextPainter>{};
  void _say(Canvas c, String s, Offset at, {required double show, required double max, double size = 28, Color col = C.maroon}) {
    if (show <= .01) return;
    final w = _words['$s$size'] ??= _tp(s, hand(size, c: col));
    c.save();
    c.translate(math.min(at.dx, max - w.width - 14), at.dy);
    c.rotate(-.1);
    c.scale(.6 + .4 * show);
    c.clipRect(Rect.fromLTWH(-4, -8, (w.width + 8) * show.clamp(0, 1), w.height + 16));
    w.paint(c, Offset.zero);
    c.restore();
  }

  void _person(Canvas c, String who, ui.Image a, double left, double floor, double h, double dist, double stop, {double o = 1, ui.Image? tyre}) {
    if (o <= 0) return;
    final r = rigs[who]!, s = Size(r.size.width * h / r.size.height, h), sole = r.a.sole / r.size.height * h;
    drawShade(c, Offset(left + s.width * .45, floor), s.width * .6);
    c.save();
    c.translate(left, floor - sole);
    if (o < 1) c.saveLayer(Rect.fromLTWH(-20, -20, s.width + 40, s.height + 40), Paint()..color = Color.fromRGBO(0, 0, 0, o));
    WalkPainter(r, a, dist, stop: stop, held: tyre == null ? null : (c, q) {
      final u = r.size.height / 1254, rad = 276 * u;
      c.save();
      c.translate(888 * u, r.a.sole - rad);
      c.rotate(dist / q / rad);
      drawPic(c, tyre, Rect.fromCircle(center: Offset.zero, radius: rad));
      c.restore();
    }).paint(c, s);
    if (o < 1) c.restore();
    c.restore();
  }

  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 5.0 : k.value, wide = z.width > 800, floor = z.height - (wide ? 40 : 34), room = z.height * (wide ? .86 : .6);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & z, const Radius.circular(34)));
    void street(ui.Image strip, double x, Color tint) {
      // A slow sun behind every story
      final sr = room * .34, sun = Offset(z.width * (wide ? .72 : .7), floor - room * .72), ray = _line(C.butter.withValues(alpha: .28), sr * .075);
      c.drawCircle(sun, sr, Paint()..color = C.butter.withValues(alpha: .3));
      for (var i = 0; i < 14; i++) {
        final a = i * math.pi / 7 + s * .13, l = sr * (1.16 + .04 * math.sin(s * 2 + i));
        c.drawLine(sun + Offset.fromDirection(a, l), sun + Offset.fromDirection(a, l + sr * .18), ray);
      }
      drawStrip(c, strip, Rect.fromLTWH(0, floor - room * .5 - 10, z.width, room * .5), x * .35, o: .8, f: ColorFilter.mode(tint, BlendMode.srcATop));
      c.drawRect(Rect.fromLTRB(0, floor - 14, z.width, z.height), Paint()..color = C.maroon);
      for (var q = -(x % 52) - 52; q < z.width; q += 52) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(q, floor + 14, 28, 4), const Radius.circular(2)), Paint()..color = C.marigold);
      }
    }

    if (kind == 0) {
      // The camera walks along; every so often our showroom comes past and he stops for a moment.
      const len = 7.8;
      final h = math.min(room * .88, wide ? 520.0 : 360.0), bw = wide ? 820.0 : z.width * 1.34, side = z.width + bw + 60, n = (s / len).floor(), f = (s / len) % 1, going = _ramp(f), x = side * (n + going), moving = f < .74, stop = moving ? ease(seg(f, .68, .74)) : 1 - ease(seg(f, .975, 1));
      street(im[3], x, const Color(0x66E0301E));
      for (var i = ((x - 400) / (side / 3)).floor(); i * side / 3 - x < z.width; i++) {
        if (i % 3 == 0) continue;
        final a = im[(i % 3 + 3) % 3 == 1 ? 5 : 7], hh = room * (wide ? .48 : .74);
        drawPic(c, a, Rect.fromLTWH(i * side / 3 - x + z.width * .3, floor - 12 - hh, hh * a.width / a.height, hh));
      }
      for (var i = n; i <= n + 1; i++) {
        final l = i * side - x + z.width * (wide ? .8 : .71) - bw * .504, r = Rect.fromLTWH(l, floor - 12 - bw / shopAspect, bw, bw / shopAspect);
        if (l < z.width && l + bw > 0) drawShop(c, im[2], r, s * 1.7);
      }
      final left = wide ? z.width * .42 : -h * .06;
      _person(c, 'fitter', im[0], left, floor + 10, h, x, stop, tyre: im[1]);
      final cup = back(seg(f, .76, .82)) * (1 - ease(seg(f, .96, .99)));
      if (cup > .02) {
        final hh = h * .19, o = Offset(math.min(left + h * .98, z.width - h * .1), floor + 14);
        c.save();
        c.translate(o.dx, o.dy);
        c.scale(cup);
        drawPic(c, im[4], Rect.fromLTWH(-hh * .36, -hh, hh * .72, hh));
        c.restore();
      }
      _say(c, t('chai is ready!'), Offset(left + h * .42, floor - h * 1.0), col: C.butter, max: z.width, show: seg(f, .78, .86) * (1 - seg(f, .95, .99)), size: wide ? 34 : 25);
    } else {
      final own = kind == 1, len = 9.6, q = s % len, cw = math.min(z.width * (own ? .9 : .92), wide ? 640.0 : 440.0), ar = own ? v.ar : van.ar, ch = cw / ar, cx = wide ? z.width * .97 - cw - (own ? 170 : 210) : (own ? 8.0 : 6.0), base = floor - 2;
      street(im[2], own ? 120 : 420, own ? const Color(0x55FFB52E) : const Color(0x6613794A));
      for (final (i, fx) in [(4, wide ? .44 : .06), (3, .8)]) {
        final a = im[i], hh = room * .78;
        drawPic(c, a, Rect.fromLTWH(z.width * fx, floor - 12 - hh, hh * a.width / a.height, hh), o: .95);
      }
      final inn = out(seg(q, 0, 1.9)), off = math.pow(seg(q, 7.6, 9.4), 2).toDouble(), x = (inn - 1) * (cx + cw + 40) + off * (z.width - cx + 40), dip = q > 1.35 && q < 2.6 ? math.sin((q - 1.35) * 9) * math.exp(-(q - 1.35) * 3.4) * .014 : 0.0;
      drawShade(c, Offset(cx + x + cw / 2, base + 1), cw * .94, .25);
      c.save();
      c.translate(cx + x + cw * .2, base);
      c.rotate(dip);
      c.translate(-cw * .2, -ch);
      if (own) {
        CarPainter(im[1], v, turn: x == 0 ? 0 : x / (v.wheels[0].$3 * cw)).paint(c, Size(cw, ch));
      } else {
        drawVan(c, im[1], cw, roll: x, spin: s * 1.7);
      }
      c.restore();
      // Whoever drove gets out and walks up to you
      final h = own ? math.min(cw * .74, room * .82) : math.min(cw * .72, room * .82), fw = h * 1024 / 1536, door = cx + cw * (own ? .22 : .3), goal = wide ? cx + cw - fw * .35 : z.width - fw * (own ? 1.02 : .98), w = seg(q, 2.1, 4.3), left = mix(door, goal, 1 - math.pow(1 - w, 1.25).toDouble()) + 0, seen = ease(seg(q, 2.05, 2.35)) * (1 - ease(seg(q, 7.0, 7.35)));
      if (seen > 0) _person(c, own ? 'driver' : 'courier', im[0], left, floor + 12, h, left - door, halt(w, .82), o: seen);
      final hi = back(seg(q, 4.3, 4.7)) * (1 - seg(q, 6.7, 7));
      if (own) {
        // The key swings and glints
        final key = Offset(left + fw * .885, floor + 12 - h * (.97 - .345));
        if (q > 4.3 && q < 6.8) {
          for (var i = 0; i < 6; i++) {
            final f = (q * 1.3 + i / 6) % 1, a = -2.6 + i * .7;
            c.drawLine(key + Offset.fromDirection(a, h * .07 + f * h * .05), key + Offset.fromDirection(a, h * .09 + f * h * .06), _line(C.red.withValues(alpha: math.sin(f * math.pi)), 3));
          }
        }
        _say(c, t('your key!'), Offset(key.dx - h * .2, key.dy - h * .36), max: z.width, show: hi.clamp(0, 1), size: wide ? 34 : 27);
      } else {
        final m = Offset(left + fw * .5, floor - h * 1.12);
        _say(c, t('ding dong!'), m, max: z.width, show: hi.clamp(0, 1), size: wide ? 34 : 27);
      }
    }
    c.restore();
  }

  /// Distance over one round: sets off, walks, slows down, rests.
  static double _ramp(double f) => f < .74 ? _soft(f / .74) : 1;
  static double _soft(double t) => t < .08 ? t * t / .16 / .88 : t > .84 ? 1 - math.pow((1 - t) / .16, 2) * .08 / .88 * 1 : (t - .04) / .88;
  @override
  bool shouldRepaint(_Way o) => o.v != v || o.im != im;
}

/// ------------------------------------------------------------------ Tools that bring people back
class Helpers extends StatelessWidget {
  const Helpers({super.key});
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final d = [
      (C.cream, t('Compare two sizes'), t('See what a new size does to your speedometer'), '/size-lab', 0),
      (C.marigold, t('Book a service'), t('Balancing, alignment, nitrogen. Price first'), '/service', 1),
      (C.mint, t('Care and warranty'), t('What is covered, and what keeps a tyre alive'), '/care', 2),
      (C.blush, t('Tell a friend'), t('A code to share when they need tyres'), '/refer', 3),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // Kept apart from new tyres, and said plainly (client change 9).
      Padding(padding: const EdgeInsets.only(top: 34), child: Tile(bg: C.maroon, pattern: .07, height: 124, padding: EdgeInsets.zero, onTap: () => Go.to(context, '/renewed'), label: t('Retread & refurbished'), child: Stack(clipBehavior: Clip.hardEdge, children: [
        Positioned(right: -18, bottom: -30, child: Clock(builder: (_, k) => Transform.rotate(angle: calm() ? 0 : k * .6, child: const Pic('tyre-hcv', w: 150, h: 150, cache: 400)))),
        Positioned(left: 20, top: 20, right: 130, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Retread & refurbished'), style: ts(23, w: 800, h: 1.05)), const SizedBox(height: 6), Text(t('Lower price, clearly marked as not new'), style: ts(15, w: 600, h: 1.15))])),
      ]))),
      H2(t('After you buy, too'), size: wide ? 48 : 34),
      Cols(wide ? 4 : 2, [
        for (var i = 0; i < 4; i++)
          Reveal(
              from: Offset(i.isEven ? -70 : 70, 40), turn: i.isEven ? -.06 : .06,
              child: Tile(
                  bg: d[i].$1, height: 280, padding: EdgeInsets.zero, label: '${d[i].$2}. ${d[i].$3}', onTap: () => Go.to(context, d[i].$4),
                  child: Stack(fit: StackFit.expand, children: [
                    HelpScene(d[i].$5),
                    Positioned(left: 16, top: 15, right: 12, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d[i].$2, style: ts(22, w: 800, h: 1.05)), const SizedBox(height: 5), Text(d[i].$3, style: ts(15, w: 550, h: 1.2))])),
                  ])))
      ]),
    ]);
  }
}

class HelpScene extends StatelessWidget {
  final int kind;
  const HelpScene(this.kind, {super.key});
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: WithArt(const ['tyre-side', 'i-service', 'i-care', 'i-refer', 'i-compare'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _HelpFilm(kind, k, im)))));
}

class _HelpFilm extends CustomPainter {
  final int kind;
  final ValueListenable<double> k;
  final List<ui.Image> im;
  _HelpFilm(this.kind, this.k, this.im) : super(repaint: k);
  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 1.2 : k.value, w = z.width, h = z.height, o = Offset(w / 2, h);
    if (kind == 0) {
      // Same road, same speed: the smaller tyre has to turn more often.
      final floor = h - 22, x = s * 60;
      c.drawRect(Rect.fromLTRB(0, floor, w, h), Paint()..color = C.maroon);
      for (var q = -(x % 40); q < w; q += 40) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(q, floor + 9, 22, 3.5), const Radius.circular(2)), Paint()..color = C.marigold);
      }
      final breathe = math.sin(s * 1.1) * .5 + .5;
      for (final (cx, r) in [(w * .31, 47.0), (w * .75, mix(27, 39, breathe))]) {
        drawShade(c, Offset(cx, floor + 1), r * 1.7);
        c.save();
        c.translate(cx, floor - r);
        c.rotate(x / r);
        drawPic(c, im[0], Rect.fromCircle(center: Offset.zero, radius: r));
        c.restore();
        c.drawCircle(Offset(cx, floor - r), r * .1, Paint()..color = C.red);
      }
      final top = floor - 94, y2 = floor - mix(27, 39, breathe) * 2, pen = _line(C.red, 2.6);
      for (var q = w * .08; q < w * .96; q += 11) {
        c.drawLine(Offset(q, top), Offset(q + 5, top), pen);
      }
      c.drawLine(Offset(w * .75, top + 3), Offset(w * .75, y2 - 3), pen);
    } else if (kind == 1) {
      final hub = Offset(w * .32, h - 58), r = 48.0, q = s % 3.2, i = (s / 3.2 * 1).floor(), turn = i * 2 * math.pi / 5 + ease(seg(q, 2.5, 3.1)) * 2 * math.pi / 5, on = q > .5 && q < 1.9;
      c.save();
      c.translate(hub.dx, hub.dy);
      c.rotate(turn);
      drawPic(c, im[0], Rect.fromCircle(center: Offset.zero, radius: r));
      c.drawCircle(Offset.zero, r * .56, Paint()..color = const Color(0xFFE4DED8));
      for (var n = 0; n < 5; n++) {
        c.drawCircle(Offset.fromDirection(n * 2 * math.pi / 5, r * .32), 4.6, Paint()..color = C.maroon);
      }
      c.restore();
      final gh = 112.0, gw = gh * im[1].width / im[1].height, pull = 1 - ease(seg(q, 0, .45)) + ease(seg(q, 2, 2.5)), sh = on ? math.sin(s * 150) * 1.2 : 0.0, nut = hub + Offset(r * .32, 0);
      drawPic(c, im[1], Rect.fromLTWH(nut.dx + pull * 26 + sh, nut.dy - gh * .19, gw, gh));
      if (on) {
        for (var n = 0; n < 8; n++) {
          final f = (s * 3 + n * .37) % 1, a = 2.0 + n * .33, p = nut + Offset.fromDirection(a, 8 + f * 26);
          c.drawLine(p, p + Offset.fromDirection(a, 7 * (1 - f)), _line(Color.lerp(C.white, C.red, f)!, 2.4 * (1 - f) + .4));
        }
      }
    } else if (kind == 2) {
      // The card lands, a light runs over the seal
      final q = s % 4.6, land = Curves.bounceOut.transform(seg(q, 0, .8)), ww = math.min(w * .74, 150.0), hh = ww * im[2].height / im[2].width, m = Offset(w * .52, h - 18 - hh / 2 - (1 - land) * 190 + ease(seg(q, 4.1, 4.6)) * 190);
      drawShade(c, Offset(w * .52, h - 12), ww * land, .16);
      c.save();
      c.translate(m.dx, m.dy);
      c.rotate((1 - land) * .5 + math.sin(s * 1.5) * .025);
      final r = Rect.fromCenter(center: Offset.zero, width: ww, height: hh);
      drawPic(c, im[2], r);
      final g = seg(q, 1.2, 2.1);
      if (g > 0 && g < 1) {
        c.clipRect(r);
        final x = r.left - 30 + g * (ww + 60);
        c.drawPath(Path()..addPolygon([Offset(x, r.top), Offset(x + 22, r.top), Offset(x, r.bottom), Offset(x - 22, r.bottom)], true), Paint()..color = const Color(0x88FFFFFF));
      }
      c.restore();
      for (var n = 0; n < 5; n++) {
        final f = seg(q, .75, 1.3), a = -2.7 + n * .56;
        if (f > 0 && f < 1) c.drawLine(Offset(m.dx, m.dy) + Offset.fromDirection(a, ww * (.55 + f * .12)), Offset(m.dx, m.dy) + Offset.fromDirection(a, ww * (.6 + f * .2)), _line(C.leaf.withValues(alpha: 1 - f), 4));
      }
    } else {
      final q = s % 2.4, up = math.sin(seg(q, .1, 1) * math.pi), squash = q < .1 ? 1 - math.sin(q / .1 * math.pi) * .08 : q > 1 && q < 1.25 ? 1 - math.sin((q - 1) / .25 * math.pi) * .1 : 1.0, hh = 118.0, ww = hh * im[3].width / im[3].height, floor = h - 14;
      drawShade(c, Offset(o.dx, floor), ww * (1 - up * .35), .2);
      // Hearts and coins fly out when it lands
      for (var n = 0; n < 7; n++) {
        final f = seg(q, 1.02, 1.95), a = -2.75 + n * .4, d = f * (56 + n % 3 * 16), p = Offset(o.dx, floor - hh * .55) + Offset(math.cos(a) * d, math.sin(a) * d + f * f * 46);
        if (f <= 0 || f >= 1) continue;
        final col = [C.red, C.marigold, C.maroon][n % 3].withValues(alpha: 1 - f * f);
        if (n.isEven) {
          final e = 6.5;
          c.drawPath(Path()..moveTo(p.dx, p.dy + e)..cubicTo(p.dx - e * 2, p.dy - e * .4, p.dx - e * .7, p.dy - e * 1.6, p.dx, p.dy - e * .5)..cubicTo(p.dx + e * .7, p.dy - e * 1.6, p.dx + e * 2, p.dy - e * .4, p.dx, p.dy + e), Paint()..color = col);
        } else {
          c.drawCircle(p, 5.5, Paint()..color = col);
        }
      }
      c.save();
      c.translate(o.dx, floor - up * 30);
      c.rotate(math.sin(seg(q, .1, 1) * math.pi * 2) * .1);
      c.scale(2 - squash, squash);
      drawPic(c, im[3], Rect.fromLTWH(-ww / 2, -hh, ww, hh));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_HelpFilm o) => false;
}

/// ------------------------------------------------------------------ The evening street under our name
class Foot extends StatelessWidget {
  const Foot({super.key});
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context), g = gutter(context), w = MediaQuery.sizeOf(context).width, lh = math.min(w * .3, 250.0);
    Widget maybe(Widget c) => wide ? Expanded(child: c) : c;
    return Padding(
        padding: const EdgeInsets.only(top: 44),
        child: ColoredBox(
            color: C.maroon,
            child: DefaultTextStyle(
                style: ts(17, c: C.butter),
                child: Stack(children: [
                  const Pattern(o: .06, c: C.butter, wind: Offset(6, -8)),
                  Positioned(left: 0, right: 0, bottom: 0, height: lh + 210, child: RepaintBoundary(child: WithArt(const ['strip-city', 'strip-fort', 't-auto', 't-scooter', 't-truck', 't-bus', 't-cycle', 'van'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(painter: _Evening(k, im)))))),
                  Padding(
                      padding: EdgeInsets.fromLTRB(g, 38, g, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Flex(direction: wide ? Axis.horizontal : Axis.vertical, crossAxisAlignment: wide ? CrossAxisAlignment.center : CrossAxisAlignment.stretch, children: [
                          maybe(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Your service partner'), style: ts(wide ? 68 : 42, w: 800)), const SizedBox(height: 10), Text(partnerLines(myPartner(store)), style: ts(18, w: 550)), const SizedBox(height: 18), Wrap(spacing: 8, runSpacing: 8, children: [Btn(t('Get help'), kind: Kind.cream, onTap: () => Go.to(context, '/help')), Btn(t('Book a service'), kind: Kind.marigold, onTap: () => Go.to(context, '/service'))])])),
                          const SizedBox(height: 18, width: 24),
                          maybe(Passing(builder: (_, p, k) => Transform.translate(offset: Offset(0, (1 - out(p * 1.5)) * 80), child: k), child: const ShopFront())),
                        ]),
                        SizedBox(height: wide ? 60 : 40),
                        Passing(builder: (_, p, _) => Center(child: Logo(h: lh, ink: C.butter, tyre: C.marigold, turn: p * 14))),
                        const SizedBox(height: 118),
                        Text(t('Demo version. Prices, stock and service areas are samples.'), textAlign: TextAlign.center, style: ts(14, c: const Color(0xFFE9C9BE))),
                        SizedBox(height: 22 + MediaQuery.paddingOf(context).bottom),
                      ])),
                ]))));
  }
}

class _Evening extends CustomPainter {
  final ValueListenable<double> k;
  final List<ui.Image> im;
  _Evening(this.k, this.im) : super(repaint: k);
  @override
  void paint(Canvas c, Size z) {
    final s = k.value, floor = z.height - 66, h = math.min(z.width * .42, 230.0);
    for (var i = 0; i < 34; i++) {
      final x = (i * 137.5) % z.width, y = (i * 61.7) % (z.height * .6), a = .25 + .5 * math.pow(math.sin(s * (.6 + i % 5 * .2) + i), 2);
      c.drawCircle(Offset(x, y), 1.2 + i % 3 * .5, Paint()..color = C.butter.withValues(alpha: a * .8));
    }
    drawStrip(c, im[1], Rect.fromLTWH(0, floor - h * .95, z.width, h * .95), s * 5, f: const ColorFilter.mode(Color(0xFF64141F), BlendMode.srcIn));
    drawStrip(c, im[0], Rect.fromLTWH(0, floor - h * .66, z.width, h * .66), s * 14, f: const ColorFilter.mode(Color(0xFF7D1B27), BlendMode.srcIn));
    c.drawRect(Rect.fromLTRB(0, floor, z.width, z.height), Paint()..color = const Color(0xFF35070E));
    for (var x = -(s * 34 % 56); x < z.width; x += 56) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, floor + 13, 30, 3.5), const Radius.circular(2)), Paint()..color = C.marigold);
    }
    // Evening traffic, lamps lit
    const l = [(2, .3, 46.0), (6, .3, 26.0), (5, .5, 40.0), (3, .26, 58.0), (4, .5, 36.0)];
    final far = z.width + 900;
    for (final (i, q) in l.indexed) {
      final a = im[q.$1], hh = h * q.$2, ww = hh * a.width / a.height, x = z.width + 40 - ((s * q.$3 + i * far / 5) % far), y = floor + 4 - hh + math.sin(s * 18 + i) * .6;
      if (x < -ww - 90 || x > z.width) continue;
      if (q.$1 != 6) c.drawPath(Path()..addPolygon([Offset(x + 4, y + hh * .62), Offset(x - 84, y + hh * .52), Offset(x - 84, y + hh * 1.02), Offset(x + 4, y + hh * .76)], true), Paint()..shader = ui.Gradient.linear(Offset(x, 0), Offset(x - 84, 0), const [Color(0x88FFE9A8), Color(0x00FFE9A8)]));
      drawPic(c, a, Rect.fromLTWH(x, y, ww, hh));
    }
    // Our van goes the other way, closer to us
    final vw = h * .86, vx = ((s * 52) % (z.width + 1000)) - vw - 60;
    if (vx < z.width) {
      c.drawPath(Path()..addPolygon([Offset(vx + vw * .95, floor - vw * .08), Offset(vx + vw + 110, floor - vw * .12), Offset(vx + vw + 110, floor + 30), Offset(vx + vw * .95, floor - vw * .02)], true), Paint()..shader = ui.Gradient.linear(Offset(vx + vw, 0), Offset(vx + vw + 110, 0), const [Color(0x99FFE9A8), Color(0x00FFE9A8)]));
      c.save();
      c.translate(vx, floor + 24 - vw / van.ar);
      drawVan(c, im[7], vw, roll: vx, spin: s * 1.7);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Evening o) => false;
}
