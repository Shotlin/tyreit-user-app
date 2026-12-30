import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/rules.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/cards.dart';
import '../ui/dock.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/logo.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/side.dart';
import '../ui/theme.dart';
import '../ui/wear.dart';
import 'hero.dart';
import 'home_parts.dart';
import 'shop.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final sc = Glide();
  @override
  void initState() {
    super.initState();
    Dock.again.addListener(_top);
  }

  void _top() {
    if (!sc.hasClients || !TickerMode.valuesOf(context).enabled) return;
    if (sc.offset > 1100) sc.jumpTo(1100);
    sc.animateTo(0, duration: Duration(milliseconds: calm() ? 1 : 650), curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    Dock.again.removeListener(_top);
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context), g = gutter(context);
    Widget inset(Widget c) => SliverPadding(padding: EdgeInsets.symmetric(horizontal: g), sliver: SliverToBoxAdapter(child: c));
    return Scaffold(
        body: DefaultTextStyle(
            style: ts(17, c: C.maroon),
            child: SafeArea(
                bottom: false,
                child: Column(children: [
                  wide ? const WebTop() : const _Head(),
                  Expanded(
                      child: CustomScrollView(controller: sc, slivers: [
                    const SliverToBoxAdapter(child: Near(child: HeroFitting())),
                    const SliverToBoxAdapter(child: Near(child: Ribbon())),
                    inset(const Near(child: Doors())),
                    inset(const _Due()),
                    const SliverToBoxAdapter(child: SizedBox(height: 34)),
                    const SliverToBoxAdapter(child: _BrandStage()),
                    inset(const _Shelf()),
                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                    const SliverToBoxAdapter(child: _Inside()),
                    const SliverToBoxAdapter(child: Roads()),
                    inset(H2(t('Three ways to get it'), size: wide ? 48 : 34)),
                    const SliverToBoxAdapter(child: Ways()),
                    inset(Near(child: Padding(padding: const EdgeInsets.only(top: 40), child: TreadCheck(onCheck: () => Go.to(context, '/check'))))),
                    inset(const Near(child: Helpers())),
                    const SliverToBoxAdapter(child: Near(child: Foot())),
                  ])),
                ]))));
  }
}

class _Head extends StatelessWidget {
  const _Head();
  @override
  Widget build(BuildContext context) => Watch((c, s) => SizedBox(
      height: 62,
      child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, pad, 0),
          child: Row(children: [
            const MenuBtn(),
            const SizedBox(width: 4),
            const Logo(h: 37),
            const SizedBox(width: 10),
            Expanded(child: Align(alignment: Alignment.centerRight, child: Tap(onTap: () => pinSheet(context), label: t('Change delivery area, now {pin}', {'pin': s.pin}), child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: Row(mainAxisSize: MainAxisSize.min, children: [const Ico('pin', s: 20, c: C.red), const SizedBox(width: 5), Flexible(child: Text(zones[s.pin] == null ? s.pin : t(zones[s.pin]!.area).split(',').first, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15, w: 650)))]))))),
            const SizedBox(width: 10),
            const CartBtn(),
          ]))));
}

/// Reminders the customer asked for, shown only when they are due.
class _Due extends StatelessWidget {
  const _Due();
  @override
  Widget build(BuildContext context) => Watch((c, s) {
        final now = DateTime.now().millisecondsSinceEpoch, due = s.remind.entries.where((e) => now - e.value > (e.key == 'pressure' ? 30 : 180) * 864e5).toList();
        if (due.isEmpty) return const SizedBox();
        return Padding(padding: const EdgeInsets.only(top: gap), child: Tile(bg: C.cream, onTap: () => Go.to(context, '/care'), child: Row(children: [const Pic('p-gauge', h: 60), const SizedBox(width: 14), Expanded(child: Text(due.first.key == 'pressure' ? t('A month has passed. Check your tyre pressure.') : t('Six months have passed. Look at your tyres.'), style: ts(18, w: 700))), const Ico('next')])));
      });
}

/// 4. Five brands. Scrolling rolls one tyre out and the next one in, and the room changes colour.
class _BrandStage extends StatelessWidget {
  const _BrandStage();
  @override
  Widget build(BuildContext context) => PinStage(
      extra: 3.2,
      builder: (context, p, z) {
        final x = p * (brands.length - 1), i = x.floor().clamp(0, brands.length - 2), f = x - i, slide = i + ease(seg(f, .3, .9)), wide = z.width >= wideAt, on = slide.round();
        final b = brands[on], bg = C.brand(brands[i].id), nx = C.brand(brands[i + 1].id), s = math.min(z.width * (wide ? .42 : .86), z.height * .56), wipe = ease(seg(f, .3, .85)), hub = Offset(z.width / 2, z.height * (wide ? .5 : .47));
        final ink = C.ink(C.brand(b.id)), from = tyres.where((t) => t.brand == b.id && t.stock != Stock.out).map((t) => t.price).reduce(math.min);
        return Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned.fill(child: ColoredBox(color: bg)),
          if (wipe > 0) Positioned.fill(child: ClipPath(clipper: _Disc(hub, wipe * z.longestSide * .85), child: ColoredBox(color: nx))),
          Pattern(o: .08, c: ink),
          Positioned(left: hub.dx - s * .5, top: hub.dy - s * .5, child: Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: ink.withValues(alpha: b.id == 'mrf' ? .2 : .13)))),
          for (var k = 0; k < brands.length; k++)
            if ((k - slide).abs() < 1) Positioned(left: 0, right: 0, top: wide ? z.height * .06 : z.height * .1, child: Transform.translate(offset: Offset((k - slide) * z.width * 1.5, 0), child: Center(child: SizedBox(width: z.width - 36, height: wide ? 220 : 116, child: FittedBox(fit: BoxFit.scaleDown, child: Text(brands[k].name.toUpperCase(), maxLines: 1, style: ts(wide ? 210 : 104, w: 800, c: C.ink(C.brand(brands[k].id)), wd: brands[k].name.length > 8 ? 75 : 100))))))),
          for (var k = 0; k < brands.length; k++)
            if ((k - slide).abs() < 1)
              Positioned(
                  left: hub.dx - s / 2 + (k - slide) * z.width, top: hub.dy - s / 2,
                  child: Transform.rotate(angle: (k - slide) * .5, child: Clock(builder: (context, q) => SeqView(Seq(brands[k].id, spinFrames, width: seqWidth(context, s, 640)), at: spinFrame(.3 + x * .62 + q * .07), w: s, h: s, filter: brands[k].id == 'mrf' ? brighter : null)))),
          Positioned(
              left: wide ? gutter(context) : 20, right: 20, bottom: wide ? 46 : 26,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 260), layoutBuilder: (a, b) => Stack(alignment: Alignment.bottomLeft, children: [...b, ?a]), child: Column(key: ValueKey(b.id), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(b.line), style: ts(wide ? 34 : 25, w: 800, c: ink)), const SizedBox(height: 5), Text(t('From {p} a tyre', {'p': rupee(from)}), style: ts(17, w: 650, c: ink)), const SizedBox(height: 14), Btn(t('Shop {b}', {'b': b.name}), kind: b.id == 'ceat' || b.id == 'mrf' || b.id == 'bridgestone' ? Kind.cream : Kind.dark, onTap: () { shopFilter.value = Filter(brands: {b.id}); Go.to(context, '/shop'); })]))),
                Column(children: [for (var k = 0; k < brands.length; k++) AnimatedContainer(duration: const Duration(milliseconds: 220), margin: const EdgeInsets.only(top: 7), width: 9, height: k == on ? 30 : 9, decoration: BoxDecoration(color: ink.withValues(alpha: k == on ? 1 : .35), borderRadius: BorderRadius.circular(5)))]),
              ])),
        ]);
      });
}

class _Disc extends CustomClipper<Path> {
  final Offset o;
  final double r;
  _Disc(this.o, this.r);
  @override
  Path getClip(Size s) => Path()..addOval(Rect.fromCircle(center: o, radius: r));
  @override
  bool shouldReclip(_Disc x) => x.r != r;
}

/// 5. Tyres in the customer's own size, as a shelf that turns in depth.
class _Shelf extends StatefulWidget {
  const _Shelf();
  @override
  State<_Shelf> createState() => _ShelfState();
}

class _ShelfState extends State<_Shelf> {
  PageController? c;
  double vf = 0;
  @override
  void dispose() {
    c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final car = s.activeCar, size = carSize(car) ?? '185/65 R15', list = tyres.where((x) => x.size == size && x.stock != Stock.out).toList(), wide = isWide(context);
        final title = H2(car != null ? t('Picked for your {car}', {'car': vehicleById(car.vehicle).model}) : t('Most asked size, {s}', {'s': size}), size: wide ? 48 : 34);
        if (wide) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [title, Cols(5, [for (var i = 0; i < list.length; i++) TyreCard(list[i], i: i, h: 330)])]);
        return LayoutBuilder(builder: (_, b) {
          final f = (252 / b.maxWidth).clamp(.4, .9);
          if (c == null || (f - vf).abs() > .02) {
            c?.dispose();
            vf = f;
            c = PageController(viewportFraction: f, initialPage: list.length > 1 ? 1 : 0);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            title,
            SizedBox(
                height: 336,
                child: PageView.builder(
                    controller: c, clipBehavior: Clip.none, itemCount: list.length, onPageChanged: (_) => Feel.tick(),
                    itemBuilder: (_, i) => AnimatedBuilder(
                        animation: c!,
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8), child: TyreCard(list[i], h: 320, enter: false)),
                        builder: (_, k) {
                          final d = ((c!.hasClients && c!.position.haveDimensions ? c!.page! : c!.initialPage.toDouble()) - i).clamp(-1.6, 1.6);
                          return Transform(alignment: d > 0 ? Alignment.centerRight : Alignment.centerLeft, transform: Matrix4.identity()..setEntry(3, 2, .0011)..rotateY(calm() ? 0 : -d * .5)..scaleByDouble(1 - d.abs() * .07, 1 - d.abs() * .07, 1, 1), child: k);
                        }))),
          ]);
        });
      });
}

/// 6. The tyre opens up, layer by layer.
class _Inside extends StatelessWidget {
  const _Inside();
  static const layers = [('Tread', 'Grips the road and throws out water', .12), ('Nylon cap', 'Keeps the tyre round at speed', .325), ('Steel belts', 'Keep the tread flat and strong', .505), ('Fabric body', 'Carries the weight of your car', .665), ('Liner and bead', 'Holds the air and grips the rim', .87)];
  @override
  Widget build(BuildContext context) => PinStage(
      extra: 2.4,
      builder: (context, p, z) {
        final wide = z.width >= wideAt, g = gutter(context), h = math.min(math.min(z.height * (wide ? .92 : .7), 780.0), wide ? 780.0 : z.width * 1.12), w = h * .7, top = wide ? (z.height - h) / 2 : z.height * .235, left = wide ? z.width / 2 - w * .36 : z.width - w * .96 - (z.width > 430 ? (z.width - 430) / 3 : 0);
        final open = ease(seg(p, .04, .62));
        return ColoredBox(
            color: C.blush,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              const Pattern(o: .06),
              Positioned(left: left + w * .5 - h * .43, top: top + h * .08, child: Container(width: h * .86, height: h * .86, decoration: BoxDecoration(shape: BoxShape.circle, color: C.white.withValues(alpha: .38)))),
              Positioned(left: left, top: top, child: SeqView(Seq('ex', 48, width: seqWidth(context, w, 760), reach: 5), at: open * 47, w: w, h: h)),
              Positioned(left: wide ? g : 20, top: wide ? z.height * .12 : 26, width: wide ? z.width * .3 : z.width - 40, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Shout(t('One tyre is five tyres.'), size: wide ? 72 : math.min(46, z.width * .112)), const SizedBox(height: 10), if (wide) Text(t('Every layer has one job. Good tyres do all five.'), style: ts(21, w: 550))])),
              for (var i = 0; i < 5; i++)
                () {
                  final k = out(seg(p, .4 + i * .09, .52 + i * .09)), y = top + h * layers[i].$3, right = wide;
                  return Positioned(
                      left: right ? left + w * .98 : 20, top: y - 30, width: right ? 330 : math.max(104, left + w * .13 - 18),
                      child: Opacity(opacity: k, child: Transform.translate(offset: Offset((1 - k) * (right ? 60 : -60), 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(layers[i].$1), style: ts(wide ? 27 : 19, w: 800, h: 1.05)), const SizedBox(height: 2), Text(t(layers[i].$2), style: ts(wide ? 17 : 14, w: 550, c: C.mute, h: 1.18))]))));
                }(),
            ]));
      });
}

