import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../ui/contact.dart';
import 'shop.dart' show PartnerCard;
import '../core/actions.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/live.dart';
import '../data/api.dart';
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
import '../ui/side.dart';
import '../ui/theme.dart';
import 'buy.dart';
import 'garage.dart';
import 'home_parts.dart';
import 'scenes.dart';

/// ------------------------------------------------------------------ First screen
class Welcome extends StatefulWidget {
  const Welcome({super.key});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> with SingleTickerProviderStateMixin {
  /// Runs 0..3 and starts over; every whole number is a new scene with its own notes.
  late final clock = AnimationController(vsync: this, duration: const Duration(milliseconds: each * 3))..addListener(_beat);
  static const each = 6200;
  int on = 0;
  bool began = false;
  @override
  void initState() {
    super.initState();
    if (!calm()) clock.repeat();
    // The splash leaves first, then the first note.
    Timer(const Duration(milliseconds: 400), () {
      if (mounted) _note(0);
    });
  }

  void _beat() {
    final n = (clock.value * 3).floor().clamp(0, 2);
    if (n != on) {
      setState(() => on = n);
      _note(n);
    }
  }

  void _note(int n) {
    Feel.play('note${n + 1}', .5);
    if (n == 0) Timer(const Duration(milliseconds: 350), () => mounted && on == 0 ? Feel.play('roll', .3) : null);
    if (n == 1) Timer(const Duration(milliseconds: 900), () => mounted && on == 1 ? Feel.play('wrench', .3) : null);
    if (n == 2) Timer(const Duration(milliseconds: 500), () => mounted && on == 2 ? Feel.play('arrive', .4) : null);
  }

  void _to(int n) {
    n = (n + 3) % 3;
    if (calm()) {
      setState(() => on = n);
      return;
    }
    clock.value = n / 3 + .001;
    clock.repeat();
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  void _enter(bool login) {
    Feel.play('leave', .4);
    store.set((s) => s.seen = true);
    Go.to(context, '/');
    if (login) Go.to(context, '/login');
  }

  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final z = MediaQuery.sizeOf(context), wide = isWide(context), small = z.height < 720, fs = wide ? math.min(math.min(z.width * .082, z.height * .155), 132.0) : math.min(z.width * .2, small ? 54.0 : 82.0);
        final words = [t('Find it.'), t('Fit it.'), t('Tyre it.')], lines = [t('Five brands, MRF first. Only the ones that fit.'), t('Visit the service partner. All four are done while you have chai.'), t('Or we bring them to your door, with invoice and warranty card.')];
        const bgs = [C.marigold, C.red, C.mint];
        final bg = bgs[on], ink = C.ink(bg), film = wide ? z.height : math.max(230.0, z.height * (small ? .4 : .46));
        final buttons = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Btn(t('Start shopping'), full: true, kind: bg == C.red ? Kind.cream : Kind.red, onTap: () => _enter(false)),
          const SizedBox(height: 8),
          Btn(t('Log in with mobile number'), full: true, kind: Kind.dark, onTap: () => _enter(true)),
          Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 0), child: Text(t('We use your number and address only for your orders. Nothing is shared for ads.'), textAlign: TextAlign.center, style: ts(14, w: 550, c: C.butter))),
        ]);
        return Scaffold(
            backgroundColor: C.maroon,
            body: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (d) { final v = d.primaryVelocity ?? 0; if (v.abs() > 120) _to(on + (v < 0 ? 1 : -1)); },
                child: AnimatedContainer(
                    duration: Duration(milliseconds: calm() ? 0 : 520), curve: Curves.easeInOut, color: bg,
                    child: DefaultTextStyle(
                        style: ts(17, c: ink),
                        child: Stack(clipBehavior: Clip.hardEdge, children: [
                          Pattern(o: .1, c: ink, wind: const Offset(-22, -8)),
                          if (!wide) Positioned(left: 0, right: 0, bottom: 0, height: small ? 190 : 200, child: const ColoredBox(color: C.maroon)),
                          // The scene of this word
                          Positioned(
                              left: wide ? math.max(gutter(context) + 480, z.width * .44) : 0, right: wide ? 22 : 0, bottom: wide ? 22 : (small ? 148 : 158), top: wide ? 22 : null, height: wide ? null : film,
                              child: Container(clipBehavior: wide ? Clip.antiAlias : Clip.none, decoration: BoxDecoration(color: wide ? C.white.withValues(alpha: .16) : null, borderRadius: BorderRadius.circular(wide ? 44 : 0)), child: AnimatedSwitcher(
                                  duration: Duration(milliseconds: calm() ? 0 : 520), switchInCurve: Curves.easeOutCubic, switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (k, a) => SlideTransition(position: Tween(begin: Offset(k.key == ValueKey(on) ? 1 : -1, 0), end: Offset.zero).animate(a), child: k),
                                  child: KeyedSubtree(key: ValueKey(on), child: on == 0 ? const _Parade() : WayFilm(on == 1 ? 0 : 2, vehicleById('swift')))))),
                          if (!wide) Positioned(left: 0, right: 0, bottom: 0, height: small ? 150 : 160, child: const ColoredBox(color: C.maroon)),
                          SafeArea(
                              child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: wide ? gutter(context) : 0),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(18, 12, 14, 0),
                                        child: Row(children: [
                                          Logo(h: 36, ink: ink, tyre: bg == C.red ? C.marigold : C.red),
                                          const Spacer(),
                                          _SoundBtn(on: s.sound, onTap: () { Feel.ready = true; s.set((s) => s.sound = began ? !s.sound : true); began = true; _to(0); _note(0); }),
                                          const SizedBox(width: 7),
                                          Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(17)), child: Row(children: [for (final (k, n) in [('en', 'English'), ('hi', 'हिंदी')]) Tap(onTap: () { Feel.tick(); s.set((s) => s.lang = k); }, checked: s.lang == k, radio: true, label: n, child: AnimatedContainer(duration: const Duration(milliseconds: 220), height: 44, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 11), decoration: BoxDecoration(color: s.lang == k ? C.butter : const Color(0x00FFF0D2), borderRadius: BorderRadius.circular(14)), child: Text(n, style: ts(15.5, w: 750, c: s.lang == k ? C.maroon : C.butter))))])),
                                        ])),
                                    SizedBox(height: wide ? z.height * .05 : small ? 4 : 14),
                                    for (var i = 0; i < 3; i++)
                                      Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 20),
                                          child: Spring(
                                              from: -1, to: 0, spring: const SpringDescription(mass: 1, stiffness: 170, damping: 16), delay: Duration(milliseconds: 120 + i * 140), builder: (_, v, k) => Transform(transform: Matrix4.translationValues(v * 460, 0, 0)..multiply(Matrix4.skewX(-v * .4)), child: k),
                                              child: Tap(
                                                  onTap: () => _to(i), label: words[i],
                                                  child: Spring(to: i == on ? 1 : 0, spring: Springs.pop, builder: (_, v, _) => Transform.scale(alignment: Alignment.centerLeft, scale: 1 + v * .05, child: Text(words[i], style: ts(fs, w: 800, c: ink.withValues(alpha: (.34 + v * .66).clamp(0, 1)), h: s.lang == 'hi' ? 1.12 : .94, wd: 105, ls: -.03))))))),
                                    Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 0), child: SizedBox(width: wide ? 400 : 320, child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), layoutBuilder: (a, b) => Stack(alignment: Alignment.topLeft, children: [...b, ?a]), child: Text(lines[on], key: ValueKey(on), style: ts(wide ? 22 : 17.5, w: 650, c: ink, h: 1.24))))),
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                                        child: ExcludeSemantics(child: AnimatedBuilder(animation: clock, builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < 3; i++) Container(margin: const EdgeInsets.only(right: 6), width: i == on ? 54 : 16, height: 7, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: ink.withValues(alpha: .25), borderRadius: BorderRadius.circular(4)), alignment: Alignment.centerLeft, child: i == on ? FractionallySizedBox(widthFactor: calm() ? 1 : (clock.value * 3 - i).clamp(0, 1), heightFactor: 1, child: ColoredBox(color: ink)) : null)])))),
                                    const Spacer(),
                                    if (!wide)
                                      Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10), child: buttons)
                                    else
                                      Padding(padding: const EdgeInsets.only(bottom: 34, left: 20), child: Container(width: 440, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(32)), child: buttons)),
                                  ]))),
                        ])))));
      });
}

/// Press it once and the whole opening plays again, with sound.
class _SoundBtn extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const _SoundBtn({required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => Tap(
      onTap: onTap, label: t('Play with sound'), radius: BorderRadius.circular(17),
      child: Container(
          width: 52, height: 52, decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(17)),
          child: Live(builder: (_, k) => CustomPaint(painter: _Bars(k, on)))));
}

class _Bars extends CustomPainter {
  final ValueListenable<double> k;
  final bool on;
  _Bars(this.k, this.on) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) {
    for (var i = 0; i < 4; i++) {
      final h = on ? 8 + 16 * math.pow(math.sin(k.value * (4 + i * .7) + i * 1.3), 2) : 6.0;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s.width / 2 - 13.5 + i * 9, s.height / 2), width: 5, height: h.toDouble()), const Radius.circular(3)), Paint()..color = on ? C.marigold : C.butter);
    }
  }

  @override
  bool shouldRepaint(_Bars o) => o.on != on;
}

/// Five brands roll past, one behind the other, and the one in the middle turns to face you.
class _Parade extends StatelessWidget {
  const _Parade();
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
        final h = b.maxHeight, w = b.maxWidth, s = math.min(h * .8, w * .62), left = w > 800 ? w * .7 : w * .5;
        return Clock(builder: (context, k) {
          final x = calm() ? 0.0 : k / 1.25, base = x.floor(), f = x - base, at = base + ease(seg(f, .35, 1));
          return Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned(left: 0, right: 0, bottom: 0, height: 36, child: CustomPaint(painter: RoadPainter(at * s * 1.1))),
            Positioned(left: left - s * .56, top: h * .5 - s * .56, child: Container(width: s * 1.12, height: s * 1.12, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x59FFF0D2)))),
            for (var i = base - 1; i <= base + 2; i++)
              () {
                final d = i - at, id = brands[(i % 5 + 5) % 5].id, z = 1 - math.min(1, d.abs()) * .3;
                return Positioned(left: left + d * s * 1.1 - s * z / 2, bottom: 18, child: Transform.rotate(angle: d * 1.6, child: SeqView(Seq(id, spinFrames, width: seqWidth(context, s, 640), reach: 3, coarse: 6), at: spinFrame(.28 + (1 - d) * .16), w: s * z, h: s * z, filter: id == 'mrf' ? brighter : null)));
              }(),
          ]);
        });
      });
}

/// The tyre rolls over the letters and lands as the dot. Any touch skips it.
class Splash extends StatefulWidget {
  final VoidCallback onDone;
  const Splash(this.onDone, {super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: Duration(milliseconds: calm() ? 60 : 460))..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
  late final tm = Timer(Duration(milliseconds: calm() ? 350 : 1900), _go);
  void _go() {
    if (mounted && !c.isAnimating) c.forward();
  }

  @override
  void initState() {
    super.initState();
    tm.isActive;
    // On a phone the app may greet at once; a browser waits for the first touch.
    if (!kIsWeb) Feel.ready = true;
    Feel.play('intro', .5);
  }

  @override
  void dispose() {
    tm.cancel();
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: _go, behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(animation: c, child: const ColoredBox(color: C.red, child: Center(child: Logo(h: 108, intro: true, ink: C.butter, tyre: C.rubber))), builder: (_, k) => ClipPath(clipper: _Hole(Curves.easeInOutCubic.transform(c.value)), child: k)));
}

class _Hole extends CustomClipper<Path> {
  final double v;
  _Hole(this.v);
  @override
  Path getClip(Size s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * .5 + 40, s.height * .47), radius: (1 - v) * (s.longestSide + 80)));
  @override
  bool shouldReclip(_Hole o) => o.v != v;
}

/// ------------------------------------------------------------------ Login by code
class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  /// The server's codes are longer than the sample app's.
  static const digits = online ? 6 : 4;
  final ph = TextEditingController(), code = TextEditingController(), name = TextEditingController(), fn = FocusNode();
  String? sent, request;
  bool busy = false, bad = false;
  int left = 0;
  Timer? tm;
  @override
  void dispose() {
    tm?.cancel();
    for (final c in [ph, code, name]) {
      c.dispose();
    }
    fn.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!isPhone(ph.text) || busy) return;
    setState(() => busy = true);
    try {
      // The server shows the code only on a test build; otherwise it goes by SMS.
      final asked = online ? await Remote.requestCode(ph.text) : null;
      if (asked == null) await server(700);
      if (!mounted) return;
      setState(() {
        request = asked?.id;
        sent = asked?.code ?? code4();
        code.clear();
        bad = false;
        left = 30;
      });
      tm?.cancel();
      tm = Timer.periodic(const Duration(seconds: 1), (x) {
        if (!mounted || left == 0) return x.cancel();
        setState(() => left--);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => fn.requestFocus());
    } on Offline {
      if (mounted) toast(context, t('No connection. Try again.'));
    } on ApiError catch (e) {
      if (mounted) toast(context, t(apiSays(e)));
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _check(String c) async {
    setState(() => bad = false);
    if (c.length < digits || busy) return;
    if (!online && c != sent) {
      Feel.no();
      return setState(() => bad = true);
    }
    setState(() => busy = true);
    try {
      if (online) {
        await Remote.verify(request!, c, ph.text, name.text.trim());
      } else {
        await server(500);
        if (!mounted) return;
        store.set((s) => s.user = (name: name.text.trim(), phone: ph.text));
      }
      if (!mounted) return;
      Feel.bolt();
      toast(context, t('You are in'));
      return Go.back(context);
    } on Offline {
      if (mounted) toast(context, t('No connection. Try again.'));
    } on ApiError catch (e) {
      if (mounted) {
        if (e.code == 'OTP_INVALID') {
          Feel.no();
          setState(() => bad = true);
        } else {
          toast(context, t(apiSays(e)));
        }
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final ok = isPhone(ph.text), wrong = ph.text.length == 10 && !ok;
    return Page2(bg: C.red, pattern: .1, maxWidth: 520, header: Top('', back: 'x', actions: const [Logo(h: 32, ink: C.butter, tyre: C.rubber)]), padding: isWide(context) ? null : const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
      Shout(sent != null ? t('Type the code') : t('Your mobile number'), key: ValueKey(sent != null), size: 54),
      const SizedBox(height: 12),
      Text(sent != null ? t('Sent to +91 {p}', {'p': ph.text}) : t('No password. We send you a short code.'), style: ts(18, w: 550)),
      const SizedBox(height: 14),
      if (sent == null) ...[
        Field(t('Mobile number'), ph, digits: true, max: 10, size: 25, showLabel: false, hint: '98765 43210', lead: Text('+91', style: ts(24, w: 800, c: C.maroon)), fill: const [AutofillHints.telephoneNumberNational], error: wrong ? t('Indian mobile numbers start with 6, 7, 8 or 9.') : null, onChanged: (_) => setState(() {}), onDone: _send),
        Field(t('Your name, if you like'), name, max: 40, fill: const [AutofillHints.name]),
        const SizedBox(height: 18),
        Btn(busy ? t('Sending…') : t('Send code'), full: true, kind: Kind.cream, onTap: ok && !busy ? _send : null),
      ] else ...[
        TweenAnimationBuilder(
            key: ValueKey(bad), tween: Tween(begin: bad ? 1.0 : 0.0, end: 0.0), duration: const Duration(milliseconds: 380), builder: (_, k, c) => Transform.translate(offset: Offset(math.sin(k * 18) * 12 * k, 0), child: c),
            child: SizedBox(
                height: 92,
                child: Stack(children: [
                  Row(children: [for (var i = 0; i < digits; i++) ...[if (i > 0) const SizedBox(width: online ? 6 : 10), Expanded(child: Center(child: AspectRatio(aspectRatio: 1, child: AnimatedContainer(duration: const Duration(milliseconds: 180), alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: code.text.length > i ? C.rubber : const Color(0x402B060B), border: Border.all(color: code.text.length == i ? C.butter : const Color(0x00FFF0D2), width: 4)), child: code.text.length > i ? Spring(from: -2, to: 0, spring: Springs.pop, builder: (_, v, k) => Transform.rotate(angle: v, child: k), child: Text(code.text[i], style: ts(online ? 28 : 40, w: 800, c: C.butter, h: 1))) : null))))]]),
                  Positioned.fill(child: Opacity(opacity: .01, child: Field(t(online ? '6 digit code' : '4 digit code'), code, focus: fn, digits: true, max: digits, size: 30, showLabel: false, auto: true, fill: const [AutofillHints.oneTimeCode], onChanged: _check))),
                ]))),
        if (bad) Padding(padding: const EdgeInsets.only(top: 12), child: Semantics(liveRegion: true, child: Text(t('That code is not right. Check it and try again.'), style: ts(17, w: 750)))),
        const SizedBox(height: 16),
        if (sent!.isNotEmpty) Tile(bg: C.butter, r: 22, padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Demo code: {c}', {'c': sent!}), style: ts(22, w: 800)), Text(t('No SMS is sent in this version.'), style: ts(15))])),
        const SizedBox(height: 14),
        Wrap(spacing: gap, runSpacing: gap, children: [Btn(left > 0 ? t('New code in {n}s', {'n': left}) : t('Send a new code'), sm: true, kind: Kind.cream, onTap: left > 0 || busy ? null : _send), Btn(t('Change number'), sm: true, kind: Kind.dark, onTap: () => setState(() => sent = null))]),
        if (busy) const Padding(padding: EdgeInsets.only(top: 20), child: Align(alignment: Alignment.centerLeft, child: ColorFiltered(colorFilter: brighter, child: Rolling()))),
      ],
    ]);
  }
}

/// ------------------------------------------------------------------ Account
class Account extends StatelessWidget {
  const Account({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final car = s.activeCar, wide = isWide(context), v = car == null ? vehicleById('wagonr') : vehicleById(car.vehicle);
        void go(String p) => Go.to(context, p);
        void tog(void Function(Store) f) {
          Feel.tick();
          s.set(f);
        }

        final bought = s.orders.where((o) => o.pay == Pay.paid && stageOf(o) != null), n = bought.fold(0, (n, o) => n + o.subs.where((x) => x.status == SubStatus.active).expand((x) => x.lines).fold(0, (m, l) => m + l.qty)), act = s.orders.where(isActive).length, fits = tyresFor(car).length, check = s.checks.where((c) => c.carId == s.car).firstOrNull;
        Widget num(int v, String name) => Expanded(child: Column(children: [Num(v, pre: '', style: ts(31, w: 800, c: C.maroon)), Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, w: 600, c: C.maroon))]));
        final a = <Widget>[
          // The customer's own card: name on top, their car on the road below
          Tile(
              bg: C.red, height: 404, padding: EdgeInsets.zero, pattern: .1,
              child: Stack(children: [
                Positioned(left: 0, right: 0, bottom: 84, height: 176, child: RepaintBoundary(child: DriveBy(v))),
                Positioned(left: 20, top: 18, right: 18, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Shout(s.user == null ? t('Have we met?') : s.user!.name.isEmpty ? t('Hello there') : s.user!.name, key: ValueKey(s.user?.name), size: 40, c: C.white), const SizedBox(height: 5), Text(s.user == null ? t('Log in to book and track orders.') : '+91 ${s.user!.phone}', style: ts(17, w: 600, c: C.white)), if (s.user == null) Padding(padding: const EdgeInsets.only(top: 12), child: Btn(t('Log in'), sm: true, kind: Kind.cream, onTap: () => go('/login')))])),
                  const Logo(h: 34, ink: C.butter, tyre: C.marigold),
                ])),
                if (car != null && car.plate.isNotEmpty) Positioned(right: 18, top: 100, child: Transform.rotate(angle: .04, child: Plate(car.plate, h: 32))),
                Positioned(left: 0, right: 0, bottom: 0, height: 84, child: ColoredBox(color: C.butter, child: Row(children: [num(s.orders.length, t('Orders')), num(n, t('Tyres')), num(s.cars.length, t('Cars')), num(s.wish.length, t('Saved'))]))),
              ])),
          Tile(
              bg: C.marigold, height: 176, padding: EdgeInsets.zero, pattern: .07, onTap: () => go('/garage'), label: t('My garage'),
              child: Stack(children: [
                Positioned(left: 0, right: 0, bottom: 0, height: 30, child: CustomPaint(painter: RoadPainter(0))),
                Positioned(right: -8, bottom: 10, child: CarIn(v, w: 236, from: 300)),
                Positioned(left: 20, top: 16, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('My garage'), style: ts(30, w: 800)), Text(car == null ? t('Add your first car') : '${carName(car)}\n${carSizeText(car)}', style: ts(16.5, w: 700)), if (car != null) Padding(padding: const EdgeInsets.only(top: 7), child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(10)), child: Text(t('{n} tyres fit', {'n': fits}), style: ts(15, w: 750, c: C.maroon))))])),
              ])),
        ];
        final b = <Widget>[
          Cols(2, [
            for (final (i, (ic, name, sub, p, col)) in [
              ('i-orders', t('Orders'), act == 0 ? t('Nothing on the way') : t('{n} on the way', {'n': act}), '/orders', C.white),
              ('i-check', t('Check tyres'), check == null ? t('Not checked yet') : t('Thinnest {n} mm', {'n': check.mm.reduce(math.min).toStringAsFixed(1)}), '/check', C.mint),
              ('i-care', t('Warranty'), t('Cards and reminders'), '/care', C.cream),
              ('i-service', t('Book a service'), t('Price before you come'), '/service', C.blush),
              ('i-compare', t('Compare sizes'), t('What will change'), '/size-lab', C.white),
              ('i-refer', t('Tell a friend'), s.refer.isEmpty ? t('Get your code') : t('Your code {c}', {'c': s.refer}), '/refer', C.mint),
            ].indexed)
              Reveal(delay: (i ~/ 2) * 60, turn: i.isEven ? -.04 : .04, child: Tile(bg: col, height: 142, padding: const EdgeInsets.fromLTRB(15, 12, 10, 12), onTap: () => go(p), label: '$name. $sub', child: Stack(clipBehavior: Clip.none, children: [Positioned(right: 0, top: -2, child: Live(half: true, builder: (_, k) => AnimatedBuilder(animation: k, builder: (_, c) => Transform.translate(offset: Offset(0, -math.max(0, math.sin(k.value * 1.5 - i * .9)) * 6), child: Transform.rotate(angle: math.sin(k.value * 1.5 - i * .9) * .07, child: c)), child: Pic(ic, h: 62)))), Positioned(left: 0, right: 0, bottom: 0, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(19.5, w: 800)), Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, w: 550, c: C.mute))]))]))),
          ]),
          Rows([Row2('heart', t('Saved tyres'), value: '${s.wish.length}', onTap: () => go('/saved')), Row2('pin', t('Addresses'), value: '${s.addresses.length}', onTap: () => go('/addresses')), Row2('help', t('Help'), onTap: () => go('/help')), Row2('lock', t('Privacy and terms'), onTap: () => go('/privacy'))]),
          Rows([
            if (!online) Row2('bell', t('Order alerts'), sub: t('Only about your orders'), on: s.push, onTap: () => tog((s) => s.push = !s.push)),
            if (!online) Row2('phone', t('WhatsApp updates'), sub: t('Off until you switch it on'), on: s.whatsapp, onTap: () => tog((s) => s.whatsapp = !s.whatsapp)),
            Row2('sound', t('Sounds'), on: s.sound, onTap: () => tog((s) => s.sound = !s.sound)),
            Row2('globe', t('Language'), value: s.lang == 'en' ? 'English' : 'हिंदी', onTap: () => tog((s) => s.lang = s.lang == 'en' ? 'hi' : 'en')),
          ]),
          Rows([
            if (demoTools && !online) Row2('flask', t('Demo controls'), onTap: () => sheet(context, t('Demo controls'), (_) => const BenchPanel())),
            if (s.user != null) Row2('back', t('Log out'), onTap: () { online ? Remote.signOut() : s.set((s) => s.user = null); toast(context, t('Logged out')); }),
          ]),
          const Padding(padding: EdgeInsets.symmetric(vertical: 26), child: Center(child: Logo(h: 60))),
        ];
        Widget col(List<Widget> l) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final x in l) Padding(padding: const EdgeInsets.only(bottom: gap), child: x)]);
        return Page2(side: wide ? col(a) : null, header: wide ? null : SizedBox(height: 68, child: Padding(padding: const EdgeInsets.fromLTRB(6, 0, 18, 0), child: Row(children: [const MenuBtn(), const SizedBox(width: 6), Text(t('Account'), style: ts(38, w: 800))]))), children: [if (!wide) col(a), col(b)]);
      });
}

/// For whoever tests or presents the app. Not part of the customer product, so English only.
class BenchPanel extends StatelessWidget {
  const BenchPanel({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final b = s.bench, o = s.orders.firstOrNull;
        Widget sec(String h, List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(2, 14, 2, 7), child: Text(h, style: ts(15, w: 750))), Wrap(spacing: gap, runSpacing: gap, children: c)]);
        void set(Bench x) => s.set((s) => s.bench = x);
        Widget chip(String n, bool on, VoidCallback f) => Chip2(n, on: on, bg: const Color(0x144B0D16), onTap: f);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          sec('Next payment', [chip('Success', b.pay == Pay.paid, () => set(b.copy(pay: Pay.paid))), chip('Pending', b.pay == Pay.pending, () => set(b.copy(pay: Pay.pending))), chip('Failed', b.pay == Pay.failed, () => set(b.copy(pay: Pay.failed)))]),
          sec('Conditions', [chip('Last tyre just sold', b.race, () => set(b.copy(race: !b.race))), chip('Offline', b.offline, () => set(b.copy(offline: !b.offline))), chip('Slow network', b.slow, () => set(b.copy(slow: !b.slow))), chip('Less motion', b.calm, () => set(b.copy(calm: !b.calm)))]),
          sec('Latest order', o == null
              ? [Text('Place an order first.', style: ts(15, c: C.mute))]
              : [
                  if (o.pay == Pay.hold && o.ask == null) ...[chip('Stock is there', false, () => patch(o.id, (o) => o.copy(ask: true))), chip('Stock is not there', false, () => patch(o.id, (o) => o.copy(ask: false)))],
                  if (o.pay == Pay.pending) ...[chip('Bank says paid', false, () => settle(o.id, true)), chip('Bank says failed', false, () => settle(o.id, false))],
                  if (o.pay == Pay.paid && stageOf(o) != null && stageOf(o) != Stage.completed) chip('Move to next step', false, () => advance(o.id)),
                  Text('${o.id}, ${stageOf(o)?.name ?? 'cancelled'}', style: ts(15, c: C.mute)),
                ]),
          sec('Start again', [chip('Reset the demo', false, () { Navigator.pop(context); s.reset(); Go.to(context, '/'); })]),
        ]);
      });
}

class Addresses extends StatelessWidget {
  const Addresses({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        void edit([Address? a]) => sheet(context, a == null ? t('New address') : t('Edit address'), (c) => AddressForm(start: a, onSave: (n) {
              if (online && a != null) Remote.editAddress(n).catchError((_) {});
              s.set((s) => s.addresses = a == null ? [...s.addresses, n] : [for (final x in s.addresses) x.id == n.id ? n : x]);
              Navigator.pop(c);
            }));
        return Page2(header: Top(t('Addresses')), bar: Btn(t('Add an address'), icon: 'plus', full: true, onTap: edit), children: [
          if (s.addresses.isEmpty) Tile(bg: C.mint, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36), child: Column(children: [const Doodle('house', w: 180), const SizedBox(height: 18), Text(t('No address yet'), style: ts(29, w: 800)), const SizedBox(height: 8), Text(t('Add one for pickup or delivery.'), textAlign: TextAlign.center)])),
          for (final a in s.addresses)
            Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: Reveal(
                    key: ValueKey(a.id),
                    child: Tile(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(a.label), style: ts(23, w: 800)), const SizedBox(height: 5), Text('${a.name}, ${a.phone}\n${a.line}, ${a.pin}', style: ts(16)), const SizedBox(height: 12), Row(children: [Btn(t('Edit'), sm: true, kind: Kind.soft, onTap: () => edit(a)), const SizedBox(width: gap), Btn(t('Remove'), sm: true, kind: Kind.soft, onTap: () { final was = s.addresses; if (online) Remote.drop('addresses', a.id);
                      s.set((s) => s.addresses = s.addresses.where((x) => x.id != a.id).toList()); toast(context, t('Address removed'), t('Undo'), () => s.set((s) => s.addresses = [for (final x in was) online && x.id == a.id ? Address(id: uid('A'), label: x.label, name: x.name, phone: x.phone, line: x.line, pin: x.pin, map: x.map) : x])); })])])))),
        ]);
      });
}

const _faq = [('Is fitting really free?', 'Your first fitting at the service partner is free. Balancing, alignment, pickup and delivery are extra and always shown before you pay.'), ('Can I cancel?', 'Yes, free of charge until your tyres are ready. The money goes back the way you paid.'), ('Who gives the warranty?', 'The tyre maker, through the service partner on your invoice. We help you raise the claim.'), ('What if the size is wrong?', 'If the tyre does not match the size on your order, we change it at no cost.'), ('Is change or return free?', 'Yes. Change, return or replacement is free. If you change the size, you pay only the price difference.'), ('Can I change my order?', 'Yes, until your tyres are ready. Open the order and press Modify order.')];

class HelpPage extends StatefulWidget {
  final String? order, topic;
  const HelpPage({super.key, this.order, this.topic});
  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  int q = -1;
  late String topic = widget.topic ?? 'Order';
  late String? ord = widget.order;
  bool busy = false;
  final note = TextEditingController();
  @override
  void initState() {
    super.initState();
    if (widget.topic != null) WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  String kind = 'return';
  int lineAt = 0;

  /// For a handed-over order: which tyre, and what should happen with it.
  Widget _what(StateSetter up) {
    final o = store.order(ord);
    if (!online || topic != 'Change' || o == null || (stageOf(o)?.index ?? 0) < Stage.done.index) return const SizedBox.shrink();
    final lines = o.subs.expand((x) => x.lines).toList();
    Widget pick(String label, bool on, VoidCallback tap) => Chip2(label, on: on, radio: true, bg: const Color(0x144B0D16), onTap: () { Feel.tick(); up(tap); });
    return Padding(
        padding: const EdgeInsets.only(top: gap),
        child: Wrap(spacing: gap, runSpacing: gap, children: [
          pick(t('Return'), kind == 'return', () => kind = 'return'),
          pick(t('Replacement'), kind == 'replacement', () => kind = 'replacement'),
          if (lines.length > 1) for (final (i, l) in lines.indexed) pick('${tyreOrNull(l.sku)?.name ?? ''} ${tyreOrNull(l.sku)?.size ?? ''}', lineAt == i, () => lineAt = i),
        ]));
  }

  void _ask() => sheet(context, t('Tell us'), (c) => StatefulBuilder(builder: (c, up) {
        Future<void> send() async {
          up(() => busy = true);
          try {
            final String id;
            final done = store.order(ord);
            if (online && topic == 'Change' && done?.sid != null && (stageOf(done!)?.index ?? 0) >= Stage.done.index) {
              final line = done.subs.expand((x) => x.lines).elementAt(lineAt);
              await Remote.changeRequest(done, type: kind, lineId: line.lid!, reason: note.text.trim().isEmpty ? kind : note.text.trim());
              note.clear();
              if (c.mounted) Navigator.pop(c);
              if (mounted) toast(context, t('Got it. We will look at your request.'));
              return;
            }
            if (online) {
              if (!Api.signedIn) {
                if (c.mounted) Navigator.pop(c);
                if (mounted) Go.to(context, '/login');
                return;
              }
              id = await Remote.ticket(topic: Remote.topicOf(topic), orderSid: store.order(ord)?.sid, message: note.text.trim().isEmpty ? topic : note.text.trim());
            } else {
              await server(700);
              id = uid('HT');
              store.set((s) => s.tickets = [Ticket(id: id, order: ord, topic: topic, note: note.text.trim(), at: DateTime.now().millisecondsSinceEpoch), ...s.tickets]);
            }
            note.clear();
            if (c.mounted) Navigator.pop(c);
            if (mounted) toast(context, t('Got it. Your ticket is {id}', {'id': id}));
          } on ApiError catch (e) {
            if (mounted) toast(context, t(apiSays(e)));
          } on Offline {
            if (mounted) toast(context, t('No connection. Your words are still here.'));
          }
          busy = false;
          if (c.mounted) up(() {});
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: gap, runSpacing: gap, children: [for (final x in ['Order', 'Payment', 'Wrong tyre', 'Change', 'Fitting', 'Warranty', 'Something else']) Chip2(t(x), on: topic == x, radio: true, bg: const Color(0x144B0D16), onTap: () { Feel.tick(); up(() => topic = x); })]),
          _what(up),
          if (store.orders.isNotEmpty) ...[Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 7), child: Text(t('Which order?'), style: ts(15, w: 700))), Wrap(spacing: gap, runSpacing: gap, children: [for (final o in store.orders.take(4)) Chip2(o.id, on: ord == o.id, bg: const Color(0x144B0D16), onTap: () => up(() => ord = ord == o.id ? null : o.id))])],
          Field(t('What happened?'), note, lines: 4, max: 600, onChanged: (_) => up(() {})),
          const SizedBox(height: 16),
          Btn(busy ? t('Sending…') : t('Send'), full: true, onTap: note.text.trim().length < 5 || busy ? null : send),
        ]);
      }));
  @override
  Widget build(BuildContext context) => Watch((context, s) => Page2(
          header: Top(t('Help')),
          side: Tile(bg: C.mint, height: 226, padding: EdgeInsets.zero, pattern: .06, child: Stack(children: [const Positioned(right: 14, bottom: 22, child: Doodle('chat', w: 138)), Positioned(left: 20, top: 20, width: 230, child: Shout(t('What went flat?'), size: 38)), Positioned(left: 20, top: 104, width: 190, child: Text(t('Write to us and follow the answer here.'))), Positioned(left: 20, bottom: 18, child: Btn(t('Start a ticket'), sm: true, onTap: _ask))])),
          children: [
            PartnerCard(myPartner(s)),
            const SizedBox(height: gap),
            ShareLocation(myPartner(s), note: 'I need help here.'),
            if (s.tickets.isNotEmpty) H2(t('Your tickets'), size: 24, padding: const EdgeInsets.fromLTRB(4, 24, 4, 11)),
            for (final x in s.tickets) Padding(padding: const EdgeInsets.only(bottom: gap), child: Reveal(key: ValueKey(x.id), child: Tile(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(x.id, style: ts(18, w: 750))), Text(t(x.status == 'Open' ? 'Still open' : x.status), style: ts(15, w: 750, c: C.leaf))]), Text('${t(x.topic)}${x.order == null ? '' : ', ${x.order}'}\n${x.note}', style: ts(16))])))),
            H2(t('People ask'), size: 24, padding: const EdgeInsets.fromLTRB(4, 24, 4, 11)),
            for (final (i, (a, b)) in _faq.indexed) Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: q == i ? C.cream : C.white, r: 22, padding: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Tap(squash: .99, expanded: q == i, label: t(a), onTap: () { Feel.tick(); setState(() => q = q == i ? -1 : i); }, child: Padding(padding: const EdgeInsets.all(18), child: Row(children: [Expanded(child: Text(t(a), style: ts(18, w: 750))), AnimatedRotation(turns: q == i ? .5 : 0, duration: const Duration(milliseconds: 240), child: const Ico('down', s: 20))]))), AnimatedSize(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: q == i ? Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 18), child: Text(t(b), style: ts(16))) : const SizedBox(width: double.infinity))]))),
            const SizedBox(height: 18),
            Tile(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Not happy with our answer?'), style: ts(21, w: 800)), const SizedBox(height: 6), Text(t(Config.grievance), style: ts(16)), Kv(t('Phone'), t(Config.phone))])),
          ]));
}

class Privacy extends StatelessWidget {
  const Privacy({super.key});
  static const _p = [('What we keep', 'Your number, name, addresses, cars and orders. In this demo they stay on this phone only.', C.blush), ('Why', 'To fit, deliver, bill and support your order. Nothing else.', C.marigold), ('Who sees it', 'The service partner and the driver see only what they need for your order.', C.mint), ('Your choice', 'Alerts and WhatsApp are off until you switch them on. You can delete your data below.', C.cream)];
  @override
  Widget build(BuildContext context) => Page2(header: Top(t('Privacy and terms')), children: [
        for (final (i, (a, b, c)) in _p.indexed) Padding(padding: const EdgeInsets.only(bottom: gap), child: Reveal(from: Offset(i.isEven ? -80 : 80, 40), turn: i.isEven ? -.04 : .04, child: Tile(bg: c, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(a), style: ts(29, w: 800)), const SizedBox(height: 6), Text(t(b))])))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12), child: Text(t('Draft text. The final policy must be approved by the owner before launch.'), style: ts(15, c: C.mute))),
        Btn(t('Delete my data'), kind: Kind.soft, full: true, onTap: () => sheet(context, t('Delete everything?'), (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t('Your cars, addresses, saved tyres and login are removed from this phone. Orders stay, because invoices must be kept by law.')),
              const SizedBox(height: 18),
              Row(children: [
                Btn(t('Delete'), kind: Kind.soft, onTap: () async {
                  if (online && Api.signedIn) {
                    try {
                      await Remote.erase();
                    } catch (_) {
                      if (c.mounted) toast(c, t('No connection. Try again.'));
                      return;
                    }
                  }
                  store.set((s) {
                    s.user = null;
                    s.cars = [];
                    s.car = null;
                    s.addresses = [];
                    s.wish = [];
                    s.compare = [];
                    s.recent = [];
                    s.notify = [];
                    s.checks = [];
                    s.remind = {};
                    s.cart = [];
                    s.draft = null;
                    s.hold = null;
                  });
                  Navigator.pop(c);
                  toast(context, t('Deleted'));
                  Go.to(context, '/');
                }),
                const SizedBox(width: gap),
                Expanded(child: Btn(t('Keep it'), full: true, onTap: () => Navigator.pop(c))),
              ]),
            ]))),
      ]);
}
