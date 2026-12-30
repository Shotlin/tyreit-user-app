import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';
import '../core/feel.dart';
import 'logo_paths.dart';
import 'motion.dart';
import 'theme.dart';

const _box = Rect.fromLTWH(292, 58, 1632, 636);
const _gapX = 40.0, _r = 134.0, _hub = Offset(1514 + _gapX, 202);
final _letters = [for (var i = 0; i < logoPaths.length; i++) (parseSvgPathData(logoPaths[i])..fillType = PathFillType.evenOdd).shift(Offset(i > 3 ? _gapX : 0, 0))];

/// The dot of the i is a real tyre: shallow, dense tread, a bead line and an open centre.
final _dot = () {
  final p = Path()..fillType = PathFillType.evenOdd;
  const n = 26, s = math.pi * 2 / n;
  Offset at(double a, double r) => Offset(math.cos(a) * r, math.sin(a) * r);
  for (var i = 0; i < n; i++) {
    final a = i * s, q = at(a, _r);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    for (final e in [at(a + s * .35, _r + .6), at(a + s * .7, _r), at(a + s * .78, _r - 11), at(a + s * .92, _r - 11)]) {
      p.lineTo(e.dx, e.dy);
    }
  }
  return p
    ..close()
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: 62));
}();

class LogoPainter extends CustomPainter {
  final Color ink, tyre;

  /// 0..1.7 seconds of the opening move; null = at rest. The tyre rolls over every letter and lands on the i.
  final double? time;

  /// Extra turn of the tyre at rest, in radians.
  final double turn;

  /// Letters only; the dot is drawn by [_Dot].
  final bool letters;
  LogoPainter({this.ink = C.maroon, this.tyre = C.red, this.time, this.turn = 0, this.letters = false});
  static double _key(double t, List<double> at, List<double> v) {
    if (t <= at.first) return v.first;
    for (var i = 1; i < at.length; i++) {
      if (t <= at[i]) return mix(v[i - 1], v[i], Curves.easeInOut.transform((t - at[i - 1]) / (at[i] - at[i - 1])));
    }
    return v.last;
  }

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.height / _box.height);
    c.translate(-_box.left, -_box.top);
    final t = time, p = Paint()..color = ink;
    for (var i = 0; i < _letters.length; i++) {
      if (t == null) {
        c.drawPath(_letters[i], p);
        continue;
      }
      final k = (t - i * .075) / 1.35, sy = _key(k, const [0, .2, .32, .5, .72, 1], const [0, 1.12, 1, .74, 1.08, 1]), sx = _key(k, const [0, .2, .32, .5, .72, 1], const [1.25, .94, 1, 1.12, .97, 1]);
      if (k <= 0) continue;
      final b = _letters[i].getBounds();
      c.save();
      c.translate(b.center.dx, b.bottom);
      c.scale(sx, sy);
      c.translate(-b.center.dx, -b.bottom);
      c.drawPath(_letters[i], p);
      c.restore();
    }
    var x = 0.0, y = 0.0;
    if (t != null) {
      final k = (t - .42) / 1.25;
      const at = [0.0, .24, .45, .66, .85, 1.0];
      x = _key(k, at, const [-1560, -1090, -760, -330, 30, 0]);
      y = _key(k, at, const [-20, -110, 0, -14, -150, 0]);
      if (k <= 0) return;
    }
    if (letters) return;
    dot(c, tyre, Offset(x, y), x / _r + turn);
  }

  /// Draws the tyre of the i in logo units.
  static void dot(Canvas c, Color tyre, Offset move, double turn) {
    c.save();
    c.translate(_hub.dx + move.dx, _hub.dy + move.dy);
    c.rotate(turn);
    c.drawPath(_dot, Paint()..color = tyre);
    c.drawCircle(Offset.zero, 98, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = const Color(0x6BFFFFFF));
    c.restore();
  }

  @override
  bool shouldRepaint(LogoPainter o) => o.letters != letters || o.time != time || o.ink != ink || o.tyre != tyre || o.turn != turn;
}

class _Dot extends CustomPainter {
  final ValueListenable<double> k;
  final Color tyre;
  final double turn;
  _Dot(this.k, this.tyre, this.turn) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.height / _box.height);
    c.translate(-_box.left, -_box.top);
    LogoPainter.dot(c, tyre, Offset.zero, k.value * 1.7 + turn);
  }

  @override
  bool shouldRepaint(_Dot o) => o.tyre != tyre || o.turn != turn;
}

final logoAspect = _box.width / _box.height;

/// The whole logo inside another painting, [h] high.
void paintLogo(Canvas c, double h, {Color ink = C.maroon, Color tyre = C.red, double turn = 0}) {
  c.save();
  LogoPainter(ink: ink, tyre: tyre, letters: true).paint(c, Size(logoWidth(h), h));
  c.restore();
  c.save();
  c.scale(h / _box.height);
  c.translate(-_box.left, -_box.top);
  LogoPainter.dot(c, tyre, Offset.zero, turn);
  c.restore();
}

double logoWidth(double h) => h * _box.width / _box.height;

/// Tyre It. The tyre on the i never stands still.
class Logo extends StatelessWidget {
  final double h, turn;
  final Color ink, tyre;
  final bool intro;
  const Logo({super.key, this.h = 30, this.ink = C.maroon, this.tyre = C.red, this.intro = false, this.turn = 0});
  @override
  Widget build(BuildContext context) {
    final size = Size(logoWidth(h), h);
    final rest = Stack(children: [CustomPaint(size: size, painter: LogoPainter(ink: ink, tyre: tyre, letters: true)), RepaintBoundary(child: Live(builder: (_, k) => CustomPaint(size: size, painter: _Dot(k, tyre, turn))))]);
    return Semantics(label: 'Tyre It', image: true, child: SizedBox.fromSize(size: size, child: intro && !calm() ? Clock(until: 2.1, builder: (_, s) => s < 2.05 ? CustomPaint(size: size, painter: LogoPainter(ink: ink, tyre: tyre, time: s)) : rest) : rest));
  }
}
