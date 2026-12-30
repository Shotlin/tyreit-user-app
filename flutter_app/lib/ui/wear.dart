import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../data/vehicles.dart';
import 'art.dart';
import 'kit.dart';
import 'motion.dart';
import 'theme.dart';

/// New car tyres start near this depth.
const newDepth = 8.0, legalDepth = 1.6;
Color wearColor(double mm) => mm >= 4 ? Color.lerp(C.marigold, C.mint, seg(mm, 4, 5))! : mm >= 2 ? Color.lerp(C.red, C.marigold, seg(mm, 2, 3))! : C.red;

String wearWord(double mm) => mm > 6 ? t('Like new') : mm > 4 ? t('Good grip') : mm > 2.4 ? t('Plan a change') : mm > legalDepth ? t('Almost gone') : t('Change it now');
String wearWhy(double mm) => mm > 4 ? t('Deep grooves. Water has room to get out of the way.') : mm > 2.4 ? t('Still legal, but rain needs more road to stop.') : mm > legalDepth ? t('The red bars are nearly level with the rubber.') : t('Level with the red bars. Below 1.6 mm is not legal.');

/// The same tyre from new to bald, 30 rendered steps.
class WornTyre extends StatelessWidget {
  final double mm, w, h;
  const WornTyre(this.mm, {super.key, required this.w, required this.h});
  @override
  Widget build(BuildContext context) => SeqView(Seq('wear', 30, width: seqWidth(context, w, 900), reach: 4, coarse: 3), at: (1 - mm / newDepth).clamp(0, 1) * 29, w: w, h: h);
}

/// A cut through the tread: rubber blocks, water between them and the red wear bar at 1.6 mm.
class GrooveCut extends StatelessWidget {
  final double mm;
  const GrooveCut(this.mm, {super.key});
  @override
  Widget build(BuildContext context) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _Groove(mm, k)));
}

class _Groove extends CustomPainter {
  final double mm;
  final ValueListenable<double> k;
  _Groove(this.mm, this.k) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) {
    // Upside down, as on the car: rubber above, road below. The gap is what water has to escape.
    final road = s.height - 20, unit = (s.height - 50) / newDepth, gap = mm * unit, top = road - gap, bw = s.width / 4.0, rub = Paint()..color = C.rubber;
    c.drawRect(Rect.fromLTRB(0, road, s.width, s.height), Paint()..color = const Color(0xFF6E5A57));
    c.save();
    c.clipRect(Rect.fromLTRB(0, 0, s.width, road));
    final water = math.min(gap * .82, 3.4 * unit);
    if (water > 1) {
      final p = Path()..moveTo(0, road);
      for (var x = 0.0; x <= s.width; x += 6) {
        p.lineTo(x, road - water + math.sin(x * .09 + k.value * 4) * math.min(2.5, water * .2));
      }
      c.drawPath(p..lineTo(s.width, road)..close(), Paint()..color = const Color(0xFF6FB4C9));
      for (var i = 0; i < 12; i++) {
        final f = (k.value * .8 + i / 12) % 1;
        c.drawCircle(Offset(f * (s.width + 20) - 10, road - water * (.25 + i % 3 * .25)), 1.8, Paint()..color = const Color(0xCCFFFFFF));
      }
    }
    c.drawRect(Rect.fromLTRB(0, 0, s.width, top), rub);
    for (var i = 0; i < 4; i++) {
      c.drawRRect(RRect.fromRectAndCorners(Rect.fromLTRB(i * bw + bw * .2, top - 4, i * bw + bw * .8, road), bottomLeft: const Radius.circular(4), bottomRight: const Radius.circular(4)), rub);
    }
    // Wear bar: sits 1.6 mm above the road side of a legal tyre
    final bar = math.min(gap, gap - 0) - legalDepth * unit;
    for (final i in [1, 2, 3]) {
      c.drawRect(Rect.fromLTRB(i * bw - bw * .2, top - 1, i * bw + bw * .2, math.max(top + 3, road - math.max(0, bar))), Paint()..color = C.red);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Groove o) => o.mm != mm;
}

/// Two stops on a wet road. A picture of the idea, with no numbers we cannot prove.
class WetStop extends StatelessWidget {
  final double mm;
  final Vehicle v;
  const WetStop(this.mm, this.v, {super.key});
  @override
  Widget build(BuildContext context) => WithArt([v.img], builder: (_, im) => Live(builder: (_, k) => CustomPaint(size: Size.infinite, painter: _Stop(mm, v, im[0], k, t('new'), t('yours')))));
}

class _Stop extends CustomPainter {
  final double mm;
  final Vehicle v;
  final ui.Image im;
  final ValueListenable<double> k;
  final String a, b;
  _Stop(this.mm, this.v, this.im, this.k, this.a, this.b) : super(repaint: k);
  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 3.0 : k.value % 4.4, cw = carW(v, math.min(z.width * .36, 130.0)), ch = cw / v.ar, worse = Curves.easeIn.transform((1 - mm / newDepth).clamp(0, 1)), lane = z.height / 2;
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & z, const Radius.circular(20)));
    c.drawRect(Offset.zero & z, Paint()..color = C.night);
    for (final (i, far) in [(0, .0), (1, worse)]) {
      final y = lane * i + lane - 11, stop = z.width * mix(.24, .6, far), brake = z.width * .1, t0 = .3, run = seg(s, 0, t0 + 1.4 + far * .7), x = mix(-cw * 1.1, stop, 1 - math.pow(1 - run, 2.1).toDouble()), spin = run > .45 && run < .995;
      c.drawLine(Offset(0, y + 6), Offset(z.width, y + 6), Paint()
        ..color = const Color(0x33FFFFFF)
        ..strokeWidth = 2);
      if (x > brake) c.drawLine(Offset(brake + cw * .2, y + 1), Offset(x + cw * .2, y + 1), Paint()..color = (i == 0 ? C.mint : wearColor(mm)).withValues(alpha: .9)..strokeWidth = 5..strokeCap = StrokeCap.round);
      c.save();
      c.translate(x + cw * .2, y);
      c.rotate(spin ? .022 : 0);
      c.translate(-cw * .2, -ch);
      CarPainter(im, v, turn: x / (v.wheels[0].$3 * cw)).paint(c, Size(cw, ch));
      c.restore();
      if (spin) {
        for (final w in v.wheels) {
          for (var n = 0; n < 6; n++) {
            final f = (k.value * 3 + n / 6) % 1;
            c.drawCircle(Offset(x + w.$1 * cw - 6 - f * 26, y - 2 - math.sin(f * math.pi) * (6 + n % 3 * 5)), 2.4 * (1 - f) + .5, Paint()..color = Colors.white.withValues(alpha: .8 * (1 - f)));
          }
        }
      }
      final w = TextPainter(text: TextSpan(text: i == 0 ? a : b, style: ts(15, w: 750, c: C.butter, h: 1.1)), textDirection: TextDirection.ltr)..layout();
      w.paint(c, Offset(12, lane * i + 8));
    }
    final rain = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 34; i++) {
      final y = ((k.value * (1.3 + i * .618 % .6) + i * .7548777) % 1) * (z.height + 30) - 20, x = (i * .5698403 % 1) * (z.width + 40) - y * .15;
      c.drawLine(Offset(x, y), Offset(x - 3, y + 14), rain);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Stop o) => o.mm != mm || o.v != v;
}

/// Drag the tyre along the road: left is new, right is worn. The picture, the cut and the words all follow the finger.
class WearSlider extends StatefulWidget {
  final double mm;
  final ValueChanged<double> onChanged;
  final Color ink;
  const WearSlider({super.key, required this.mm, required this.onChanged, this.ink = C.maroon});
  @override
  State<WearSlider> createState() => _WearSliderState();
}

class _WearSliderState extends State<WearSlider> {
  int last = 0;
  void _set(double x, double w) {
    final mm = ((1 - ((x - 32) / (w - 64)).clamp(0.0, 1.0)) * (newDepth - .5) + .5), r = (mm * 10).round() / 10;
    if ((r * 2).round() != last) {
      last = (r * 2).round();
      Feel.tick();
    }
    widget.onChanged(r);
  }

  @override
  Widget build(BuildContext context) => Semantics(
      slider: true, label: t('Tread depth'), value: '${widget.mm.toStringAsFixed(1)} mm', increasedValue: '${math.min(newDepth, widget.mm + .5).toStringAsFixed(1)} mm', decreasedValue: '${math.max(.5, widget.mm - .5).toStringAsFixed(1)} mm', onIncrease: () => widget.onChanged(math.min(newDepth, widget.mm + .5)), onDecrease: () => widget.onChanged(math.max(.5, widget.mm - .5)),
      child: LayoutBuilder(builder: (_, b) {
        final w = b.maxWidth, f = 1 - (widget.mm - .5) / (newDepth - .5), x = 32 + f * (w - 64);
        return GestureDetector(
            behavior: HitTestBehavior.opaque, onHorizontalDragStart: (d) => _set(d.localPosition.dx, w), onHorizontalDragUpdate: (d) => _set(d.localPosition.dx, w), onTapUp: (d) => _set(d.localPosition.dx, w),
            child: SizedBox(
                height: 68, width: w,
                child: Stack(children: [
                  Positioned(left: 0, right: 0, top: 17, height: 34, child: Container(decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(17)), child: CustomPaint(painter: _RoadDash()))),
                  // Where the law draws the line
                  Positioned(left: 32 + (1 - (legalDepth - .5) / (newDepth - .5)) * (w - 64) - 2, top: 10, child: Container(width: 4, height: 48, decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(2), border: Border.all(color: C.butter, width: .8)))),
                  Positioned(left: x - 34, top: 0, child: Transform.rotate(angle: x / 30, child: Container(width: 68, height: 68, padding: const EdgeInsets.all(5), decoration: const BoxDecoration(shape: BoxShape.circle, color: C.butter), child: const Pic('tyre-side', cache: 180)))),
                ])));
      }));
}

class _RoadDash extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    for (var x = 18.0; x < s.width - 18; x += 30) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, s.height / 2 - 2, 16, 4), const Radius.circular(2)), Paint()..color = C.marigold);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// "Does yours look like this?" One tyre that wears under your finger, and plain words about what that means.
class TreadCheck extends StatefulWidget {
  final VoidCallback onCheck;
  const TreadCheck({super.key, required this.onCheck});
  @override
  State<TreadCheck> createState() => _TreadCheckState();
}

class _TreadCheckState extends State<TreadCheck> {
  double? own;
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final wide = isWide(context), v = s.activeCar == null ? vehicles.first : vehicleById(s.activeCar!.vehicle);
        // Until a finger takes over it shows by itself what the slider does.
        return own != null || calm() ? _face(context, own ?? 5, wide, v) : Clock(builder: (c, k) {
          final q = k % 11, mm = q < 1.2 ? 8.0 : q < 6 ? mix(8, 1.2, ease(seg(q, 1.2, 6))) : q < 7.6 ? 1.2 : mix(1.2, 8, ease(seg(q, 7.6, 10.4)));
          return _face(c, (mm * 10).round() / 10, wide, v);
        });
      });
  Widget _face(BuildContext context, double mm, bool wide, Vehicle v) {
    final bg = wearColor(mm), ink = mm < 2.4 ? C.white : C.maroon, soft = mm < 2.4 ? const Color(0xFFFFE9E4) : C.mute;
    Widget panel(String title, Widget child) => Expanded(child: Container(clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(13, 9, 10, 6), child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15, w: 700, c: C.maroon))), Expanded(child: child)])));
    return Container(
        height: wide ? 660 : 892, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(34)),
        child: LayoutBuilder(builder: (_, b) {
          final w = b.maxWidth, tw = wide ? math.min(w * .5, 600.0) : math.min(w * 1.02, 460.0), th = tw * 860 / 900;
          final words = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('Does yours look like this?'), style: ts(wide ? 60 : 38, w: 800, c: ink)),
            const SizedBox(height: 8),
            Text(t('Roll the tyre along the road until the tread looks like yours.'), style: ts(17, w: 600, c: ink, h: 1.22)),
          ]);
          final read = Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Container(padding: const EdgeInsets.fromLTRB(14, 7, 14, 7), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(18)), child: Text.rich(TextSpan(children: [TextSpan(text: mm.toStringAsFixed(1), style: ts(34, w: 800, c: C.butter, tab: true, h: 1.05)), TextSpan(text: ' mm', style: ts(17, w: 700, c: C.butter))]))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(wearWord(mm), key: ValueKey(wearWord(mm)), maxLines: 1, style: ts(24, w: 800, c: ink)), Text(wearWhy(mm), maxLines: 2, style: ts(14.5, w: 600, c: soft, h: 1.16))])),
          ]);
          final info = SizedBox(height: 150, child: Row(children: [panel(t('Room for water'), GrooveCut(mm)), const SizedBox(width: gap), panel(t('Stopping in the rain'), Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 6), child: WetStop(mm, v)))]));
          final foot = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            read, const SizedBox(height: 10),
            WearSlider(mm: mm, ink: ink, onChanged: (x) => setState(() => own = x)),
            Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(t('new'), style: ts(15, w: 700, c: ink)), Text(t('1.6 mm, the legal limit'), style: ts(15, w: 700, c: ink))])),
            info, const SizedBox(height: 10),
            Btn(t('Check my tyres'), icon: 'gauge', kind: Kind.dark, full: true, onTap: widget.onCheck),
            const SizedBox(height: 6),
            Text(t('Drawing, not a measurement. The service partner measures it free.'), textAlign: TextAlign.center, style: ts(13.5, w: 550, c: soft)),
          ]);
          final glow = Container(width: tw * .8, height: tw * .8, decoration: BoxDecoration(shape: BoxShape.circle, color: C.white.withValues(alpha: .3)));
          return Stack(children: [
            Pattern(o: .07, c: ink),
            if (wide) ...[
              Positioned(right: w * .02 + tw * .1, top: 60, child: glow),
              Positioned(right: w * .02, bottom: -th * .06, child: WornTyre(mm, w: tw, h: th)),
              Positioned(left: 44, top: 34, width: w * .44, child: words),
              Positioned(left: 44, bottom: 24, width: w * .46, child: foot),
            ] else ...[
              Positioned(left: 20, right: 20, top: 22, child: words),
              Positioned(left: (w - tw * .8) / 2, top: 150, child: glow),
              Positioned(left: (w - tw) / 2, top: 132, child: ClipRect(child: Align(alignment: Alignment.topCenter, heightFactor: (892 - 132 - 452) / th, child: WornTyre(mm, w: tw, h: th)))),
              Positioned(left: 0, right: 0, bottom: 0, height: 460, child: DecoratedBox(decoration: BoxDecoration(color: bg, boxShadow: [BoxShadow(color: bg, blurRadius: 18, spreadRadius: 12)]))),
              Positioned(left: 14, right: 14, bottom: 14, child: foot),
            ],
          ]);
        }));
  }
}

/// Short legend used where a depth is asked for.
class WearLegend extends StatelessWidget {
  const WearLegend({super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 14, runSpacing: 6, children: [for (final (c, s) in [(C.mint, '4 – 8 mm'), (C.marigold, '1.6 – 4 mm'), (C.red, '< 1.6 mm')]) Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 14, height: 14, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: C.maroon, width: 1.6))), const SizedBox(width: 6), Text(s, style: ts(15, w: 650))])]);
}
