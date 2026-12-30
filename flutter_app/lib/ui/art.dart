import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../core/feel.dart';
import '../data/catalog.dart';
import '../data/vehicles.dart';
import 'logo.dart';
import 'motion.dart';
import 'theme.dart';

/// Pictures that painters draw by hand (cars with turning wheels, rolling tyres).
class Art {
  static final _done = <String, ui.Image>{};
  static final _busy = <String, Future<ui.Image>>{};
  static ui.Image? get(String n) => _done[n];
  static Future<ui.Image> load(String n, {int? width}) => _busy[n] ??= () async {
        final im = await decode('assets/img/$n.webp', width);
        return _done[n] = im;
      }();
  static Future<ui.Image> decode(String path, [int? width]) async {
    final d = await rootBundle.load(path);
    final c = await ui.instantiateImageCodec(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes), targetWidth: width);
    final f = await c.getNextFrame();
    c.dispose();
    return f.image;
  }
}

class Pic extends StatelessWidget {
  final String n;
  final double? w, h;
  final BoxFit fit;
  final Color? tint;
  final int? cache;
  final Alignment align;
  const Pic(this.n, {super.key, this.w, this.h, this.fit = BoxFit.contain, this.tint, this.cache, this.align = Alignment.center});
  @override
  Widget build(BuildContext context) => Image.asset('assets/img/$n${n.startsWith('d-') || n == 'pattern' ? '.png' : '.webp'}', width: w, height: h, fit: fit, color: tint, cacheWidth: cache, alignment: align, gaplessPlayback: true, excludeFromSemantics: true, errorBuilder: (_, _, _) => SizedBox(width: w, height: h), filterQuality: FilterQuality.medium);
}

/// Rebuilds once the named pictures are ready.
class WithArt extends StatefulWidget {
  final List<String> names;
  final Widget Function(BuildContext, List<ui.Image>) builder;
  final Widget? wait;
  const WithArt(this.names, {super.key, required this.builder, this.wait});
  @override
  State<WithArt> createState() => _WithArtState();
}

class _WithArtState extends State<WithArt> {
  List<ui.Image>? im;
  @override
  void initState() {
    super.initState();
    _get();
  }

  @override
  void didUpdateWidget(WithArt o) {
    super.didUpdateWidget(o);
    if (o.names.join() != widget.names.join()) _get();
  }

  void _get() {
    final n = widget.names, now = [for (final x in n) Art.get(x)];
    if (now.every((x) => x != null)) {
      im = now.cast();
    } else {
      Future.wait([for (final x in n) Art.load(x)]).then((v) {
        if (mounted && n.join() == widget.names.join()) setState(() => im = v);
      });
    }
  }

  @override
  Widget build(BuildContext context) => im == null ? widget.wait ?? const SizedBox() : widget.builder(context, im!);
}

/// The car as one picture whose wheels really turn. The front wheel can come off.
class CarPainter extends CustomPainter {
  final ui.Image im;
  final Vehicle v;

  /// Wheel angle in radians.
  final double turn;

  /// Where the loose front wheel is, relative to its hub; null = on the car.
  final Offset? loose;
  final double looseTurn;
  final bool bare;
  CarPainter(this.im, this.v, {this.turn = 0, this.loose, this.looseTurn = 0, this.bare = false});
  static Offset hub(Vehicle v, int i, Size s) => Offset(v.wheels[i].$1 * s.width, v.wheels[i].$2 * s.height);
  @override
  void paint(Canvas c, Size s) {
    final src = Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), dst = Offset.zero & s, p = Paint()..filterQuality = FilterQuality.medium;
    c.drawImageRect(im, src, dst, p);
    void wheel(int i, Offset at, double a) {
      final h = hub(v, i, s), r = v.wheels[i].$3 * s.width;
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(a);
      c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)));
      c.drawImageRect(im, src, dst.shift(-h), p);
      c.restore();
    }

    if (turn != 0) wheel(0, hub(v, 0, s), turn);
    final h = hub(v, 1, s), r = v.wheels[1].$3 * s.width;
    if (loose != null || bare) {
      c.drawCircle(h, r * 1.01, Paint()..color = const Color(0xFF120E0D));
      c.drawCircle(h, r * .62, Paint()..shader = ui.Gradient.radial(h.translate(-r * .2, -r * .2), r * .8, const [Color(0xFFD8D3CE), Color(0xFF7D7670)]));
      c.drawCircle(h, r * .17, Paint()..color = const Color(0xFF3A3431));
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5 - math.pi / 2;
        c.drawCircle(h + Offset(math.cos(a), math.sin(a)) * r * .32, r * .055, Paint()..color = const Color(0xFF3A3431));
      }
      if (loose != null) wheel(1, h + loose!, looseTurn);
    } else if (turn != 0) {
      wheel(1, h, turn);
    }
  }

  @override
  bool shouldRepaint(CarPainter o) => o.turn != turn || o.loose != loose || o.looseTurn != looseTurn || o.im != im || o.bare != bare;
}

/// Bikes, autos and tractors are tall for their length: draw them narrower so they sit in a space meant for a car.
double carW(Vehicle v, double w) => w * math.min(1.0, v.ar / 2.0);

/// A car [w] wide. [roll] is the distance driven in pixels, so the wheels never skid.
class Car extends StatelessWidget {
  final Vehicle v;
  final double w, roll;
  const Car(this.v, {super.key, required this.w, this.roll = 0});
  @override
  Widget build(BuildContext context) {
    final cw = carW(v, w);
    return SizedBox(width: cw, height: cw / v.ar, child: WithArt([v.img], builder: (_, im) => CustomPaint(painter: CarPainter(im[0], v, turn: roll / (v.wheels[0].$3 * cw)))));
  }
}

/// Drives in from the left, brakes, and rocks once on its springs.
class CarIn extends StatelessWidget {
  final Vehicle v;
  final double w, from;
  final int delay;
  const CarIn(this.v, {super.key, required this.w, this.from = -420, this.delay = 0});
  @override
  Widget build(BuildContext context) => Spring(key: ValueKey(v.id), from: from, to: 0, spring: Springs.slow, delay: Duration(milliseconds: delay), builder: (_, x, _) => Transform.translate(offset: Offset(x, 0), child: Transform.rotate(angle: (x.clamp(-60, 60) / 60) * .018, alignment: const Alignment(.6, 1), child: Car(v, w: w, roll: x))));
}

/// A tyre seen from the side that rolls by distance.
class Roller extends StatelessWidget {
  final double size, x;
  const Roller({super.key, required this.size, required this.x});
  @override
  Widget build(BuildContext context) => Transform.translate(offset: Offset(x, 0), child: Transform.rotate(angle: x / (size / 2), child: Pic('tyre-side', w: size, h: size, cache: (size * 2.5).round())));
}

/// Spinner made of our own tyre.
class Rolling extends StatelessWidget {
  final double s;
  const Rolling({super.key, this.s = 54});
  @override
  Widget build(BuildContext context) => Clock(builder: (_, k) => Transform.rotate(angle: k * 5, child: Pic('tyre-side', w: s, h: s, cache: (s * 3).round())));
}

/// Frames rendered from the real 3D tyre. A thin set covers the whole movement; the frames around the current one are filled in and let go again,
/// so the picture is sharp without holding a hundred megabytes.
class Seq {
  final String name;
  final int count, width, coarse, reach;
  Seq._(this.name, this.count, this.width, this.coarse, this.reach);
  static final _all = <String, Seq>{};
  factory Seq(String name, int count, {required int width, int coarse = 4, int reach = 6}) => _all.putIfAbsent('$name/$width', () => Seq._(name, count, width, coarse, reach));
  final frames = <int, ui.Image>{};
  final rev = ValueNotifier(0);
  int users = 0, _at = 0;
  bool _busy = false;
  void open(int first) {
    users++;
    _at = first;
    _run();
  }

  void want(int i) {
    if (i == _at) return;
    _at = i;
    if (!_busy) _run();
  }

  int? _next() {
    int? best;
    var d = 1 << 30;
    for (var i = 0; i < count; i++) {
      if (frames.containsKey(i)) continue;
      final far = (i - _at).abs(), base = i % coarse == 0 || i == count - 1;
      if (!base && far > reach) continue;
      // First the frame under the eye, then the thin set, then the neighbours.
      final q = far <= 1 ? far : base ? 10 + far : 100 + far;
      if (q < d) {
        d = q;
        best = i;
      }
    }
    return best;
  }

  Future<void> _run() async {
    if (_busy) return;
    _busy = true;
    for (int? i; users > 0 && (i = _next()) != null;) {
      try {
        final im = await Art.decode('assets/seq/$name-${'$i'.padLeft(2, '0')}.webp', width);
        if (users == 0) {
          im.dispose();
          break;
        }
        frames[i!] = im;
        final old = frames.keys.where((k) => k % coarse != 0 && k != count - 1 && (k - _at).abs() > reach + 4).toList();
        for (final k in old) {
          frames.remove(k)!.dispose();
        }
        rev.value++;
      } catch (_) {
        break;
      }
    }
    _busy = false;
  }

  void close() {
    users--;
    if (users > 0) return;
    // A short grace period: going back and forth between two pages should not decode everything again.
    Timer(const Duration(seconds: 3), () {
      if (users > 0) return;
      for (final f in frames.values) {
        f.dispose();
      }
      frames.clear();
    });
  }

  ui.Image? near(double i) {
    ui.Image? best;
    var d = 1e9;
    frames.forEach((k, v) {
      final q = (k - i).abs();
      if (q < d) {
        d = q;
        best = v;
      }
    });
    return best;
  }
}

/// Sharp enough for this screen, in a few fixed steps so screens can share frames.
int seqWidth(BuildContext c, double w, int native) => math.min(native, ((w * MediaQuery.devicePixelRatioOf(c)) / 160).ceil() * 160);

class SeqView extends StatefulWidget {
  final Seq seq;

  /// Frame number; may be a fraction.
  final double at;
  final double w, h;
  final ColorFilter? filter;
  const SeqView(this.seq, {super.key, required this.at, required this.w, required this.h, this.filter});
  @override
  State<SeqView> createState() => _SeqViewState();
}

class _SeqViewState extends State<SeqView> {
  @override
  void initState() {
    super.initState();
    widget.seq.open(widget.at.round());
  }

  @override
  void didUpdateWidget(SeqView o) {
    super.didUpdateWidget(o);
    if (o.seq != widget.seq) {
      o.seq.close();
      widget.seq.open(widget.at.round());
    } else {
      widget.seq.want(widget.at.round());
    }
  }

  @override
  void dispose() {
    widget.seq.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(widget.w, widget.h), painter: _One(widget.seq, widget.at, widget.filter));
}

class _One extends CustomPainter {
  final Seq seq;
  final double at;
  final ColorFilter? f;
  _One(this.seq, this.at, this.f) : super(repaint: seq.rev);
  @override
  void paint(Canvas c, Size s) {
    final im = seq.near(at);
    if (im == null) return;
    final k = math.min(s.width / im.width, s.height / im.height);
    c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), Rect.fromCenter(center: s.center(Offset.zero), width: im.width * k, height: im.height * k), Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = f);
  }

  @override
  bool shouldRepaint(_One o) => o.at.round() != at.round() || o.seq != seq || o.f != f;
}

const spinFrames = 48;

/// Turn 0..1 is half a turn; the tyre is the same from both sides, so it loops without a seam.
double spinFrame(double turn) => ((turn % 1 + 1) % 1) * spinFrames % (spinFrames - .5);

/// The tyre in the hand: drag to turn it, let go and it keeps spinning.
class TyreSpin extends StatefulWidget {
  final String brand;
  final double size, start;

  /// Where the tyre should turn to; null leaves it to the hand.
  final double? view;
  final double zoom;
  final String label;
  const TyreSpin({super.key, required this.brand, required this.size, this.start = .28, this.view, this.zoom = 1, required this.label});
  @override
  State<TyreSpin> createState() => _TyreSpinState();
}

class _TyreSpinState extends State<TyreSpin> with SingleTickerProviderStateMixin {
  late final c = AnimationController.unbounded(vsync: this, value: calm() ? widget.start : widget.start - 1.4);
  @override
  void initState() {
    super.initState();
    if (!calm()) c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 26, damping: 9), c.value, widget.start, 0));
  }

  @override
  void didUpdateWidget(TyreSpin o) {
    super.didUpdateWidget(o);
    if (o.view != widget.view && widget.view != null) {
      final to = c.value.roundToDouble() + widget.view!, n = [to - 1, to, to + 1].reduce((a, b) => (a - c.value).abs() < (b - c.value).abs() ? a : b);
      calm() ? c.value = n : c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 70, damping: 15), c.value, n, c.velocity));
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
      label: widget.label,
      image: true,
      child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => c.value = c.value + d.primaryDelta! / widget.size * .8,
          onHorizontalDragEnd: (d) => c.animateWith(FrictionSimulation(.12, c.value, d.primaryVelocity! / widget.size * .8)),
          child: Spring(to: widget.zoom, builder: (_, z, _) => ClipRect(clipBehavior: z > 1.02 ? Clip.hardEdge : Clip.none, child: Transform.scale(scale: z, child: AnimatedBuilder(animation: c, builder: (_, _) => SeqView(Seq(widget.brand, spinFrames, width: seqWidth(context, widget.size * widget.zoom, 640), reach: 10), filter: widget.brand == 'mrf' ? brighter : null, at: spinFrame(c.value), w: widget.size, h: widget.size)))))));
}

/// Repeating art strip (city, fort, highway) moved by [x].
class Strip extends StatelessWidget {
  final String n;
  final double h, x;
  const Strip(this.n, {super.key, required this.h, this.x = 0});
  @override
  Widget build(BuildContext context) => WithArt([n], builder: (_, im) => CustomPaint(size: Size(double.infinity, h), painter: _StripP(im[0], x)));
}

class _StripP extends CustomPainter {
  final ui.Image im;
  final double x;
  _StripP(this.im, this.x);
  @override
  void paint(Canvas c, Size s) {
    final w = im.width * s.height / im.height, src = Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), p = Paint()..filterQuality = FilterQuality.medium;
    c.save();
    c.clipRect(Rect.fromLTRB(0, -20, s.width, s.height));
    // Every second copy is mirrored so the joins never show.
    var i = (x / w).floor();
    var at = i * w - x;
    while (at < s.width) {
      if (i.isEven) {
        c.drawImageRect(im, src, Rect.fromLTWH(at, 0, w + .6, s.height), p);
      } else {
        c.save();
        c.translate(at + w, 0);
        c.scale(-1, 1);
        c.drawImageRect(im, src, Rect.fromLTWH(0, 0, w + .6, s.height), p);
        c.restore();
      }
      at += w;
      i++;
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_StripP o) => o.x != x || o.im != im;
}

/// Road with moving dashes.
class RoadPainter extends CustomPainter {
  final double x;
  final Color road, dash;
  RoadPainter(this.x, {this.road = C.maroon, this.dash = C.marigold});
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = road);
    final p = Paint()..color = dash, y = s.height * .46;
    for (var k = -(x % 52) - 52; k < s.width; k += 52) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(k, y, 28, 4), const Radius.circular(2)), p);
    }
  }

  @override
  bool shouldRepaint(RoadPainter o) => o.x != x || o.road != road;
}

const brighter = ColorFilter.matrix([1.55, 0, 0, 0, 14, 0, 1.55, 0, 0, 14, 0, 0, 1.55, 0, 14, 0, 0, 0, 1, 0]);

/// Our red delivery van, measured like the customer cars.
const van = Vehicle('van', 'Tyre It', 'van', 'Van', 'van', Segment.passengerCar, [], 2.2869, [(.1787, .8125, .0772), (.819, .8125, .0772)]);

/// Draws a whole picture into [r].
void drawPic(Canvas c, ui.Image im, Rect r, {double o = 1, ColorFilter? f}) {
  if (o <= 0) return;
  c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), r, Paint()
    ..filterQuality = FilterQuality.medium
    ..color = Color.fromRGBO(0, 0, 0, o.clamp(0, 1))
    ..colorFilter = f);
}

/// Soft shadow where something touches the ground.
void drawShade(Canvas c, Offset at, double w, [double o = .2]) => c.drawOval(Rect.fromCenter(center: at, width: w, height: w * .08), Paint()..color = C.maroon.withValues(alpha: o));

/// One tile of the skyline strips, moved by [x], mirrored every second time.
void drawStrip(Canvas c, ui.Image im, Rect r, double x, {double o = 1, ColorFilter? f}) {
  final w = im.width * r.height / im.height;
  for (var i = (x / w).floor(); i * w - x < r.width; i++) {
    c.save();
    c.translate(r.left + i * w - x + (i.isOdd ? w : 0), r.top);
    if (i.isOdd) c.scale(-1, 1);
    drawPic(c, im, Rect.fromLTWH(0, 0, w + .6, r.height), o: o, f: f);
    c.restore();
  }
}

/// The delivery van with our name painted on it. Its wheels turn with the road and the tyre on the i never stops.
void drawVan(Canvas c, ui.Image im, double w, {double roll = 0, double spin = 0}) {
  final h = w / van.ar, lw = w * .345, lh = lw / logoAspect;
  CarPainter(im, van, turn: roll / (van.wheels[0].$3 * w)).paint(c, Size(w, h));
  c.save();
  c.translate(w * .285 - lw / 2, h * .205 - lh / 2);
  paintLogo(c, lh, ink: C.butter, tyre: C.marigold, turn: spin);
  c.restore();
}

/// Our shop from the photograph, without sky and street. The tyre on the sign turns like everywhere else.
const shopCut = Rect.fromLTRB(.0333, .1733, .9878, .811);
const shopAspect = 2.243;
void drawShop(Canvas c, ui.Image im, Rect r, double spin, {Rect cut = shopCut}) {
  final iw = im.width.toDouble(), ih = im.height.toDouble();
  c.drawImageRect(im, Rect.fromLTRB(cut.left * iw, cut.top * ih, cut.right * iw, cut.bottom * ih), r, Paint()..filterQuality = FilterQuality.medium);
  final k = r.width / cut.width, kh = r.height / cut.height, o = Offset(r.left + (.6333 - cut.left) * k, r.top + (.2183 - cut.top) * kh), q = .0246 * k;
  c.drawCircle(o, q * 1.05, Paint()..color = const Color(0xFFD42E1C));
  drawLogoTyre(c, o, q * 1.3, spin);
}

class ShopFront extends StatelessWidget {
  const ShopFront({super.key});
  @override
  Widget build(BuildContext context) => AspectRatio(aspectRatio: 1.5, child: ClipRRect(borderRadius: BorderRadius.circular(28), child: WithArt(const ['showroom', logoTyre], builder: (_, im) => Live(builder: (_, k) => CustomPaint(painter: _ShopP(im, k))))));
}

class _ShopP extends CustomPainter {
  final List<ui.Image> im;
  final ValueListenable<double> k;
  _ShopP(this.im, this.k) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) => drawShop(c, im[0], Offset.zero & s, k.value * 1.7, cut: const Rect.fromLTRB(0, 0, 1, 1));
  @override
  bool shouldRepaint(_ShopP o) => o.im != im;
}

class Van extends StatelessWidget {
  final double w, roll;
  const Van({super.key, required this.w, this.roll = 0});
  @override
  Widget build(BuildContext context) => SizedBox(width: w, height: w / van.ar, child: WithArt(const ['van'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(painter: _VanP(im[0], k, roll)))));
}

class _VanP extends CustomPainter {
  final ui.Image im;
  final ValueListenable<double> k;
  final double roll;
  _VanP(this.im, this.k, this.roll) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) => drawVan(c, im, s.width, roll: roll, spin: k.value * 1.7);
  @override
  bool shouldRepaint(_VanP o) => o.roll != roll || o.im != im;
}
