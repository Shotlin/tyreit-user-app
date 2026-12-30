import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'art.dart';
import 'motion.dart';
import 'rigs.dart';

/// Where a part sits in the atlas (x, y, w, h) and on the whole figure (dx, dy).
class Bit {
  final double x, y, w, h, dx, dy;
  const Bit(this.x, this.y, this.w, this.h, this.dx, this.dy);
}

class Leg {
  final Bit thigh, shin;
  final Offset hip, knee, ankle;

  /// Height of the ground under this foot in the picture.
  final double sole;
  const Leg(this.thigh, this.shin, this.hip, this.knee, this.ankle, this.sole);
}

/// A person cut at hips and knees by design/app-assets/tools/rig.py. [a] is the leg nearer to us.
class Rig {
  final String img;
  final Size size;
  final Bit body;
  final Leg a, b;
  const Rig(this.img, this.size, this.body, this.a, this.b);
  double get reach => (a.ankle - a.hip).distance + (a.sole - a.ankle.dy) * .72;
}

/// How far the thigh swings from upright.
const _swing = .46;

/// Real steps: the planted foot stays where it is while the body moves over it. [x] is the distance walked in pixels.
class WalkPainter extends CustomPainter {
  final Rig r;
  final ui.Image im;
  final double x, stop;

  /// Drawn between the far leg and the near leg, in figure coordinates.
  final void Function(Canvas c, double k)? held;
  WalkPainter(this.r, this.im, this.x, {this.stop = 0, this.held});
  static (double, double) pose(double t, double still) {
    final p = t % (2 * math.pi), s = _swing * (1 - still);
    // 0..pi the foot is on the ground and travels back; pi..2pi it swings forward with a bent knee.
    final up = p < math.pi ? 0.0 : math.pow(math.sin(p - math.pi), 1.3).toDouble();
    return (math.cos(p) * s - (p < math.pi ? 0 : up * .1), up * 1.05 * (1 - still) + (p < math.pi ? math.sin(p) * .06 : 0));
  }

  @override
  void paint(Canvas c, Size s) {
    final k = s.height / r.size.height, paint = Paint()..filterQuality = FilterQuality.medium, step = 2 * r.reach * math.sin(_swing) * k, t = x / step * math.pi, L = r.reach;
    c.save();
    c.scale(k);
    // Over a straight leg the hip rises and falls a little.
    final lean = pose(t, stop).$1, lean2 = pose(t + math.pi, stop).$1, plant = (t % (2 * math.pi)) < math.pi ? lean : lean2, low = L * (1 - math.cos(plant)), ground = math.max(r.a.sole, r.b.sole), hipY = (r.a.hip.dy + r.b.hip.dy) / 2, y = ground - L - hipY + low;
    void bit(Bit b) => c.drawImageRect(im, Rect.fromLTWH(b.x, b.y, b.w, b.h), Rect.fromLTWH(b.dx, b.dy, b.w, b.h), paint);
    void leg(Leg l, double t) {
      final (th, kn) = pose(t, stop);
      final own = math.atan2(l.ankle.dx - l.hip.dx, l.ankle.dy - l.hip.dy);
      c.save();
      c.translate(l.hip.dx, l.hip.dy + y);
      c.rotate(own - th);
      c.translate(-l.hip.dx, -l.hip.dy);
      c.save();
      c.translate(l.knee.dx, l.knee.dy);
      c.rotate(kn);
      c.translate(-l.knee.dx, -l.knee.dy);
      bit(l.shin);
      c.restore();
      bit(l.thigh);
      c.restore();
    }

    leg(r.b, t + math.pi);
    if (held != null) held!(c, k);
    leg(r.a, t);
    c.save();
    c.translate(0, y);
    bit(r.body);
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(WalkPainter o) => o.x != x || o.stop != stop || o.im != im;
}

/// Someone walking. [x] is the distance walked so far; [stop] 1 = standing with feet together.
class Walker extends StatelessWidget {
  final String who;
  final double h, x, stop;

  /// Roll a tyre in front (the fitter's hand rests on it).
  final bool tyre;
  const Walker(this.who, {super.key, required this.h, required this.x, this.stop = 0, this.tyre = false});
  @override
  Widget build(BuildContext context) {
    final r = rigs[who];
    if (r == null) return SizedBox(height: h);
    final k = h / r.size.height;
    return SizedBox(
        width: r.size.width * k, height: h,
        child: WithArt([r.img, if (tyre) 'tyre-side'], builder: (_, im) => CustomPaint(painter: WalkPainter(r, im[0], x, stop: stop, held: !tyre ? null : (c, k) {
              // Same place as in the photograph: hub (888, 917), radius 276 of 1254
              final q = r.size.height / 1254, rad = 276 * q, i = im[1];
              c.save();
              c.translate(888 * q, r.a.sole - rad);
              c.rotate(x / k / rad);
              c.drawImageRect(i, Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()), Rect.fromCircle(center: Offset.zero, radius: rad), Paint()..filterQuality = FilterQuality.medium);
              c.restore();
            }))));
  }
}

/// Eases to a halt: 0 while walking, 1 when standing.
double halt(double p, [double from = .9]) => ease(seg(p, from, 1));
