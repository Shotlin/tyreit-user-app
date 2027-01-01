import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/live.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import '../data/partners.dart';
import '../ui/contact.dart';
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/cards.dart';
import '../ui/dock.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/side.dart';
import '../ui/theme.dart';
import 'scenes.dart';

/// Lives outside the page so any tile in the app can open the shop already set up.
final shopFilter = ValueNotifier(const Filter());
const uses = ['City', 'Highway', 'Rain', 'Rough'];

/// The picture that stands for each class of vehicle.
const segmentPics = {Segment.twoWheeler: 'v-splendor', Segment.threeWheeler: 'v-auto', Segment.passengerCar: 'car-swift', Segment.scv: 'v-ace', Segment.lcv: 'v-bolero', Segment.hcv: 'v-truck', Segment.tractor: 'v-tractor', Segment.otr: 'v-jcb'};

class Shop extends StatefulWidget {
  const Shop({super.key});
  @override
  State<Shop> createState() => _ShopState();
}

class _ShopState extends State<Shop> {
  final sc = Glide();
  @override
  void initState() {
    super.initState();
    shopFilter.addListener(_up);
    Dock.again.addListener(_top);
  }

  void _top() {
    if (sc.hasClients && TickerMode.valuesOf(context).enabled) sc.animateTo(0, duration: Duration(milliseconds: calm() ? 1 : 600), curve: Curves.easeInOutCubic);
  }

  void _up() {
    if (sc.hasClients && sc.offset > 0) sc.jumpTo(0);
  }

  @override
  void dispose() {
    shopFilter.removeListener(_up);
    Dock.again.removeListener(_top);
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([store, shopFilter]),
      builder: (context, _) {
        final f = shopFilter.value, car = store.activeCar, list = runFilter(f, car), wide = isWide(context), g = gutter(context), w = MediaQuery.sizeOf(context).width;
        final n = wide ? 4 : w >= 620 ? 3 : 2, ratioH = wide ? 340.0 : 286.0;
        void brand(String id) {
          Feel.tick();
          shopFilter.value = f.copy(brands: f.brands.contains(id) ? ({...f.brands}..remove(id)) : {...f.brands, id});
        }

        final title = f.size ?? (f.byCar(car) ? t('For your {car}', {'car': vehicleById(car!.vehicle).model}) : f.seg != null ? t(segmentNames[f.seg]!) : f.tubes ? t('All tubes') : t('All tyres'));
        final only = f.brands.length == 1 ? f.brands.first : null, bg = only == null ? C.marigold : C.brand(only);
        return Scaffold(
            body: SafeArea(
                bottom: false,
                child: Stack(children: [
                  Column(children: [
                    if (wide) const WebTop(),
                    Expanded(
                        child: CustomScrollView(controller: sc, slivers: [
                      SliverToBoxAdapter(
                          child: AnimatedContainer(
                              duration: const Duration(milliseconds: 420), curve: Curves.easeOut, height: wide ? 300 : 236, margin: EdgeInsets.fromLTRB(wide ? g : 0, 0, wide ? g : 0, 0), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: bg, borderRadius: wide ? BorderRadius.circular(40) : const BorderRadius.vertical(bottom: Radius.circular(34))),
                              child: DefaultTextStyle(
                                  style: ts(17, c: C.ink(bg)),
                                  child: Stack(clipBehavior: Clip.hardEdge, children: [
                                    Pattern(o: .08, c: C.ink(bg)),
                                    Positioned.fill(child: ShopStage(key: ValueKey(only), brand: only, bg: bg, size: wide ? 270 : 176, right: wide ? 70 : -14, bottom: wide ? 14 : 13)),
                                    if (!wide) Positioned(left: 6, top: 7, child: MenuBtn(c: C.ink(bg))),
                                    if (!wide) Positioned(right: 12, top: 8, child: CartBtn(bg: C.butter, fg: C.maroon)),
                                    Positioned(
                                        left: wide ? 40 : 20, bottom: wide ? 52 : 42, right: wide ? 400 : 158,
                                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                          // A long title gets smaller instead of climbing into the menu button
                                          ConstrainedBox(constraints: BoxConstraints(maxHeight: wide ? 190 : 96), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.bottomLeft, child: SizedBox(width: wide ? math.max(260, w - 2 * g - 440) : w - 178, child: Shout(only != null && f.size == null && (car == null || !f.mine) ? brandById(only).name : title, key: ValueKey('$title$only'), size: wide ? 78 : 41)))),
                                          const SizedBox(height: 7),
                                          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(12)), child: Row(mainAxisSize: MainAxisSize.min, children: [Num(list.length, pre: '', style: ts(18, w: 800, c: C.butter)), const SizedBox(width: 5), Text(f.tubes ? (list.length == 1 ? t('tube') : t('tubes')) : list.length == 1 ? t('tyre') : t('tyres'), style: ts(18, w: 750, c: C.butter))])),
                                        ])),
                                  ])))),
                      SliverToBoxAdapter(child: SegmentRow(car: car, padding: g)),
                      SliverPersistentHeader(
                          pinned: true,
                          delegate: _Sticky(
                              64,
                              ColoredBox(
                                  color: C.butter,
                                  child: ListView(scrollDirection: Axis.horizontal, padding: EdgeInsets.symmetric(horizontal: g, vertical: 10), children: [
                                    Chip2(f.count == 0 ? t('Filter') : '${t('Filter')} (${f.count})', icon: 'filter', on: f.count > 0, onTap: () => _filters(context)),
                                    const SizedBox(width: 6),
                                    if (car != null) ...[Chip2(t('Only my size'), on: f.byCar(car), icon: 'car', onTap: () { Feel.tick(); shopFilter.value = f.copy(mine: !f.byCar(car), noSize: true, noSeg: true); }), const SizedBox(width: 6)],
                                    Chip2(t('Tubes'), on: f.tubes, onTap: () { Feel.tick(); shopFilter.value = f.copy(tubes: !f.tubes, uses: {}); }),
                                    const SizedBox(width: 6),
                                    Chip2(t('Retread & refurbished'), on: false, onTap: () => Go.to(context, '/renewed')),
                                    const SizedBox(width: 6),
                                    if (f.size != null) ...[Chip2('${f.size}  ×', on: true, onTap: () => shopFilter.value = f.copy(noSize: true)), const SizedBox(width: 6)],
                                    for (final b in brands) ...[Chip2(b.name, on: f.brands.contains(b.id), onTap: () => brand(b.id)), const SizedBox(width: 6)],
                                  ])))),
                      if (list.isEmpty)
                        SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(g, 10, g, 40), child: Tile(bg: C.blush, padding: const EdgeInsets.all(28), child: Column(children: [const Doodle('look', w: 170), const SizedBox(height: 18), Text(t('Nothing matches'), style: ts(29, w: 800)), const SizedBox(height: 8), Text(t('Take one filter off and try again.'), textAlign: TextAlign.center), const SizedBox(height: 16), Btn(t('Clear filters'), onTap: () => shopFilter.value = const Filter())]))))
                      else
                        SliverPadding(
                            padding: EdgeInsets.fromLTRB(g, 2, g, store.compare.isEmpty ? 28 : 110),
                            sliver: SliverGrid(gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: n, mainAxisSpacing: gap, crossAxisSpacing: gap, mainAxisExtent: ratioH), delegate: SliverChildBuilderDelegate((_, i) => TyreCard(list[i], key: ValueKey(list[i].sku), i: i, h: ratioH), childCount: list.length))),
                      if (store.recent.isNotEmpty && f.count == 0) SliverPadding(padding: EdgeInsets.fromLTRB(g, 0, g, store.compare.isEmpty ? 30 : 110), sliver: SliverToBoxAdapter(child: _Recent())),
                    ])),
                  ]),
                  if (store.compare.isNotEmpty) Positioned(left: 14, right: 14, bottom: 12, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Spring(from: 1, to: 0, spring: Springs.drop, builder: (_, v, k) => Transform.translate(offset: Offset(0, v * 120), child: k), child: Tile(bg: C.maroon, padding: const EdgeInsets.fromLTRB(12, 9, 9, 9), child: Row(children: [for (final s in store.compare) Padding(padding: const EdgeInsets.only(right: 4), child: TyrePic(tyreBySku(s).img, h: 50, lift: true)), const Spacer(), Btn(store.compare.length < 2 ? t('Pick one more') : t('Compare'), sm: true, kind: Kind.marigold, onTap: store.compare.length < 2 ? null : () => Go.to(context, '/compare')), IcoBtn('x', label: t('Clear'), bg: Colors.transparent, fg: C.butter, onTap: () => store.set((s) => s.compare = []))])))))),
                ])));
      });

  void _filters(BuildContext context) => sheet(context, t('Filter'), (_) => ListenableBuilder(
      listenable: shopFilter,
      builder: (context, _) {
        final f = shopFilter.value;
        Widget sec(String h, List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 8), child: Text(h, style: ts(16, w: 750))), Wrap(spacing: gap, runSpacing: gap, children: c)]);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          sec(t('Made for'), [for (final u in uses) Chip2(t(u), on: f.uses.contains(u), onTap: () { Feel.tick(); shopFilter.value = f.copy(uses: f.uses.contains(u) ? ({...f.uses}..remove(u)) : {...f.uses, u}); })]),
          sec(t('Size'), [for (final s in sizesOf(f.seg ?? carSegment(store.activeCar) ?? Segment.passengerCar)) Chip2(s, on: f.size == s, onTap: () { Feel.tick(); shopFilter.value = f.size == s ? f.copy(noSize: true) : f.copy(size: s); })]),
          sec(t('Sort by'), [for (final (k, n) in [('fit', 'Best match'), ('low', 'Lowest price'), ('high', 'Highest price')]) Chip2(t(n), on: f.sort == k, radio: true, onTap: () { Feel.tick(); shopFilter.value = f.copy(sort: k); })]),
          const SizedBox(height: 14),
          Rows([Row2('box', t('In stock only'), on: f.stock, onTap: () { Feel.tick(); shopFilter.value = f.copy(stock: !f.stock); })]),
          const SizedBox(height: 18),
          Row(children: [Btn(t('Clear'), kind: Kind.soft, onTap: () => shopFilter.value = const Filter()), const SizedBox(width: 8), Expanded(child: Btn(t('Show {n}', {'n': runFilter(f, store.activeCar).length}), full: true, onTap: () => Navigator.pop(context)))]),
        ]);
      }));
}

class _Recent extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        H2(t('You looked at'), size: 27),
        SizedBox(height: 118, child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [for (final s in store.recent.where((s) => tyreOrNull(s) != null)) Padding(padding: const EdgeInsets.only(right: 6), child: SizedBox(width: 216, child: Tile(padding: const EdgeInsets.fromLTRB(10, 10, 12, 10), height: 118, onTap: () => Go.to(context, '/tyre/$s'), label: '${tyreBySku(s).name}, ${tyreBySku(s).size}', child: Row(children: [TyrePic(tyreBySku(s).img, h: 88), const SizedBox(width: 10), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(tyreBySku(s).name), maxLines: 2, style: ts(18, w: 800, h: 1.05)), const SizedBox(height: 3), Text(tyreBySku(s).size, style: ts(14, c: C.mute)), Text(rupee(tyreBySku(s).price), style: ts(17, w: 700))]))]))))])),
      ]);
}

class _Sticky extends SliverPersistentHeaderDelegate {
  final double h;
  final Widget child;
  _Sticky(this.h, this.child);
  @override
  double get maxExtent => h;
  @override
  double get minExtent => h;
  @override
  Widget build(BuildContext c, double o, bool v) => SizedBox.expand(child: child);
  @override
  bool shouldRebuild(_Sticky o) => true;
}

/// Every class of vehicle as a picture. Picking one shows its tyres and tubes.
class SegmentRow extends StatelessWidget {
  final MyCar? car;
  final double padding;
  const SegmentRow({super.key, required this.car, required this.padding});
  @override
  Widget build(BuildContext context) {
    final f = shopFilter.value, on = f.seg ?? (f.byCar(car) ? carSegment(car) : null);
    return SizedBox(height: 108, child: ListView(scrollDirection: Axis.horizontal, padding: EdgeInsets.fromLTRB(padding, 12, padding, 0), children: [
      for (final (i, k) in Segment.values.indexed) Padding(padding: const EdgeInsets.only(right: 6), child: Reveal(from: Offset(60.0 + i * 12, 0), delay: i * 45, child: SizedBox(width: 106, child: Tile(bg: on == k ? C.maroon : C.white, r: 20, padding: const EdgeInsets.fromLTRB(6, 8, 6, 8), height: 96, selected: on == k, radio: true, label: t(segmentNames[k]!),
        onTap: () { Feel.tick(); shopFilter.value = on == k ? f.copy(noSeg: true, noSize: true, mine: false) : f.copy(seg: k, noSize: true, mine: false, uses: {}); },
        child: Column(children: [
          Expanded(child: Spring(to: on == k ? 1 : 0, spring: Springs.pop, builder: (_, v, c) => Transform.translate(offset: Offset(v * 3, 0), child: Transform.scale(scale: 1 + v * .08, child: c)), child: Pic(segmentPics[k]!, w: 94, cache: 300))),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, child: Text(t(segmentNames[k]!), maxLines: 1, style: ts(13.5, w: 750, c: on == k ? C.butter : C.maroon))),
        ]))))),
    ]));
  }
}

/// How a service partner is shown: the words, the area, the number. Never a business name.
class PartnerCard extends StatelessWidget {
  final Partner p;
  final String? note;
  const PartnerCard(this.p, {super.key, this.note});
  @override
  Widget build(BuildContext context) => Tile(bg: C.cream, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Service partner'), style: ts(21, w: 750)), const SizedBox(height: 4), Text('${p.address}\n${t(p.hours)}', style: ts(16))])), const SizedBox(width: 10), const Doodle('receipt', w: 52)]),
        const SizedBox(height: 10),
        ContactRow(p),
        if (note != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(note!, style: ts(15, c: C.mute))),
      ]));
}

/// ------------------------------------------------------------------ One tyre
enum _V { tyre, tread, size, car }

class Product extends StatefulWidget {
  final String sku;
  const Product(this.sku, {super.key});
  @override
  State<Product> createState() => _ProductState();
}

class _ProductState extends State<Product> {
  final sc = Glide();
  final buyKey = GlobalKey();
  _V v = _V.tyre;
  late int q = store.cart.where((l) => l.sku == widget.sku).firstOrNull?.qty ?? (tyreOrNull(widget.sku) == null ? 4 : usualQty(tyreBySku(widget.sku)));
  bool warned = false, spec = false;
  int shake = 0;
  @override
  void initState() {
    super.initState();
    if (tyreOrNull(widget.sku) != null) WidgetsBinding.instance.addPostFrameCallback((_) => store.saw(widget.sku));
  }

  @override
  void dispose() {
    sc.dispose();
    super.dispose();
  }

  /// The vehicle this purchase is for: a saved car's id, [otherVehicle], or null for the one in use.
  late String? forCar = store.cart.where((l) => l.sku == widget.sku).firstOrNull?.car;
  MyCar? get buyingFor => forCar == otherVehicle ? null : store.cars.where((c) => c.id == forCar).firstOrNull ?? store.activeCar;

  void _for(String? id) {
    Feel.bolt();
    setState(() {
      forCar = id;
      warned = false;
    });
    // Already in the cart: move it to the newly chosen vehicle.
    final l = store.cart.where((l) => l.sku == widget.sku).firstOrNull;
    if (l != null) store.setQty(l.sku, l.qty, id ?? store.car);
  }

  /// Client change 19: buying for someone else's vehicle, or a second one, without touching the saved one.
  void _another(Tyre x) {
    // Every saved-vehicle model that is listed with this size.
    final list = [
      for (final v in vehicles)
        for (final (k, ver) in v.variants.indexed)
          if (ver.size == x.size || ver.rear == x.size) (v, k, ver)
    ];
    sheet(context, t('Add the other vehicle'), (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('Your saved vehicle stays as it is. These take {s}.', {'s': x.size}), style: ts(16, c: C.mute)),
          const SizedBox(height: 12),
          if (list.isEmpty) Text(t('No vehicle in our list takes this size.'), style: ts(17, w: 650)),
          for (final (v, k, ver) in list)
            Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(r: 22, padding: const EdgeInsets.fromLTRB(16, 12, 10, 12), label: '${v.name}, ${ver.name}', onTap: () {
              final id = uid('car'), active = store.car;
              store.set((s) {
                s.cars = [...s.cars, MyCar(id: id, vehicle: v.id, variant: k, year: math.min(ver.to, DateTime.now().year), plate: '', km: '')];
                s.car = active ?? id;
              });
              Navigator.pop(c);
              _for(id);
              toast(context, t('{car} is in your garage', {'car': v.model}));
            }, child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.name, style: ts(19, w: 800)), Text('${ver.name}, ${ver.size}', style: ts(15, c: C.mute))])), Car(v, w: 110)]))),
          const SizedBox(height: 6),
          Btn(t('Just buy it, without saving a vehicle'), kind: Kind.soft, full: true, onTap: () {
            Navigator.pop(c);
            _for(otherVehicle);
          }),
        ]));
  }

  void _add(Tyre x) {
    if (fit(x, buyingFor) == Fit.no && !warned) {
      Feel.no();
      setState(() {
        warned = true;
        shake++;
      });
      return;
    }
    final b = buyKey.currentContext?.findRenderObject() as RenderBox?;
    store.setQty(x.sku, q, forCar ?? store.car);
    Feel.play('roll', .3);
    if (b != null && !calm()) _fly(b.localToGlobal(b.size.center(Offset.zero)), x);
    setState(() {});
  }

  /// The tyres leave the button, arc over the page and land in the cart.
  void _fly(Offset from, Tyre x) {
    final z = MediaQuery.sizeOf(context), to = Offset(z.width - (isWide(context) ? gutter(context) + 24 : 38), MediaQuery.paddingOf(context).top + (isWide(context) ? 40 : 32));
    late OverlayEntry e;
    e = OverlayEntry(
        builder: (_) => IgnorePointer(
            child: Stack(children: [
          for (var i = 0; i < math.min(q, 4); i++)
            TweenAnimationBuilder(
                tween: Tween(begin: 0.0, end: 1.0), duration: Duration(milliseconds: 640 + i * 110), curve: Interval(i * .12, 1, curve: Curves.easeInOut),
                onEnd: i == math.min(q, 4) - 1
                    ? () {
                        e.remove();
                        Feel.thud();
                      }
                    : null,
                builder: (_, k, c) {
                  final mid = Offset((from.dx + to.dx) / 2 - 60, math.min(from.dy, to.dy) + 40), p = Offset.lerp(Offset.lerp(from, mid, k), Offset.lerp(mid, to, k), k)!, s = 70 * (1 + math.sin(k * math.pi) * .4 - k * .65);
                  return Positioned(left: p.dx - s / 2, top: p.dy - s / 2, child: Opacity(opacity: k >= 1 ? 0 : 1, child: Transform.rotate(angle: k * 11, child: Pic('tyre-side', w: s, h: s, cache: 240))));
                }),
        ])));
    Overlay.of(context, rootOverlay: true).insert(e);
  }

  @override
  Widget build(BuildContext context) {
    final x = tyreOrNull(widget.sku);
    if (x == null) return Page2(header: Top(''), children: [const SizedBox(height: 60), Center(child: Shout(t('This tyre is no longer sold'), size: 34, align: TextAlign.center)), const SizedBox(height: 20), Btn(t('Go to the shop'), onTap: () => Go.to(context, '/shop'))]);
    return Watch((context, s) {
      final b = x.maker, bg = C.brand(x.brand), ink = C.ink(bg), car = buyingFor, f = fit(x, car), others_ = [for (final c in s.cars) if (c.id != car?.id && fit(x, c) == Fit.fits) c], near = partnerFor(x.seg, s.pin), wide = isWide(context), w = MediaQuery.sizeOf(context).width, inCart = s.cart.where((l) => l.sku == x.sku).firstOrNull?.qty ?? 0;
      final out = x.stock == Stock.out, dayN = deliveryDays(x, s.pin), fee = deliveryFee(q, s.pin), model = car == null ? '' : vehicleById(car.vehicle).model, vc = carSegment(car) == x.seg ? vehicleById(car!.vehicle) : vehicles.firstWhere((v) => v.seg == x.seg);
      final wheeled = !x.isTube && const {Segment.passengerCar, Segment.scv, Segment.lcv}.contains(x.seg), type = x.isTube ? t('Inner tube') : x.tubeless ? t('tubeless') : t('tube type'), cond = switch (x.condition) { Condition.brandNew => t('New'), Condition.retread => t('Retread'), Condition.refurbished => t('Refurbished') };
      final size = wide ? 460.0 : math.min(w * .88, 360.0);
      final Widget spin = x.spin == null
          ? Padding(padding: const EdgeInsets.all(26), child: Spring(from: .7, to: 1, spring: Springs.pop, builder: (_, k, c) => Transform.scale(scale: k, child: c), child: Pic(x.img, w: size, h: size, cache: 900)))
          : TyreSpin(brand: x.spin!, size: size, view: switch (v) { _V.tread => .5, _V.size => 0, _V.tyre => .28, _ => null }, zoom: v == _V.tread ? 2.1 : 1, label: t('{b} {x}, drag to turn', {'b': b.name, 'x': t(x.name)}));
      final hero = ClipRRect(
          borderRadius: wide ? BorderRadius.circular(40) : const BorderRadius.vertical(bottom: Radius.circular(34)),
          child: ColoredBox(
              color: bg,
              child: DefaultTextStyle(
                  style: ts(17, c: ink),
                  child: Stack(children: [
                    Pattern(o: .08, c: ink),
                    Column(children: [
                      SizedBox(height: wide ? 26 : 64),
                      AnimatedBuilder(
                          animation: sc,
                          builder: (_, k) => Transform.translate(offset: Offset(0, wide || !sc.hasClients ? 0 : sc.offset.clamp(0, 400) * .35), child: k),
                          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(b.name, style: ts(20, w: 700, c: ink)), FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(t(x.name), style: ts(wide ? 84 : 64, w: 800, c: ink, h: 1)))]))),
                      SizedBox(
                          height: size,
                          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                            Container(width: size * .86, height: size * .86, decoration: BoxDecoration(shape: BoxShape.circle, color: ink.withValues(alpha: x.brand == 'mrf' ? .2 : .12))),
                            AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                child: v == _V.car
                                    ? SizedBox(key: const ValueKey('car'), width: double.infinity, height: size, child: ClipRect(child: Stack(alignment: Alignment.center, children: [Positioned(left: 0, right: 0, bottom: size * .2, height: 30, child: CustomPaint(painter: RoadPainter(0))), Positioned(bottom: size * .2 + 10, child: CarIn(vc, w: math.min(w * .86, 430))), Positioned(top: size * .12, child: Say(t('{s} on a {car}', {'s': x.size, 'car': vc.model}), size: 25, rot: -4))])))
                                    : KeyedSubtree(key: const ValueKey('tyre'), child: x.spin == 'mrf' ? ColorFiltered(colorFilter: brighter, child: spin) : spin)),
                            if (v == _V.size) ..._marks(x, size),
                            if (v == _V.tyre && !x.isTube) Positioned(left: 14, bottom: -6, child: Say(t('drag me'), size: 24, delay: 1300)),
                          ])),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [for (final (k, n) in [(_V.tyre, x.isTube ? 'Tube' : 'Tyre'), if (!x.isTube) (_V.tread, 'Tread'), if (!x.isTube) (_V.size, 'Size'), (_V.car, 'On a vehicle')]) Chip2(t(n), on: v == k, radio: true, bg: ink.withValues(alpha: .14), fg: ink, onBg: C.dark(bg) ? C.butter : C.maroon, onTap: () { Feel.tick(); setState(() => v = k); })]),
                      const SizedBox(height: 18),
                    ]),
                  ]))));
      final check = Tile(
          bg: f == Fit.fits ? C.mint : f == Fit.no ? C.red : C.cream, padding: const EdgeInsets.all(16),
          child: Row(children: [
            Mark(key: ValueKey(f), kind: f == Fit.fits ? 'yes' : f == Fit.no ? 'x' : 'q', s: 38),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f == Fit.fits ? t('Fits your {car}', {'car': model}) : f == Fit.no ? t('Not for your {car}', {'car': model}) : t('Does it fit your vehicle?'), style: ts(19, w: 750)), Text(f == Fit.fits ? t('Exact match with the size listed for your version') : f == Fit.no ? t('Your {car} needs {s}', {'car': model, 's': carSizeText(car!)}) : t('Tell us your vehicle and we check the exact size'), style: ts(15))])),
            if (f != Fit.fits) Padding(padding: const EdgeInsets.only(left: 8), child: Btn(f == Fit.no ? t('Show my size') : t('Check'), sm: true, kind: f == Fit.no ? Kind.cream : Kind.red, onTap: () { if (f == Fit.no) { shopFilter.value = const Filter(); Go.to(context, '/shop'); } else { Go.to(context, '/add-car'); } })),
          ]));
      // The warning stays; below it, the way out for a second vehicle.
      final fitTile = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        check,
        if (s.activeCar != null && (f != Fit.fits || forCar != null && forCar != s.car))
          Padding(padding: const EdgeInsets.only(top: gap), child: Tile(bg: C.white, r: 22, padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(forCar == otherVehicle ? t('Buying without a saved vehicle. Check the size yourself.') : t('Buying for another vehicle?'), style: ts(17, w: 750)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in others_) Btn(t('It is for my {car}', {'car': vehicleById(c.vehicle).model}), sm: true, kind: Kind.marigold, onTap: () => _for(c.id)),
              if (forCar != null && forCar != s.car) Btn(t('Back to my {car}', {'car': vehicleById(s.activeCar!.vehicle).model}), sm: true, kind: Kind.soft, onTap: () => _for(null))
              else Btn(t('Add it here'), sm: true, kind: Kind.dark, icon: 'plus', onTap: () => _another(x)),
            ]),
          ]))),
      ]);
      Widget way(String n, String h, String p, String v) => MergeSemantics(child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [Container(width: 44, height: 44, alignment: Alignment.center, decoration: const BoxDecoration(shape: BoxShape.circle, color: C.butter), child: Ico(n, s: 22, c: C.maroon)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h, style: ts(17, w: 700)), Text(p, style: ts(15, c: C.mute))])), const SizedBox(width: 8), Text(v, style: ts(17, w: 700))])));
      final cmp = s.compare.contains(x.sku);
      final others = tyres.where((t) => t.size == x.size && t.sku != x.sku && t.type == x.type && t.isNew == x.isNew && t.stock != Stock.out).toList();
      final body = <Widget>[
        Tile(child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(fit: BoxFit.scaleDown, child: Mrp(x, size: 16, c: C.mute)), Price(x.price, size: 44), Text(x.isTube ? t('per tube, GST included') : t('per tyre, GST included'), style: ts(15, c: C.mute))])), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(x.size, style: ts(20, w: 750)), Text('$cond, $type', style: ts(15)), Text(stockText(x), style: ts(15, w: 700, c: x.stock == Stock.inStock ? C.leaf : C.redDeep))])])),
        if (!x.isNew) Tile(bg: C.marigold, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(x.condition == Condition.retread ? t('This is a retread tyre, not a new one') : t('This is a refurbished tyre, not a new one'), style: ts(22, w: 800, h: 1.1)),
          const SizedBox(height: 8),
          Kv(t('Tread left'), '${x.tread!.toStringAsFixed(x.tread! % 1 == 0 ? 0 : 1)} mm'),
          Kv(t('Casing age'), t('{n} months', {'n': x.age!})),
          Kv(t('Checked by'), t('Service partner')),
          Kv(t('Warranty'), t('{n} months', {'n': x.months})),
        ])),
        fitTile,
        Tile(bg: C.blush, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(wheeled ? t('Which wheels?') : t('How many?'), style: ts(29, w: 800)), const SizedBox(height: 12), if (wheeled) WheelPick(qty: q, onQty: (n) => setState(() => q = n)) else HowMany(qty: q, max: maxOf(x.sku), tube: x.isTube, onQty: (n) => setState(() => q = n))])),
        Tile(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Column(children: [
              Row(children: [Expanded(child: Text(t('Getting it'), style: ts(29, w: 800))), Tap(onTap: () => pinSheet(context), label: t('Change delivery area, now {pin}', {'pin': s.pin}), child: SizedBox(height: 48, child: Row(children: [const Ico('pin', s: 18, c: C.redDeep), const SizedBox(width: 4), Text(s.pin, style: ts(16, w: 700, c: C.redDeep))])))]),
              way('spanner', t('Delivery at the service partner'), x.stock == Stock.out ? t('Not available now') : x.stock == Stock.confirm ? t('After the service partner confirms stock') : t('Today, from 30 minutes after you pay'), x.isTube ? t('Free') : s.firstUsed ? t('from {p}', {'p': rupee(Config.fitting[x.seg.index] * q)}) : t('Free')),
              if (pickupFor(x.seg)) way('key', t('Pickup and drop'), canPickup(s.pin) ? t('Driver comes to {a}', {'a': t(zones[s.pin]!.area).split(',').first}) : t('Only within {n} km of a service partner', {'n': Config.pickupMaxKm}), canPickup(s.pin) ? rupee(Config.pickupFee) : '—'),
              way('box', t('Delivered, not fitted'), dayN != null && fee != null ? t('By {d}', {'d': dayMonth(DateTime.now().add(Duration(days: dayN)))}) : t('Not possible for this PIN or stock'), fee != null ? rupee(fee) : '—'),
            ])),
        PartnerCard(near, note: x.isNew && !x.isTube ? t('The invoice and a {n} year maker’s warranty come with every tyre.', {'n': x.warranty}) : t('The invoice and a {n} month warranty come with it.', {'n': x.months})),
        Tile(
            padding: EdgeInsets.zero,
            child: Column(children: [
              Tap(expanded: spec, onTap: () { Feel.tick(); setState(() => spec = !spec); }, label: t('All the details'), child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [Expanded(child: Text(t('All the details'), style: ts(29, w: 800))), AnimatedRotation(turns: spec ? .5 : 0, duration: const Duration(milliseconds: 260), child: const Ico('down'))]))),
              AnimatedSize(duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: !spec ? const SizedBox(width: double.infinity) : Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), child: Column(children: [for (final (k, v) in [(t('Tread'), t(x.pattern)), (t('For'), t(segmentNames[x.seg]!)), if (!x.isTube) (t('Made for'), t(x.use)), if (!x.isTube) (t('Can carry'), t('{n} kg on each tyre', {'n': x.kg})), if (!x.isTube) (t('Top speed'), t('{n} km/h', {'n': x.kmh})), if (!x.isTube) (t('Load and speed code'), x.load + x.speed), if (x.isNew) (t('Made in'), t('Week {w}, {y}', {'w': 44, 'y': 2026})), (t('Type'), type), (t('Change or return'), t('Free within 7 days'))]) Kv(k, v)]))),
            ])),
        Tile(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('No reviews yet'), style: ts(21, w: 750)), const SizedBox(height: 5), Text(t('Only people who bought this tyre here can review it.'), style: ts(15))])),
        Row(children: [
          Expanded(child: Btn(cmp ? t('Remove from compare') : t('Compare with another'), kind: Kind.soft, icon: 'compare', onTap: () {
            Feel.tick();
            if (cmp) {
              s.set((s) => s.compare = [...s.compare]..remove(x.sku));
            } else if (s.compare.length >= 3) {
              toast(context, t('You can compare three tyres at once'));
            } else {
              s.set((s) => s.compare = [...s.compare, x.sku]);
              toast(context, s.compare.length > 1 ? t('Ready to compare') : t('Added. Pick one more to compare.'), s.compare.length > 1 ? t('Compare') : null, () => Go.to(context, '/compare'));
            }
          })),
          const SizedBox(width: 6),
          Tap(onTap: () => SharePlus.instance.share(ShareParams(text: '${b.name} ${t(x.name)} ${x.size}, ${rupee(x.price)} (Tyre It)')), label: t('Share'), child: Container(width: 60, height: 56, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0x174B0D16), borderRadius: BorderRadius.circular(20)), child: const Ico('share', c: C.maroon))),
        ]),
        if (others.isNotEmpty) H2(t('Same size, other makers'), size: 29, padding: const EdgeInsets.fromLTRB(4, 26, 4, 12)),
        if (others.isNotEmpty) SizedBox(height: 286, child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [for (var i = 0; i < others.length; i++) Padding(padding: const EdgeInsets.only(right: 6), child: SizedBox(width: 178, child: TyreCard(others[i], i: i, enter: false)))])),
      ];
      final notified = s.notify.contains(x.sku);
      final bar = Column(mainAxisSize: MainAxisSize.min, children: [
        if (warned && f == Fit.no && inCart != q) Padding(padding: const EdgeInsets.only(bottom: 8), child: Semantics(liveRegion: true, child: Tile(bg: C.red, r: 16, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Text(t('This will not fit your {car}. Buy it only for another car.', {'car': model}), style: ts(15, w: 700))))),
        Row(children: [
          SizedBox(width: 118, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Price(x.price * q, size: 27), Text(x.isTube ? t('{n} tubes', {'n': q}) : nTyres(q), style: ts(14, c: C.mute))])),
          const SizedBox(width: 8),
          Expanded(
              child: KeyedSubtree(
                  key: buyKey,
                  child: out
                      ? Btn(notified ? t('We will tell you') : t('Tell me when it is back'), full: true, kind: notified ? Kind.soft : Kind.dark, icon: 'bell', onTap: () { Feel.pop(); if (online && !notified) Remote.stockAlert(x.sku); s.set((s) => s.notify = notified ? ([...s.notify]..remove(x.sku)) : [...s.notify, x.sku]); })
                      : inCart == q
                          ? Btn(t('Go to cart'), full: true, kind: Kind.dark, onTap: () => Go.to(context, '/cart'))
                          : Btn(f == Fit.no && warned ? t('Add it anyway') : inCart > 0 ? t('Update to {n}', {'n': q}) : t('Add to cart'), full: true, onTap: () => _add(x)))),
        ]),
      ]);
      final wish = s.wish.contains(x.sku);
      final acts = [IcoBtn(wish ? 'heartf' : 'heart', label: wish ? t('Remove from saved') : t('Save this tyre'), fg: wide ? C.maroon : ink, bg: (wide ? C.maroon : ink).withValues(alpha: .13), onTap: () { Feel.pop(); s.toggleWish(x.sku); }), if (!wide) ...[const SizedBox(width: 6), CartBtn(bg: ink.withValues(alpha: .13), fg: ink)]];
      if (wide) return Page2(header: Top('', actions: acts), side: hero, bar: Align(alignment: Alignment.centerRight, child: SizedBox(width: 560, child: bar)), children: [for (final c in body) Padding(padding: const EdgeInsets.only(bottom: gap), child: c)]);
      return Scaffold(
          body: DefaultTextStyle(
              style: ts(17, c: C.maroon),
              child: Column(children: [
                Expanded(
                    child: Stack(children: [
                  ListView(controller: sc, padding: EdgeInsets.zero, children: [
                    ColoredBox(color: C.butter, child: Column(children: [ClipRRect(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)), child: ColoredBox(color: bg, child: Padding(padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top), child: hero)))])),
                    Padding(padding: const EdgeInsets.fromLTRB(pad, 6, pad, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (var i = 0; i < body.length; i++) Padding(padding: const EdgeInsets.only(bottom: gap), child: i > 1 ? Reveal(child: body[i]) : body[i])])),
                  ]),
                  AnimatedBuilder(
                      animation: sc,
                      builder: (_, _) {
                        final o = sc.hasClients ? seg(sc.offset, 40, 150) : 0.0, col = Color.lerp(ink, C.maroon, o)!;
                        return Container(color: C.butter.withValues(alpha: o), padding: EdgeInsets.fromLTRB(pad, MediaQuery.paddingOf(context).top + 7, pad, 7), child: Row(children: [IcoBtn('back', label: t('Go back'), fg: col, bg: col.withValues(alpha: .13), onTap: () => Go.back(context)), const SizedBox(width: 12), Expanded(child: Opacity(opacity: o, child: Text(t(x.name), maxLines: 1, style: ts(20, w: 750)))), IcoBtn(wish ? 'heartf' : 'heart', label: wish ? t('Remove from saved') : t('Save this tyre'), fg: col, bg: col.withValues(alpha: .13), onTap: () { Feel.pop(); s.toggleWish(x.sku); }), const SizedBox(width: 6), CartBtn(bg: col.withValues(alpha: .13), fg: col)]));
                      }),
                ])),
                Container(color: C.butter, padding: EdgeInsets.fromLTRB(pad, 10, pad, 12 + MediaQuery.paddingOf(context).bottom), child: TweenAnimationBuilder(key: ValueKey(shake), tween: Tween(begin: shake == 0 ? 0.0 : 1.0, end: 0.0), duration: const Duration(milliseconds: 380), builder: (_, k, c) => Transform.translate(offset: Offset(math.sin(k * 18) * 9 * k, 0), child: c), child: bar)),
              ])));
    });
  }

  List<Widget> _marks(Tyre x, double s) {
    final m = sizeMath(x.size), z = measure(x.size)!;
    Widget tag(Alignment a, String big, String small, int d) => Align(alignment: a, child: Spring(from: 0, to: 1, spring: Springs.pop, delay: Duration(milliseconds: d), builder: (_, v, k) => Transform.scale(scale: v, child: k), child: IgnorePointer(child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(14)), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(big, style: ts(21, w: 800, c: C.maroon)), Text(small, style: ts(14, c: C.maroon))])))));
    return [tag(Alignment.center, z.rim % 1 == 0 ? 'R${z.rim.round()}' : 'R${z.rim}', t('rim, inches'), 200), tag(const Alignment(-.86, -.86), '${m.side.round()} mm', t('side height'), 320), tag(const Alignment(.86, .9), '${z.w.round()} mm', t('tread width'), 440), tag(const Alignment(.86, -.86), '${m.dia.round()} mm', t('full height'), 560)];
  }
}

/// Plain plus and minus, for bikes, trucks, tractors and tubes.
class HowMany extends StatelessWidget {
  final int qty, max;
  final bool tube;
  final ValueChanged<int> onQty;
  const HowMany({super.key, required this.qty, required this.max, required this.onQty, this.tube = false});
  @override
  Widget build(BuildContext context) => Row(children: [
        IcoBtn('minus', label: t('One less'), bg: C.white, onTap: qty <= 1 ? null : () { Feel.tick(); onQty(qty - 1); }),
        SizedBox(width: 76, child: Semantics(liveRegion: true, child: Center(child: Num(qty, pre: '', style: ts(40, w: 800))))),
        IcoBtn('plus', label: t('One more'), bg: C.white, onTap: qty >= max ? null : () { Feel.bolt(); onQty(qty + 1); }),
        const SizedBox(width: 12),
        Expanded(child: Text(tube ? t('{n} tubes', {'n': qty}) : nTyres(qty), style: ts(17, w: 750))),
      ]);
}

/// Tap the wheels that need a tyre. Rubber drops into the empty places.
class WheelPick extends StatefulWidget {
  final int qty;
  final ValueChanged<int> onQty;
  const WheelPick({super.key, required this.qty, required this.onQty});
  @override
  State<WheelPick> createState() => _WheelPickState();
}

class _WheelPickState extends State<WheelPick> {
  late Set<int> on = {for (var i = 0; i < math.min(4, widget.qty); i++) i};
  bool get spare => widget.qty > on.length;
  @override
  void didUpdateWidget(WheelPick o) {
    super.didUpdateWidget(o);
    if (math.min(4, widget.qty) != on.length && widget.qty != on.length + 1) on = {for (var i = 0; i < math.min(4, widget.qty); i++) i};
  }

  void _set(Set<int> s, bool sp) {
    if (s.isEmpty) return Feel.no();
    s.length >= on.length ? Feel.bolt() : Feel.tick();
    setState(() => on = s);
    widget.onQty(s.length + (sp && s.length == 4 ? 1 : 0));
  }

  @override
  Widget build(BuildContext context) {
    final names = [t('Front left'), t('Front right'), t('Rear left'), t('Rear right')];
    bool same(Set<int> a) => !spare && a.length == on.length && a.containsAll(on);
    final tight = MediaQuery.sizeOf(context).width < 350;
    return Row(children: [
      SizedBox(
          width: tight ? 112 : 164,
          child: FittedBox(child: SizedBox(width: 164, height: 226, child: Stack(children: [
            for (var i = 0; i < 4; i++)
              Positioned(
                  left: i.isOdd ? 100 : 0, top: i < 2 ? 18 : 132,
                  child: Tap(
                      onTap: () => _set(on.contains(i) ? ({...on}..remove(i)) : {...on, i}, spare), label: names[i], checked: on.contains(i),
                      child: SizedBox(width: 64, height: 80, child: Center(child: Stack(alignment: Alignment.center, children: [CustomPaint(size: const Size(26, 58), painter: _Slot()), Spring(to: on.contains(i) ? 0 : 1, from: 1, delay: Duration(milliseconds: i * 60), spring: Springs.drop, builder: (_, v, _) => Opacity(opacity: (1 - v).clamp(0, 1), child: Transform.translate(offset: Offset(v * (i.isOdd ? 70 : -70), 0), child: Transform.rotate(angle: v * (i.isOdd ? .7 : -.7), child: const CustomPaint(size: Size(30, 60), painter: _TopTyre())))))]))))),
            Positioned(left: 24, top: 0, child: IgnorePointer(child: Spring(key: ValueKey(widget.qty), from: -6, to: 0, spring: Springs.pop, builder: (_, v, k) => Transform.translate(offset: Offset(0, v), child: k), child: const Pic('car-top', w: 116, h: 226)))),
          ])))),
      const SizedBox(width: 12),
      Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (p, n) in [({0, 1, 2, 3}, 'All four'), ({0, 1}, 'Front pair'), ({2, 3}, 'Rear pair')]) Padding(padding: const EdgeInsets.only(bottom: 6), child: Chip2(t(n), on: same(p), bg: const Color(0x124B0D16), onTap: () => _set(p, false))),
        Chip2(t('+ spare'), on: spare, bg: const Color(0x124B0D16), onTap: () => _set({0, 1, 2, 3}, !spare)),
        const SizedBox(height: 8),
        Semantics(liveRegion: true, child: Text(nTyres(widget.qty), style: ts(17, w: 750))),
      ])),
    ]);
  }
}

class _Slot extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(8)));
    for (final m in p.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        c.drawPath(m.extractPath(d, d + 5), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = const Color(0x804B0D16));
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class _TopTyre extends CustomPainter {
  const _TopTyre();
  @override
  void paint(Canvas c, Size s) {
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(8)));
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF15110F));
    for (var y = 1.0; y < s.height; y += 7) {
      c.drawRect(Rect.fromLTWH(3, y, s.width - 6, 3), Paint()..color = const Color(0xFF463D39));
    }
    for (final x in [.34, .62]) {
      c.drawRect(Rect.fromLTWH(s.width * x, 0, 2, s.height), Paint()..color = const Color(0xFF0B0908));
    }
    c.drawRect(Offset.zero & s, Paint()..shader = const LinearGradient(colors: [Color(0xCC000000), Color(0x00000000), Color(0x00000000), Color(0xCC000000)], stops: [0, .25, .75, 1]).createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(_) => false;
}

/// ------------------------------------------------------------------ Compare, up to three, turning together
class Compare extends StatefulWidget {
  const Compare({super.key});
  @override
  State<Compare> createState() => _CompareState();
}

class _CompareState extends State<Compare> {
  double turn = .28;
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final l = [for (final k in s.compare) ?tyreOrNull(k)], car = s.activeCar;
        if (l.length < 2) return Page2(bg: C.blush, header: Top(t('Compare')), children: [const SizedBox(height: 40), const Center(child: Doodle('look', w: 190)), const SizedBox(height: 22), Shout(t('Pick two tyres to compare'), size: 38, align: TextAlign.center), const SizedBox(height: 20), Center(child: Btn(t('Go to the shop'), onTap: () => Go.to(context, '/shop')))]);
        final low = l.map((x) => x.price).reduce(math.min), far = l.map((x) => x.warranty).reduce(math.max), same = l.every((x) => x.warranty == far);
        Widget row(String h, String Function(Tyre) f, [bool Function(Tyre)? best]) => Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(padding: const EdgeInsets.fromLTRB(14, 12, 14, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h, style: ts(15, c: C.mute, w: 600)), const SizedBox(height: 6), Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final x in l) Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [if (best?.call(x) ?? false) const Padding(padding: EdgeInsets.only(right: 5, top: 1), child: Mark(s: 20)), Flexible(child: Text(f(x), style: ts(17, w: 750, h: 1.15)))]))])])));
        return Page2(maxWidth: 900, header: Top(t('Compare')), children: [
          GestureDetector(
              onHorizontalDragUpdate: (d) => setState(() => turn += d.primaryDelta! / 260),
              child: Row(children: [
                for (var i = 0; i < l.length; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(
                      child: Reveal(
                          from: const Offset(0, 90), delay: i * 90,
                          child: Tile(
                              bg: C.card(l[i].brand), height: 268, padding: EdgeInsets.zero, onTap: () => Go.to(context, '/tyre/${l[i].sku}'), label: '${l[i].maker.name} ${l[i].name}',
                              child: Stack(children: [
                                Positioned(left: 0, right: 0, bottom: 12, child: LayoutBuilder(builder: (_, b) { final z = math.min(b.maxWidth * 1.02, 190.0); return Center(child: l[i].spin == null ? Pic(l[i].img, w: z, h: z) : SeqView(Seq(l[i].spin!, spinFrames, width: 480, reach: 4), at: spinFrame(turn), w: z, h: z)); })),
                                Positioned(left: 13, top: 13, right: 38, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l[i].maker.name, maxLines: 1, style: ts(15, w: 700)), Text(t(l[i].name), style: ts(20, w: 800, h: 1.05))])),
                                Positioned(right: 0, top: 0, child: IcoBtn('x', label: t('Remove {x}', {'x': t(l[i].name)}), bg: Colors.transparent, fg: C.ink(C.card(l[i].brand)), onTap: () => s.set((s) => s.compare = [...s.compare]..remove(l[i].sku)))),
                              ])))),
                ]
              ])),
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Center(child: Say(t('drag to turn them together'), size: 21, rot: -2, delay: 900))),
          if (l.map((x) => x.size).toSet().length > 1) Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: C.red, padding: const EdgeInsets.all(16), child: Text(t('Different sizes. They do not fit the same vehicle.'), style: ts(17, w: 750)))),
          row(t('Price for one'), (x) => rupee(x.price), (x) => x.price == low),
          row(t('M.R.P.'), (x) => !x.isNew ? '—' : x.off == 0 ? rupee(x.mrp) : '${rupee(x.mrp)} · ${t('{n}% off', {'n': x.off})}'),
          row(t('Size'), (x) => x.size),
          if (car != null) row(t('Your {car}', {'car': vehicleById(car.vehicle).model}), (x) => fit(x, car) == Fit.fits ? t('Fits') : t('Does not fit'), (x) => fit(x, car) == Fit.fits),
          row(t('Made for'), (x) => t(x.use)),
          row(t('Tread'), (x) => t(x.pattern)),
          row(t('Warranty'), (x) => x.isNew && !x.isTube ? t('{n} years', {'n': x.warranty}) : t('{n} months', {'n': x.months}), (x) => !same && x.warranty == far),
          row(t('Can carry'), (x) => x.isTube ? '—' : '${x.kg} kg'),
          row(t('Top speed'), (x) => x.isTube ? '—' : '${x.kmh} km/h'),
          row(t('Condition'), (x) => switch (x.condition) { Condition.brandNew => t('New'), Condition.retread => t('Retread'), Condition.refurbished => t('Refurbished') }),
          row(t('Stock'), stockText),
          Row(children: [for (var i = 0; i < l.length; i++) ...[if (i > 0) const SizedBox(width: gap), Expanded(child: Btn(t('Choose'), sm: true, onTap: () => Go.to(context, '/tyre/${l[i].sku}')))]]),
        ]);
      });
}

class Saved extends StatelessWidget {
  const Saved({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final l = [for (final k in s.wish) ?tyreOrNull(k)];
        return Page2(maxWidth: 1000, header: Top(t('Saved tyres')), children: [if (l.isEmpty) Tile(bg: C.blush, padding: const EdgeInsets.all(28), child: Column(children: [const Doodle('sleep', w: 180), const SizedBox(height: 18), Text(t('Nothing saved yet'), style: ts(29, w: 800)), const SizedBox(height: 8), Text(t('Tap the heart on a tyre to keep it here.'), textAlign: TextAlign.center), const SizedBox(height: 16), Btn(t('Go to the shop'), onTap: () => Go.to(context, '/shop'))])) else Cols(isWide(context) ? 4 : 2, [for (var i = 0; i < l.length; i++) TyreCard(l[i], key: ValueKey(l[i].sku), i: i)])]);
      });
}
