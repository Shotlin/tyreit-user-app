import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../core/feel.dart';

class Springs {
  static const snap = SpringDescription(mass: 1, stiffness: 520, damping: 34), pop = SpringDescription(mass: 1, stiffness: 560, damping: 19), soft = SpringDescription(mass: 1, stiffness: 190, damping: 24), drop = SpringDescription(mass: 1.1, stiffness: 340, damping: 19), slow = SpringDescription(mass: 1, stiffness: 60, damping: 13);
}

/// 0..1 between [a] and [b], clamped.
double seg(double p, double a, double b) => ((p - a) / (b - a)).clamp(0.0, 1.0);
double ease(double t) => Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));
double out(double t) => Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
double back(double t) => Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
double mix(double a, double b, double t) => a + (b - a) * t;

/// A value that follows [to] on a spring. Rebuilds only its own child.
class Spring extends StatefulWidget {
  final double to;
  final double? from;
  final SpringDescription spring;
  final Duration delay;
  final Widget Function(BuildContext, double, Widget?) builder;
  final Widget? child;
  const Spring({super.key, required this.to, this.from, this.spring = Springs.soft, this.delay = Duration.zero, required this.builder, this.child});
  @override
  State<Spring> createState() => _SpringState();
}

class _SpringState extends State<Spring> with SingleTickerProviderStateMixin {
  late final c = AnimationController.unbounded(vsync: this, value: calm() ? widget.to : widget.from ?? widget.to);
  @override
  void initState() {
    super.initState();
    if (widget.from != null) _go();
  }

  void _go() {
    if (calm()) {
      c.value = widget.to;
      return;
    }
    void run() {
      if (mounted) c.animateWith(SpringSimulation(widget.spring, c.value, widget.to, c.velocity, tolerance: const Tolerance(distance: .001, velocity: .01)));
    }

    widget.delay == Duration.zero ? run() : Future.delayed(widget.delay, run);
  }

  @override
  void didUpdateWidget(Spring o) {
    super.didUpdateWidget(o);
    if (o.to != widget.to) _go();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: c, builder: (x, k) => widget.builder(x, c.value, k), child: widget.child);
}

/// One heartbeat for everything that moves by itself. All of it changes in the same frame, so the screen is painted once
/// and not for every little wheel. The beat follows the screen up to about 70 times a second; when a device needs long for a
/// frame it slows down, and scrolling and touch keep the time that is left.
class Beat {
  static final _all = <void Function(Duration)>{};
  static int? _id;
  static Timer? _wait;
  static bool _watching = false;
  static double _cost = 8;
  static int level = 0;

  static void add(void Function(Duration) f) {
    if (!_watching) {
      _watching = true;
      SchedulerBinding.instance.addTimingsCallback(_measure);
    }
    _all.add(f);
    _ask();
  }

  static void remove(void Function(Duration) f) {
    _all.remove(f);
    if (_all.isNotEmpty) return;
    _wait?.cancel();
    _wait = null;
    if (_id != null) SchedulerBinding.instance.cancelFrameCallbackWithId(_id!);
    _id = null;
  }

  static void _ask() {
    if (_all.isEmpty || _id != null || _wait != null) return;
    _id = SchedulerBinding.instance.scheduleFrameCallback(_frame);
  }

  static void _frame(Duration now) {
    _id = null;
    for (final f in _all.toList()) {
      if (_all.contains(f)) f(now);
    }
    if (_all.isEmpty) return;
    // Wake up shortly before the frame we want, then wait for the screen itself.
    _wait = Timer(Duration(milliseconds: const [9, 25, 42][level]), () {
      _wait = null;
      _ask();
    });
  }

  static void _measure(List<FrameTiming> l) {
    for (final x in l) {
      final b = x.buildDuration.inMicroseconds / 1000, r = x.rasterDuration.inMicroseconds / 1000;
      // A browser does both on one thread, a phone app on two.
      _cost += ((kIsWeb ? b + r : math.max(b, r)).clamp(0, 120) - _cost) * .06;
    }
    level = switch (level) { 0 => _cost > 13 ? 1 : 0, 1 => _cost > 27 ? 2 : _cost < 8 ? 0 : 1, _ => _cost < 18 ? 1 : 2 };
  }
}

/// Joins the heartbeat while its page is on top and in sight.
mixin Beating<T extends StatefulWidget> on State<T> {
  ValueListenable<TickerModeData>? _mode;
  bool _want = false, _in = false;
  void onBeat(Duration now);
  void _look() {
    final go = _want && (_mode?.value.enabled ?? true);
    if (go == _in) return;
    _in = go;
    go ? Beat.add(onBeat) : Beat.remove(onBeat);
  }

  void beat(bool on) {
    _want = on;
    _look();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = TickerMode.getValuesNotifier(context);
    if (m != _mode) {
      _mode?.removeListener(_look);
      _mode = m..addListener(_look);
    }
    _look();
  }

  @override
  void dispose() {
    _mode?.removeListener(_look);
    _want = false;
    if (_in) Beat.remove(onBeat);
    super.dispose();
  }
}

/// Seconds since it appeared, for idle movement. Stops when motion is reduced or the page is covered.
class Clock extends StatefulWidget {
  final Widget Function(BuildContext, double seconds) builder;

  /// Stop after this many seconds (0 = keep going).
  final double until;
  const Clock({super.key, required this.builder, this.until = 0});
  @override
  State<Clock> createState() => _ClockState();
}

class _ClockState extends State<Clock> with Beating {
  Duration? from;
  final v = ValueNotifier(0.0);
  @override
  void initState() {
    super.initState();
    calm() ? v.value = widget.until : beat(true);
  }

  @override
  void onBeat(Duration now) {
    from ??= now;
    final s = (now - from!).inMicroseconds / 1e6;
    v.value = widget.until > 0 ? math.min(s, widget.until) : s;
    if (widget.until > 0 && s >= widget.until) beat(false);
  }

  @override
  void dispose() {
    beat(false);
    v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: v, builder: (x, s, _) => widget.builder(x, s));
}

/// A running clock handed to painters as a repaint signal, so nothing is rebuilt. Pauses (without jumping) when covered or off screen.
class Live extends StatefulWidget {
  final Widget Function(BuildContext, ValueListenable<double> seconds) builder;

  /// Slow background movement does not need every frame.
  final bool half;
  const Live({super.key, required this.builder, this.half = false});
  @override
  State<Live> createState() => _LiveState();
}

class _LiveState extends State<Live> with Beating {
  final v = ValueNotifier(0.0);
  Duration? last;
  double run = 0;
  @override
  void initState() {
    super.initState();
    if (!calm()) beat(true);
  }

  @override
  void onBeat(Duration now) {
    run += ((now - (last ?? now)).inMicroseconds / 1e6).clamp(0.0, .1);
    last = now;
    if (!widget.half || run - v.value > .03) v.value = run;
  }

  @override
  void dispose() {
    beat(false);
    v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: widget.builder(context, v));
}

/// Everything inside rests while it is off screen.
class Near extends StatefulWidget {
  final Widget child;
  const Near({super.key, required this.child});
  @override
  State<Near> createState() => _NearState();
}

class _NearState extends State<Near> {
  ScrollPosition? pos;
  final on = ValueNotifier(false);
  void _look() {
    if (!mounted) return;
    final ro = context.findRenderObject(), top = _topInScroll(context);
    if (pos == null || top == null || ro is! RenderBox || !pos!.hasViewportDimension) {
      on.value = true;
      return;
    }
    on.value = top < pos!.pixels + pos!.viewportDimension + 80 && top + ro.size.height > pos!.pixels - 80;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final n = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (n != pos) {
      pos?.removeListener(_look);
      pos = n?..addListener(_look);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  @override
  void dispose() {
    pos?.removeListener(_look);
    on.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: on, builder: (_, v, k) => TickerMode(enabled: v, child: k!), child: widget.child);
}

double? _topInScroll(BuildContext c) {
  final ro = c.findRenderObject();
  if (ro == null || !ro.attached || ro is! RenderBox || !ro.hasSize) return null;
  final vp = RenderAbstractViewport.maybeOf(ro);
  return vp?.getOffsetToReveal(ro, 0).offset;
}

/// Holds its child still while the customer scrolls [extra] screens past it. [builder] gets progress 0..1.
/// The position is exact; the progress trails a hair behind so wheel steps and quick flicks look smooth.
class PinStage extends StatefulWidget {
  final double extra;
  final double minHeight;
  final Widget Function(BuildContext, double p, Size size) builder;
  const PinStage({super.key, required this.extra, this.minHeight = 420, required this.builder});
  @override
  State<PinStage> createState() => _PinStageState();
}

class _PinStageState extends State<PinStage> with SingleTickerProviderStateMixin {
  ScrollPosition? pos;
  final dy = ValueNotifier(0.0), p = ValueNotifier(0.0), near = ValueNotifier(false), seen = ValueNotifier(false);
  double target = 0;
  Duration last = Duration.zero;
  late final Ticker tk;
  @override
  void initState() {
    super.initState();
    tk = createTicker(_ease);
  }

  void _ease(Duration d) {
    final dt = ((d - last).inMicroseconds / 1e6).clamp(0.0, .05);
    last = d;
    final n = p.value + (target - p.value) * (1 - math.exp(-dt * 13));
    if ((n - target).abs() < .0004) {
      p.value = target;
      tk.stop();
    } else {
      p.value = n;
    }
  }

  double get _vh => math.max(widget.minHeight, pos?.hasViewportDimension == true ? pos!.viewportDimension : 700);
  double get _run => calm() ? 0 : widget.extra * _vh;
  void _tick() {
    final top = _topInScroll(context);
    if (top == null || !mounted) return;
    final run = _run, d = pos!.pixels - top;
    // Pictures are only prepared when the customer comes close, and moving parts rest when out of sight.
    near.value = d > -_vh * 1.7 && d < run + _vh * 1.5;
    seen.value = d > -_vh * 1.02 && d < run + _vh * 1.02;
    dy.value = run == 0 ? 0 : d.clamp(0.0, run);
    target = run == 0 ? 0 : (d / run).clamp(0.0, 1.0);
    if (target != p.value && !tk.isActive) {
      last = Duration.zero;
      tk.start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final n = Scrollable.of(context).position;
    if (n != pos) {
      pos?.removeListener(_tick);
      pos = n..addListener(_tick);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tick();
      p.value = target;
    });
  }

  @override
  void dispose() {
    pos?.removeListener(_tick);
    tk.dispose();
    dy.dispose();
    p.dispose();
    near.dispose();
    seen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final vh = _vh, size = Size(box.maxWidth, vh);
        return SizedBox(
            height: vh + _run,
            child: Align(
                alignment: Alignment.topCenter,
                child: ValueListenableBuilder(
                    valueListenable: dy,
                    builder: (_, v, k) => Transform.translate(offset: Offset(0, v), child: k),
                    child: SizedBox.fromSize(size: size, child: RepaintBoundary(child: ClipRect(child: ValueListenableBuilder(valueListenable: near, builder: (_, n, _) => !n ? const SizedBox() : ValueListenableBuilder(valueListenable: seen, builder: (_, s, k) => TickerMode(enabled: s, child: k!), child: ValueListenableBuilder(valueListenable: p, builder: (c, v, _) => widget.builder(c, v, size))))))))));
      });
}

/// 0 when the box is just below the screen, 1 when it has left at the top. For parallax and tilts.
class Passing extends StatefulWidget {
  final Widget Function(BuildContext, double p, Widget? child) builder;
  final Widget? child;
  final Axis axis;
  const Passing({super.key, required this.builder, this.child, this.axis = Axis.vertical});
  @override
  State<Passing> createState() => _PassingState();
}

class _PassingState extends State<Passing> {
  ScrollPosition? pos;
  final p = ValueNotifier(.5);
  void _tick() {
    if (!mounted || calm()) return;
    final ro = context.findRenderObject(), top = _topInScroll(context);
    if (top == null || ro is! RenderBox) return;
    final len = widget.axis == Axis.vertical ? ro.size.height : ro.size.width;
    p.value = ((pos!.pixels + pos!.viewportDimension - top) / (pos!.viewportDimension + len)).clamp(0.0, 1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final n = Scrollable.maybeOf(context, axis: widget.axis)?.position;
    if (n != pos) {
      pos?.removeListener(_tick);
      pos = n?..addListener(_tick);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => pos == null ? null : _tick());
  }

  @override
  void dispose() {
    pos?.removeListener(_tick);
    p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: p, builder: (c, v, k) => widget.builder(c, v, k), child: widget.child);
}

/// Springs into place the first time it scrolls into view.
class Reveal extends StatefulWidget {
  final Widget child;
  final Offset from;
  final double turn, scale;
  final int delay;
  const Reveal({super.key, required this.child, this.from = const Offset(0, 70), this.turn = 0, this.scale = .94, this.delay = 0});
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final c = AnimationController.unbounded(vsync: this, value: calm() ? 1 : 0);
  ScrollPosition? pos;
  bool shown = calm();
  void _look() {
    if (shown || !mounted) return;
    final top = _topInScroll(context);
    if (pos == null || top == null || top < pos!.pixels + pos!.viewportDimension * .94) {
      shown = true;
      pos?.removeListener(_look);
      Future.delayed(Duration(milliseconds: widget.delay), () {
        if (mounted) c.animateWith(SpringSimulation(Springs.soft, 0, 1, 0));
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (shown) return;
    pos?.removeListener(_look);
    pos = Scrollable.maybeOf(context, axis: Axis.vertical)?.position?..addListener(_look);
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  @override
  void dispose() {
    pos?.removeListener(_look);
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: c,
      child: widget.child,
      builder: (_, k) {
        final v = c.value, q = 1 - v;
        if (v == 1) return k!;
        return Opacity(opacity: (v * 2.2).clamp(0.0, 1.0), child: Transform(alignment: Alignment.center, transform: Matrix4.translationValues(widget.from.dx * q, widget.from.dy * q, 0)..rotateZ(widget.turn * q)..scaleByDouble(mix(widget.scale, 1, v), mix(widget.scale, 1, v), 1, 1), child: k));
      });
}

/// Mouse wheels jump in steps; this glides between them. Touch and trackpads are left alone.
class Glide extends ScrollController {
  Glide({super.initialScrollOffset});
  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics, ScrollContext context, ScrollPosition? oldPosition) => _GlidePos(physics: physics, context: context, oldPosition: oldPosition, initialPixels: initialScrollOffset);
}

class _GlidePos extends ScrollPositionWithSingleContext {
  _GlidePos({required super.physics, required super.context, super.oldPosition, super.initialPixels});
  double? _to;
  @override
  void pointerScroll(double delta) {
    if (delta.abs() < 50 || calm()) {
      _to = null;
      return super.pointerScroll(delta);
    }
    final t = _to = ((_to ?? pixels) + delta).clamp(minScrollExtent, maxScrollExtent);
    if (t == pixels) return;
    animateTo(t, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic).whenComplete(() {
      if (_to == t) _to = null;
    });
  }
}
