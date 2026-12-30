import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/vehicles.dart';
import 'art.dart';
import 'icons.dart';
import 'kit.dart';
import 'logo.dart';
import 'motion.dart';
import 'nav.dart';
import 'theme.dart';

/// Opens and closes the side bar from anywhere.
class Side {
  static final open = ValueNotifier(false);
  static const rail = 92.0;

  /// Set by the shell: is the bar standing beside the page right now?
  static bool standing = false;

  /// Computers get a bar that is always there.
  static bool fixed(double fullWidth) => fullWidth >= wideAt;
}

class _Stop {
  final String path, name, pic;

  /// Pages where this stop is the one lit.
  final List<String> also;
  const _Stop(this.path, this.name, this.pic, [this.also = const []]);
}

const _main = [
  _Stop('/', 'Home', 'i-home'),
  _Stop('/shop', 'Shop', 'i-shop', ['/tyre', '/brands', '/size', '/search', '/saved', '/compare']),
  _Stop('/orders', 'Orders', 'i-orders', ['/order', '/track', '/done', '/waiting']),
  _Stop('/garage', 'My garage', 'i-garage', ['/add-car']),
  _Stop('/check', 'Check my tyres', 'i-check'),
  _Stop('/service', 'Book a service', 'i-service'),
  _Stop('/care', 'Care and warranty', 'i-care'),
  _Stop('/size-lab', 'Compare two sizes', 'i-compare'),
  _Stop('/refer', 'Tell a friend', 'i-refer'),
  _Stop('/help', 'Help', 'i-help'),
  _Stop('/account', 'Account', 'i-account', ['/addresses', '/login', '/privacy']),
];

/// Pages that need the whole screen and one clear way out.
const _quiet = ['/welcome', '/scan', '/pay'];
int _lit(String p) => _main.indexWhere((s) => s.path == p || (s.path != '/' && p.startsWith('${s.path}/')) || s.also.any((a) => p == a || p.startsWith('$a/')));

class SideShell extends StatefulWidget {
  final GoRouter router;
  final Widget child;
  const SideShell({super.key, required this.router, required this.child});
  @override
  State<SideShell> createState() => _SideShellState();
}

class _SideShellState extends State<SideShell> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController c;
  final page = GlobalKey();
  bool hover = false;
  @override
  void initState() {
    super.initState();
    c = AnimationController.unbounded(vsync: this, value: 0);
    WidgetsBinding.instance.addObserver(this);
    Side.open.addListener(_turn);
    widget.router.routerDelegate.addListener(_moved);
  }

  /// The router speaks up while the first page is still being built; then we wait for the end of the frame.
  void _moved() {
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => mounted ? setState(() {}) : null);
    } else if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    Side.open.removeListener(_turn);
    widget.router.routerDelegate.removeListener(_moved);
    WidgetsBinding.instance.removeObserver(this);
    c.dispose();
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    if (!Side.open.value) return false;
    Side.open.value = false;
    return true;
  }

  void _turn([double v = 0]) {
    final on = Side.open.value;
    if (!kIsWeb) SystemNavigator.setFrameworkHandlesBack(on || widget.router.canPop() || _path != '/');
    if (on) FocusManager.instance.primaryFocus?.unfocus();
    if (calm()) {
      c.value = on ? 1 : 0;
      return;
    }
    Feel.play(on ? 'open' : 'close', .38);
    if (on) HapticFeedback.mediumImpact();
    c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 210, damping: 23), c.value, on ? 1 : 0, v));
  }

  void _drop(double velocity, double w) {
    final on = velocity.abs() > 320 ? velocity > 0 : c.value > .45;
    if (on == Side.open.value) {
      c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 210, damping: 23), c.value, on ? 1 : 0, velocity / w));
    } else {
      Side.open.value = on;
    }
  }

  /// The page on top, also when it was pushed over a tab.
  String get _path {
    final m = widget.router.routerDelegate.currentConfiguration;
    return m.isEmpty ? '/' : m.last.matchedLocation;
  }
  void _go(String p) {
    Feel.tick();
    if (p != _path) {
      Origin.last = null;
      Go.tabs.contains(p) ? widget.router.go(p) : widget.router.canPop() ? widget.router.pushReplacement(p) : widget.router.push(p);
    }
    Side.open.value = false;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context), z = mq.size;
    final path = _path, quiet = _quiet.any((q) => path == q || path.startsWith('$q/'));
    Side.standing = Side.fixed(z.width);
    return Side.standing ? _wide(mq, z, path, quiet) : _phone(mq, z, path, quiet);
  }

  Widget _child() => KeyedSubtree(key: page, child: widget.child);

  Widget _phone(MediaQueryData mq, Size z, String path, bool quiet) {
    final w = math.min(z.width * .8, 330.0), tab = Go.tabs.contains(path);
    return ColoredBox(
        color: C.maroon,
        child: Stack(children: [
          AnimatedBuilder(animation: c, builder: (_, _) => c.value < .004 ? const SizedBox() : Positioned(left: 0, top: 0, bottom: 0, width: w, child: BlockSemantics(blocking: Side.open.value, child: _Menu(v: c, path: path, go: _go, pad: mq.padding, w: w)))),
          AnimatedBuilder(
              animation: c,
              child: RepaintBoundary(child: _child()),
              builder: (_, k) {
                final v = c.value, on = v > .004;
                final m = Matrix4.identity();
                if (on) {
                  m
                    ..setEntry(3, 2, .0011)
                    ..translateByDouble(v * w * .97, 0, 0, 1)
                    ..rotateY(-.42 * v)
                    ..scaleByDouble(1 - .13 * v, 1 - .13 * v, 1, 1);
                }
                return Stack(fit: StackFit.expand, children: [
                  // A second sheet behind the page gives the stack depth.
                  if (on) Transform(transform: m.clone()..translateByDouble(-26 * v, 0, 0, 1)..scaleByDouble(1, 1 - .07 * v, 1, 1), alignment: Alignment.centerLeft, child: DecoratedBox(decoration: BoxDecoration(color: C.red.withValues(alpha: v.clamp(0, 1)), borderRadius: BorderRadius.circular(38)))),
                  Transform(
                      transform: m, alignment: Alignment.centerLeft,
                      child: GestureDetector(
                          onTap: on ? () => Side.open.value = false : null, excludeFromSemantics: true, onHorizontalDragUpdate: on ? (d) => c.value = (c.value + d.delta.dx / w).clamp(0, 1.08) : null, onHorizontalDragEnd: on ? (d) => _drop(d.primaryVelocity ?? 0, w) : null,
                          child: ClipRRect(borderRadius: BorderRadius.circular(on ? 36 * v.clamp(0, 1) : 0), clipBehavior: on ? Clip.antiAlias : Clip.none, child: AbsorbPointer(absorbing: on, child: ExcludeSemantics(excluding: Side.open.value, child: TickerMode(enabled: v < .5, child: k!)))))),
                ]);
              }),
          if (tab && !quiet) Positioned(left: 0, top: 70, bottom: 0, width: 16, child: GestureDetector(behavior: HitTestBehavior.translucent, excludeFromSemantics: true, onHorizontalDragUpdate: (d) => c.value = (c.value + d.delta.dx / w).clamp(0, 1.08), onHorizontalDragEnd: (d) => _drop(d.primaryVelocity ?? 0, w))),
        ]));
  }

  Widget _wide(MediaQueryData mq, Size z, String path, bool quiet) {
    final off = quiet ? 0.0 : Side.rail;
    return ColoredBox(
        color: C.butter,
        child: Stack(children: [
          Positioned(left: off, top: 0, right: 0, bottom: 0, child: MediaQuery(data: mq.copyWith(size: Size(z.width - off, z.height)), child: ClipRect(child: _child()))),
          if (!quiet)
            Positioned(
                left: 0, top: 0, bottom: 0,
                child: MouseRegion(
                    onEnter: (_) => setState(() => hover = true), onExit: (_) => setState(() => hover = false),
                    child: Focus(
                        canRequestFocus: false, skipTraversal: true, onFocusChange: (f) => setState(() => hover = f),
                        child: Spring(
                            to: hover ? 1 : 0, spring: Springs.soft,
                            builder: (_, v, _) => Container(
                                width: Side.rail + 206 * v.clamp(0, 1.05), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: C.maroon, borderRadius: const BorderRadius.horizontal(right: Radius.circular(34)), boxShadow: v < .02 ? null : [BoxShadow(color: C.maroon.withValues(alpha: .35 * v.clamp(0, 1)), blurRadius: 40, offset: const Offset(10, 0))]),
                                child: OverflowBox(alignment: Alignment.centerLeft, minWidth: Side.rail + 206, maxWidth: Side.rail + 206, child: _Menu(v: AlwaysStoppedAnimation(v.clamp(0, 1)), path: path, go: _go, pad: mq.padding, w: Side.rail + 206, rail: true))))))),
        ]));
  }
}

/// Three lines, the middle one ends in our tyre.
class MenuBtn extends StatelessWidget {
  final Color? c;
  const MenuBtn({super.key, this.c});
  @override
  Widget build(BuildContext context) => Side.standing
      ? const SizedBox()
      : Tap(
          onTap: () => Side.open.value = true, label: t('Open the menu'), squash: .86, radius: BorderRadius.circular(24),
          child: SizedBox(width: 48, height: 48, child: Center(child: ValueListenableBuilder(valueListenable: Side.open, builder: (_, on, _) => Spring(to: on ? 1 : 0, spring: Springs.pop, builder: (_, v, _) => Live(builder: (_, k) => CustomPaint(size: const Size(28, 24), painter: _Lines(k, v, c ?? DefaultTextStyle.of(context).style.color ?? C.maroon))))))));
}

class _Lines extends CustomPainter {
  final ValueListenable<double> k;
  final double v;
  final Color c;
  _Lines(this.k, this.v, this.c) : super(repaint: k);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = c
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    // Every few seconds the tyre runs along its line and back.
    final f = (k.value % 5) / 5, run = f < .16 ? math.sin(f / .16 * math.pi) : 0.0, x = 21 - run * 13;
    canvas.drawLine(const Offset(2, 3), Offset(mix(26, 14, v), 3), p);
    canvas.drawLine(const Offset(2, 12), Offset(x - 8, 12), p);
    canvas.drawLine(const Offset(2, 21), Offset(mix(18, 26, v), 21), p);
    canvas.save();
    canvas.translate(x, 12);
    canvas.rotate(-run * 3 + k.value * 1.7);
    canvas.drawCircle(Offset.zero, 4.6, Paint()
      ..color = C.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    for (var i = 0; i < 8; i++) {
      canvas.rotate(math.pi / 4);
      canvas.drawLine(const Offset(5.6, 0), const Offset(6.8, 0), Paint()
        ..color = C.red
        ..strokeWidth = 1.8);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Lines o) => o.v != v || o.c != c;
}

class _Menu extends StatelessWidget {
  final Animation<double> v;
  final String path;
  final ValueChanged<String> go;
  final EdgeInsets pad;
  final double w;

  /// On a computer: only pictures until the pointer comes near.
  final bool rail;
  const _Menu({required this.v, required this.path, required this.go, required this.pad, required this.w, this.rail = false});
  static const row = 58.0;
  @override
  Widget build(BuildContext context) => Watch((_, s) {
        final lit = _lit(path), car = s.activeCar, going = s.orders.where((o) => o.subs.any((x) => x.status == SubStatus.active && x.stage != Stage.completed && x.stage != Stage.done)).length;
        return DefaultTextStyle(
            style: ts(18, c: C.butter),
            child: Stack(children: [
              const Pattern(o: .07, c: C.butter, wind: Offset(5, -9)),
              Padding(
                  padding: EdgeInsets.fromLTRB(0, pad.top + 14, 0, pad.bottom + 10),
                  child: AnimatedBuilder(
                      animation: v,
                      builder: (context, _) {
                        final o = v.value;
                        double at(int i) => rail ? 1 : back(seg(o, .1 + i * .045, .52 + i * .045));
                        final words = rail ? seg(o, .25, .8) : 1.0;
                        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SizedBox(
                              height: 62,
                              child: Stack(children: [
                                if (rail) ...[
                                  Positioned(left: 22, top: 7, child: Opacity(opacity: 1 - words, child: Live(builder: (_, k) => AnimatedBuilder(animation: k, child: const Pic('tyre-side', w: 48, h: 48, cache: 150), builder: (_, p) => Transform.rotate(angle: k.value * 1.2, child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, color: C.red), child: p)))))),
                                  Positioned(left: 24, top: 8, child: IgnorePointer(child: Opacity(opacity: words, child: const Logo(h: 46, ink: C.butter)))),
                                  Positioned.fill(child: Tap(onTap: () => go('/'), label: 'Tyre It', child: const SizedBox())),
                                ] else ...[
                                  Positioned(left: 20, top: 6, child: Transform.translate(offset: Offset((1 - out(seg(o, 0, .6))) * -80, 0), child: const Logo(h: 48, ink: C.butter))),
                                  Positioned(right: 14, top: 5, child: Transform.rotate(angle: (1 - o) * 3, child: IcoBtn('x', label: t('Close the menu'), bg: const Color(0x22FFF0D2), fg: C.butter, onTap: () => Side.open.value = false))),
                                ],
                              ])),
                          Expanded(
                              child: LayoutBuilder(
                                  builder: (_, b) => SingleChildScrollView(
                                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                                      child: SizedBox(
                                          height: row * _main.length,
                                          child: Stack(children: [
                                            // The road all stops lie on; the tyre rolls to the one you are at.
                                            Positioned(left: rail ? 7 : 9, top: 0, bottom: 0, width: 4, child: CustomPaint(painter: _Dashes(rail ? 1 : seg(o, .05, .9)))),
                                            if (lit >= 0)
                                              Spring(
                                                  to: lit.toDouble(), spring: Springs.drop,
                                                  builder: (_, y, _) => Stack(children: [
                                                        Positioned(left: rail ? 16 : 20, right: rail ? 14 : 16, top: y * row + 2, height: row - 4, child: Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: rail ? mix(60 / (Side.rail + 206 - 30), 1, seg(o, 0, 1)) : at(lit).clamp(.02, 1), child: Container(decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(20)))))),
                                                        Positioned(left: rail ? -4 : -2, top: y * row + row / 2 - 13, child: Transform.rotate(angle: y * row / 13, child: const Pic('tyre-side', w: 26, h: 26, cache: 90))),
                                                      ])),
                                            for (final (i, m) in _main.indexed)
                                              Positioned(
                                                  left: rail ? 16 : 20, right: 14, top: i * row, height: row,
                                                  child: Transform.translate(
                                                      offset: Offset((1 - at(i)) * -150, 0),
                                                      child: _Item(m, lit: i == lit, k: at(i), words: words, badge: m.path == '/orders' ? going : 0, onTap: () => go(m.path)))),
                                          ]))))),
                          if (car != null && !rail)
                            Transform.translate(
                                offset: Offset(0, (1 - out(seg(o, .4, 1))) * 120),
                                child: Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 6, 34, 8),
                                    child: Tap(
                                        onTap: () => go('/garage'), label: t('Your {car}', {'car': vehicleById(car.vehicle).model}),
                                        child: Container(
                                            height: 78, padding: const EdgeInsets.fromLTRB(14, 8, 10, 8), decoration: BoxDecoration(color: C.marigold, borderRadius: BorderRadius.circular(22)),
                                            child: Row(children: [
                                              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Your {car}', {'car': vehicleById(car.vehicle).model}), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15, w: 650, c: C.maroon)), Text(carSize(car) ?? '', maxLines: 1, style: ts(20, w: 800, c: C.maroon, h: 1.1))])),
                                              Transform.translate(offset: Offset((1 - o) * -160, 0), child: Car(vehicleById(car.vehicle), w: 122, roll: (1 - o) * -160)),
                                            ])))))
                          else if (rail && car != null)
                            const SizedBox(),
                          Padding(
                              padding: EdgeInsets.fromLTRB(16, 4, rail ? 14 : 34, 0),
                              child: SizedBox(
                                  height: 52,
                                  child: Row(children: [
                                    Tap(
                                        onTap: () {
                                          s.set((s) => s.sound = !s.sound);
                                          Feel.pop();
                                        },
                                        label: t('Sound'), checked: s.sound,
                                        child: Container(width: 60, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0x22FFF0D2), borderRadius: BorderRadius.circular(18)), child: Stack(alignment: Alignment.center, children: [Ico('sound', c: s.sound ? C.marigold : const Color(0x88FFF0D2)), if (!s.sound) Transform.rotate(angle: -.78, child: Container(width: 30, height: 3, color: C.red))]))),
                                    const SizedBox(width: 8),
                                    Expanded(
                                        child: Opacity(
                                            opacity: words,
                                            child: Tap(
                                                onTap: () {
                                                  Feel.tick();
                                                  s.set((s) => s.lang = s.lang == 'en' ? 'hi' : 'en');
                                                },
                                                label: t('Language'), child: Container(height: 48, padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: const Color(0x22FFF0D2), borderRadius: BorderRadius.circular(18)), child: LayoutBuilder(builder: (_, b) => Stack(children: [Spring(to: s.lang == 'en' ? 0 : 1, spring: Springs.drop, builder: (_, x, _) => Transform.translate(offset: Offset(x * b.maxWidth / 2, 0), child: Container(width: b.maxWidth / 2, decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(14))))), Row(children: [for (final (id, n) in const [('en', 'English'), ('hi', 'हिंदी')]) Expanded(child: Center(child: Text(n, maxLines: 1, style: ts(15, w: 750, c: s.lang == id ? C.maroon : C.butter))))])])))))),
                                  ]))),
                        ]);
                      })),
            ]));
      });
}

class _Item extends StatefulWidget {
  final _Stop m;
  final bool lit;
  final double k, words;
  final int badge;
  final VoidCallback onTap;
  const _Item(this.m, {required this.lit, required this.k, required this.words, required this.badge, required this.onTap});
  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  bool over = false;
  @override
  Widget build(BuildContext context) {
    final m = widget.m, up = over || widget.lit;
    return MouseRegion(
        onEnter: (_) => setState(() => over = true), onExit: (_) => setState(() => over = false),
        child: Tap(
            onTap: widget.onTap, label: t(m.name), selected: widget.lit, squash: .95,
            child: Row(children: [
              SizedBox(
                  width: 60,
                  child: Center(
                      child: Stack(clipBehavior: Clip.none, children: [
                        Spring(to: up ? 1 : 0, spring: Springs.pop, builder: (_, v, p) => Transform.rotate(angle: (1 - widget.k) * -1.2 - v * .1, child: Transform.scale(scale: (.4 + .6 * widget.k.clamp(0, 1.2)) * (1 + v * .14), child: p)), child: Pic(m.pic, w: 42, h: 42, cache: 130)),
                        if (widget.badge > 0) Positioned(right: -5, top: -4, child: Container(width: 20, height: 20, alignment: Alignment.center, decoration: BoxDecoration(color: C.marigold, shape: BoxShape.circle, border: Border.all(color: C.maroon, width: 2)), child: Text('${widget.badge}', style: ts(12, w: 800, c: C.maroon, h: 1)))),
                      ]))),
              const SizedBox(width: 8),
              Expanded(child: Opacity(opacity: widget.words, child: Text(t(m.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(20, w: widget.lit ? 800 : 650, c: widget.lit ? C.white : C.butter)))),
            ])));
  }
}

class _Dashes extends CustomPainter {
  final double k;
  _Dashes(this.k);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = const Color(0x55FFF0D2)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var y = 6.0; y < s.height * k; y += 17) {
      c.drawLine(Offset(s.width / 2, y), Offset(s.width / 2, math.min(y + 8, s.height * k)), p);
    }
  }

  @override
  bool shouldRepaint(_Dashes o) => o.k != k;
}
