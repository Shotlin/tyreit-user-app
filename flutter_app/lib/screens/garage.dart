import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/live.dart';
import '../data/config.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';
import '../ui/wear.dart';
import 'shop.dart';

const _tint = {'swift': C.marigold, 'baleno': C.cream, 'wagonr': C.mint, 'creta': C.red, 'nexon': C.blush};
const _segTint = [C.mint, C.marigold, C.cream, C.blush, C.mint, C.red, C.marigold, C.cream];
Color tintOf(Vehicle v) => _tint[v.id] ?? _segTint[v.seg.index];

/// "New this year", "1 year old", "9 years old" (client change 11).
String ageText(int year) {
  final n = DateTime.now().year - year;
  return n <= 0 ? t('New this year') : n == 1 ? t('1 year old') : t('{n} years old', {'n': n});
}

/// A real plate: white, blue band, letters punched in one by one as they are typed.
class Plate extends StatelessWidget {
  final String text;
  final double h;
  const Plate(this.text, {super.key, this.h = 38});
  @override
  Widget build(BuildContext context) {
    final m = RegExp(r'^([A-Z]{0,2})(\d{0,2})([A-Z]{0,3})(\d{0,4})$').firstMatch(text), s = m == null ? text : [for (var i = 1; i < 5; i++) m.group(i)!].where((x) => x.isNotEmpty).join(' ');
    return Container(
        height: h, padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(h * .2), border: Border.all(color: C.rubber, width: 2)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: h * .5, alignment: Alignment.bottomCenter, padding: const EdgeInsets.only(bottom: 3), decoration: BoxDecoration(color: const Color(0xFF1B3F8B), borderRadius: BorderRadius.circular(h * .1)), child: Text('IND', style: ts(h * .2, w: 800, c: C.white, h: 1))),
          SizedBox(width: h * .22),
          for (var i = 0; i < s.length; i++) Spring(key: ValueKey('$i${s[i]}'), from: 1.7, to: 1, spring: Springs.pop, builder: (_, v, k) => Transform.scale(scale: v, child: k), child: Text(s[i], style: ts(h * .58, w: 800, c: C.rubber, h: 1.05, tab: true))),
          SizedBox(width: h * .22),
        ]));
  }
}

/// ------------------------------------------------------------------ Pick a car
class AddCar extends StatefulWidget {
  final String? start;
  const AddCar({super.key, this.start});

  /// The vehicle classes that have models to pick.
  static final segments = [for (final s in Segment.values) if (vehicles.any((v) => v.seg == s)) s];
  @override
  State<AddCar> createState() => _AddCarState();
}

class _AddCarState extends State<AddCar> {
  late Segment seg = vehicles.where((v) => v.id == widget.start).firstOrNull?.seg ?? carSegment(store.activeCar) ?? Segment.passengerCar;
  late List<Vehicle> list = vehicles.where((v) => v.seg == seg).toList();
  late int i = math.max(0, list.indexWhere((v) => v.id == widget.start));
  late var pc = PageController(initialPage: i);
  int? vr;
  int year = 2022;
  final plate = TextEditingController(), km = TextEditingController();
  @override
  void initState() {
    super.initState();
    _one();
  }

  void _one() {
    year = year.clamp(list[i].from, list[i].to);
    final on = list[i].versionsIn(year);
    vr = on.length == 1 ? on.first.$1 : null;
  }

  void _year(int y) => setState(() {
        year = y;
        final on = list[i].versionsIn(y);
        if (on.length == 1) {
          vr = on.first.$1;
        } else if (!on.any((x) => x.$1 == vr)) {
          vr = null;
        }
      });

  void _class(Segment s) {
    if (s == seg) return;
    Feel.tick();
    final old = pc;
    setState(() {
      seg = s;
      list = vehicles.where((v) => v.seg == s).toList();
      i = 0;
      pc = PageController();
      _one();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void dispose() {
    pc.dispose();
    plate.dispose();
    km.dispose();
    super.dispose();
  }

  void _save() {
    final v = list[i], id = uid('car');
    Feel.bolt();
    store.set((s) {
      s.cars = [...s.cars, MyCar(id: id, vehicle: v.id, variant: vr!, year: year, plate: plate.text, km: km.text)];
      s.car = id;
    });
    shopFilter.value = const Filter();
    toast(context, t('{car} is in your garage', {'car': v.model}));
    Go.back(context);
  }

  @override
  Widget build(BuildContext context) {
    final v = list[i], bg = tintOf(v), ink = C.ink(bg), wide = isWide(context), bad = plate.text.isNotEmpty && !RegExp(r'^[A-Z]{2}\d{1,2}[A-Z]{0,3}\d{4}$').hasMatch(plate.text);
    double at(double w) => pc.hasClients && pc.position.haveDimensions ? pc.page! : i.toDouble();
    final show = AnimatedContainer(
        duration: const Duration(milliseconds: 420), height: wide ? 500 : 366, clipBehavior: Clip.antiAlias, margin: EdgeInsets.only(bottom: wide ? 0 : 18), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(34)),
        child: LayoutBuilder(
            builder: (_, b) => Stack(children: [
                  Pattern(o: .08, c: ink),
                  // The street moves with the swipe
                  Positioned(left: 0, right: 0, bottom: 90, height: 104, child: AnimatedBuilder(animation: pc, builder: (_, _) => Opacity(opacity: .55, child: Strip('strip-city', h: 104, x: at(0) * b.maxWidth * .4 + 120)))),
                  Positioned(left: 0, right: 0, bottom: 64, height: 32, child: AnimatedBuilder(animation: pc, builder: (_, _) => CustomPaint(painter: RoadPainter(at(0) * b.maxWidth)))),
                  PageView.builder(
                      key: ValueKey(seg), controller: pc, itemCount: list.length, onPageChanged: (n) { Feel.tick(); setState(() { i = n; _one(); }); },
                      itemBuilder: (_, n) => AnimatedBuilder(
                          animation: pc,
                          builder: (_, _) {
                            final d = at(0) - n, z = list[math.min(n, list.length - 1)], w = carW(z, b.maxWidth * (wide ? .84 : .8)), ic = C.ink(tintOf(z));
                            return Stack(children: [
                              Positioned(left: 20 + d * 190, top: 16, child: Opacity(opacity: (1 - d.abs() * 1.6).clamp(0, 1), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(z.make, style: ts(22, w: 650, c: ic)), SizedBox(width: b.maxWidth - 40, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(z.model, maxLines: 1, style: ts(wide ? 100 : 62, w: 800, c: ic, h: .95))))]))),
                              Positioned(left: (b.maxWidth - w) / 2, bottom: 80, child: Transform.rotate(angle: d.clamp(-1, 1) * .03, alignment: const Alignment(-.6, 1), child: Car(z, w: w, roll: -d * b.maxWidth))),
                            ]);
                          })),
                  if (plate.text.isNotEmpty) Positioned(right: 18, top: 20, child: Transform.rotate(angle: .04, child: Plate(plate.text))),
                  Positioned(left: 0, right: 0, bottom: 0, height: 66, child: ColoredBox(color: C.maroon, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), children: [for (var k = 0; k < list.length; k++) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(list[k].model, on: k == i, onBg: C.butter, bg: const Color(0x26FFFFFF), fg: C.butter, onTap: () => pc.animateToPage(k, duration: Duration(milliseconds: calm() ? 1 : 520), curve: Curves.easeInOutCubic)))]))),
                ])));
    return Page2(
        header: Top(t('Pick my vehicle')), side: show,
        bar: Align(alignment: Alignment.centerRight, child: SizedBox(width: wide ? 560 : double.infinity, child: Btn(vr == null ? t('Choose the version') : t('This is my {car}', {'car': v.model}), full: true, onTap: vr == null || bad ? null : _save))),
        children: [
          SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [for (final s in AddCar.segments) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(t(segmentNames[s]!), on: s == seg, radio: true, onTap: () => _class(s)))])),
          Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 7), child: Text(t('Year'), style: ts(15, w: 700))),
          Container(height: 58, padding: const EdgeInsets.symmetric(horizontal: 5), decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(20)), child: Row(children: [IcoBtn('minus', label: t('Older'), onTap: year <= v.from ? null : () { Feel.tick(); _year(year - 1); }), Expanded(child: Center(child: Num(year, pre: '', style: ts(26, w: 800)))), IcoBtn('plus', label: t('Newer'), onTap: year >= v.to ? null : () { Feel.tick(); _year(year + 1); })])),
          Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 11), child: Text(t('Which version?'), style: ts(22, w: 800))),
          for (final (k, x) in v.versionsIn(year)) Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(key: ValueKey('${v.id}$k'), bg: vr == k ? C.maroon : C.white, r: 22, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14), selected: vr == k, radio: true, label: '${x.name}, ${x.size}', onTap: () { Feel.tick(); setState(() => vr = k); }, child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.name, style: ts(19, w: 750, c: vr == k ? C.butter : null)), Text(x.size, style: ts(16, c: vr == k ? C.butter : null))])), if (vr == k) const Mark()]))),
          Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 12), child: Text(t('Not sure? It is written on your registration card and on the tyre itself.'), style: ts(15, c: C.mute))),
          CarFacts(v, vr),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Field(t('Number plate'), plate, hint: 'UP93AB1234', max: 11, error: bad ? t('That plate does not look right, like UP93AB1234.') : null, onChanged: (s) { final u = s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), ''); if (u != s) plate.value = TextEditingValue(text: u, selection: TextSelection.collapsed(offset: u.length)); setState(() {}); })),
            const SizedBox(width: gap),
            Expanded(child: Field(t('Kilometres'), km, hint: '42000', digits: true, max: 6)),
          ]),
          Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 0), child: Text(t('Both are optional.'), style: ts(15, c: C.mute))),
        ]);
  }
}

/// What we know about this car, drawn: its tyre with every number explained, and what we have for it today.
class CarFacts extends StatelessWidget {
  final Vehicle v;
  final int? variant;
  const CarFacts(this.v, this.variant, {super.key});
  @override
  Widget build(BuildContext context) {
    final ver = v.variants[variant ?? v.versionsIn(v.to).first.$1], size = ver.size, m = sizeMath(size), z = measure(size)!, parts = sizeParts(size), p = [parts.w, parts.side.isEmpty ? '' : parts.side.substring(1), parts.rim], fits = tyres.where((x) => x.isNew && !x.isTube && x.stock != Stock.out && x.seg == v.seg && (x.size == ver.size || x.size == ver.rear)).toList()..sort((a, b) => a.price - b.price), turns = (1e6 / (math.pi * m.dia)).round();
    Widget fact(String big, String small, Color bg) => Tile(bg: bg, r: 22, height: 96, padding: const EdgeInsets.fromLTRB(14, 12, 10, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(child: Text(big, maxLines: 1, style: ts(25, w: 800))), const SizedBox(height: 3), Text(small, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(14.5, w: 600, h: 1.15))]));
    return AnimatedSwitcher(
        duration: Duration(milliseconds: calm() ? 0 : 380), transitionBuilder: (k, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.12, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: k)),
        child: Column(key: ValueKey('$size${v.id}'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 11), child: Text(t('About your {car}', {'car': v.model}), style: ts(22, w: 800))),
          Tile(
              bg: C.red, height: 218, padding: EdgeInsets.zero, pattern: .06,
              child: WithArt([v.img, 'tyre-side'], builder: (_, im) => Live(builder: (_, k) => CustomPaint(painter: _Sheet(k, v, im, m, p, [t('{n} mm wide', {'n': z.w.round()}), p[1].isEmpty ? t('side is about {n} mm', {'n': z.side.round()}) : t('side is {n}% of that', {'n': p[1]}), t('{n} inch rim', {'n': z.rim % 1 == 0 ? z.rim.round() : z.rim})]))))),
          if (ver.rear != null) Padding(padding: const EdgeInsets.only(top: gap), child: Tile(bg: C.marigold, r: 22, padding: const EdgeInsets.all(14), child: Text(t('Front wheels take {a}. Rear wheels take {b}.', {'a': ver.size, 'b': ver.rear!}), style: ts(17, w: 750)))),
          const SizedBox(height: gap),
          Cols(2, [
            fact('${m.dia.round()} mm', t('Height of the whole tyre'), C.white),
            fact('$turns', t('Turns in one kilometre'), C.white),
            fact(t(v.type), t('Model years {a} to {b}', {'a': v.from, 'b': v.to}), C.cream),
            fact(fits.isEmpty ? t('None now') : t('{n} tyres fit', {'n': fits.length}), fits.isEmpty ? t('We tell you when one arrives') : t('From {p} a tyre', {'p': rupee(fits.first.price)}), C.mint),
          ]),
        ]));
  }
}

class _Sheet extends CustomPainter {
  final ValueListenable<double> k;
  final Vehicle v;
  final List<ui.Image> im;
  final ({double dia, double side, double round}) m;
  final List<String> p, say;
  _Sheet(this.k, this.v, this.im, this.m, this.p, this.say) : super(repaint: k);
  @override
  void paint(Canvas c, Size z) {
    final s = calm() ? 1.0 : k.value, q = s % 7.2, on = (q / 2.4).floor().clamp(0, 2), f = (q / 2.4) % 1, show = ease(seg(f, 0, .2)) * (1 - ease(seg(f, .92, 1)));
    final r = z.height * .4, o = Offset(z.width - r - 22, z.height * .5), rim = r * (1 - m.side * 2 / m.dia);
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(s * .5);
    drawPic(c, im[1], Rect.fromCircle(center: Offset.zero, radius: r));
    c.restore();
    // The rim of this very car, as large as its size says
    final h = CarPainter.hub(v, 1, const Size(1, 1)), wr = v.wheels[1].$3 * .76, cw = rim / wr, ch = cw / v.ar;
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(s * .5);
    c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: rim)));
    drawPic(c, im[0], Rect.fromLTWH(-h.dx * cw, -h.dy * ch, cw, ch));
    c.restore();
    final pen = Paint()
      ..color = C.marigold
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (on == 0) {
      final w = r * 2 * ((double.tryParse(p[0]) ?? 8) < 30 ? (double.tryParse(p[0]) ?? 8) * 25.4 : double.parse(p[0])) / m.dia, b = Rect.fromCenter(center: o, width: w * show.clamp(.02, 1), height: r * 2);
      c.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(12)), Paint()..color = C.rubber);
      c.save();
      c.clipRect(b);
      for (var y = -r - 20 + s * 40 % 16; y < r; y += 16) {
        for (final d in const [-1, 1]) {
          c.drawLine(o + Offset(d * w * .08, y + 9), o + Offset(d * w * .42, y), Paint()..color = const Color(0xFF55504C)..strokeWidth = 4..strokeCap = StrokeCap.round);
        }
      }
      c.restore();
      c.drawLine(o - Offset(b.width / 2, 0), o + Offset(b.width / 2, 0), pen);
      for (final d in const [-1, 1]) {
        c.drawLine(o + Offset(d * b.width / 2, -9), o + Offset(d * b.width / 2, 9), pen);
      }
    } else if (on == 1) {
      c.drawCircle(o, (r + rim) / 2, Paint()..style = PaintingStyle.stroke..strokeWidth = r - rim..color = C.marigold.withValues(alpha: .4 * show));
      c.drawLine(o + Offset(0, -r), o + Offset(0, -rim), pen);
      c.drawLine(o + Offset(-9, -r), o + Offset(9, -r), pen);
      c.drawLine(o + Offset(-9, -rim), o + Offset(9, -rim), pen);
    } else {
      c.drawCircle(o, rim, pen..color = C.marigold.withValues(alpha: show));
      c.drawLine(o - Offset(rim * show, 0), o + Offset(rim * show, 0), pen);
    }
    final t3 = [p[0], p[1].isEmpty ? '·' : '/${p[1]}', p[2]];
    for (var i = 0; i < 3; i++) {
      final hot = i == on, a = TextPainter(text: TextSpan(text: t3[i], style: ts(hot ? 33 : 25, w: 800, c: hot ? C.marigold : C.white, h: 1.05)), textDirection: TextDirection.ltr)..layout(), b = TextPainter(text: TextSpan(text: say[i], style: ts(15, w: 650, c: hot ? C.white : const Color(0xCCFFE1DA), h: 1.1)), textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '…')..layout(maxWidth: math.max(60, z.width - r * 2 - 50)), y = 18 + i * 62.0;
      a.paint(c, Offset(20, y));
      b.paint(c, Offset(20, y + a.height + 1));
    }
  }

  @override
  bool shouldRepaint(_Sheet o) => o.v != v || o.p.join() != p.join();
}

/// ------------------------------------------------------------------ The garage: one bay per car, the shutter goes up as you arrive
class Garage extends StatelessWidget {
  const Garage({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) => Page2(
          maxWidth: 760, header: Top(t('My garage')), bar: Btn(t('Add a vehicle'), icon: 'plus', full: true, onTap: () => Go.to(context, '/add-car')),
          children: [
            if (s.cars.isEmpty)
              Bay(
                  empty: true,
                  child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Shout(t('Nobody parked here yet'), size: 32), const SizedBox(height: 9), Text(t('Add your vehicle and we only show tyres that fit it.'), style: ts(17, w: 550))])))
            else
              Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 14), child: Shout(s.cars.length == 1 ? t('One vehicle, all its tyres.') : t('{n} vehicles, all their tyres.', {'n': s.cars.length}), size: 36)),
            for (final (i, c) in s.cars.indexed) Padding(padding: const EdgeInsets.only(bottom: 10), child: Reveal(key: ValueKey(c.id), child: _CarBay(c, i))),
          ]));
}

class _CarBay extends StatelessWidget {
  final MyCar c;
  final int i;
  const _CarBay(this.c, this.i);
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final v = vehicleById(c.vehicle), a = c.id == s.car, size = carSizeText(c), last = s.checks.where((x) => x.carId == c.id).firstOrNull, fits = tyresFor(c);
        void use() {
          Feel.bolt();
          s.set((s) => s.car = c.id);
          shopFilter.value = const Filter();
        }

        Widget go(String pic, String big, String small, VoidCallback f) => Expanded(child: Tile(bg: a ? C.butter : const Color(0xFFFFF7E8), r: 20, height: 104, padding: const EdgeInsets.fromLTRB(12, 10, 8, 8), onTap: f, label: '$big. $small', child: Stack(clipBehavior: Clip.none, children: [Positioned(right: -2, top: -3, child: Pic(pic, h: 38)), Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [Text(big, maxLines: 1, style: ts(19, w: 800)), Text(small, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(14, w: 600, h: 1.12))])])));
        return Bay(
            v: v, on: a, plate: c.plate, delay: i * 140,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.name, style: ts(29, w: 800)), const SizedBox(height: 3), Text('${versionOf(c).name}, ${c.year}${c.km.isEmpty ? '' : ', ${inr(int.tryParse(c.km) ?? 0)} km'}', style: ts(16, w: 600)), Text(ageText(c.year), style: ts(16, w: 750, c: C.redDeep)), Text(size, style: ts(21, w: 800))])),
                    if (a) const Mark(s: 34) else Btn(t('Use this one'), sm: true, kind: Kind.dark, onTap: use),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    go('i-shop', t('{n} fit', {'n': fits.length}), t('See the tyres'), () {
                      if (!a) use();
                      shopFilter.value = const Filter();
                      Go.to(context, '/shop');
                    }),
                    const SizedBox(width: gap),
                    if (last == null)
                      go('i-check', t('Not checked'), t('Look at your tyres'), () {
                        if (!a) use();
                        Go.to(context, '/check');
                      })
                    else
                      go('i-check', '${last.mm.reduce(math.min).toStringAsFixed(1)} mm', t('Thinnest tyre, {d}', {'d': dayMonth(DateTime.fromMillisecondsSinceEpoch(last.at))}), () {
                        if (!a) use();
                        Go.to(context, '/check');
                      }),
                  ]),
                  if (last != null) Padding(padding: const EdgeInsets.only(top: 12), child: _Four(last.mm)),
                  Align(
                      alignment: Alignment.centerRight,
                      child: Tap(
                          label: t('Remove {car}', {'car': v.name}),
                          onTap: () {
                            final was = (s.cars, s.car);
                            if (online) Remote.drop('vehicles', c.id);
                            s.set((s) {
                              s.cars = s.cars.where((x) => x.id != c.id).toList();
                              if (s.car == c.id) s.car = s.cars.firstOrNull?.id;
                            });
                            toast(context, t('{car} removed', {'car': v.name}), t('Undo'), () => s.set((s) {
                                  // Taken off the server already: it is saved afresh when next used.
                                  s.cars = [for (final x in was.$1) online && x.id == c.id ? MyCar(id: uid('C'), vehicle: x.vehicle, variant: x.variant, year: x.year, plate: x.plate, km: x.km) : x];
                                  s.car = was.$2;
                                }));
                          },
                          child: Padding(padding: const EdgeInsets.fromLTRB(12, 14, 4, 0), child: Row(mainAxisSize: MainAxisSize.min, children: [const Ico('bin', s: 19), const SizedBox(width: 6), Text(t('Remove'), style: ts(15, w: 700))])))),
                ])));
      });
}

/// Four small tyres with the rubber they had left at the last check.
class _Four extends StatelessWidget {
  final List<double> mm;
  const _Four(this.mm);
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (i, n) in ['Front left', 'Front right', 'Back left', 'Back right'].indexed) ...[
          if (i > 0) const SizedBox(width: gap),
          Expanded(child: Semantics(label: '${t(n)}, ${mm[i].toStringAsFixed(1)} mm', excludeSemantics: true, child: Column(children: [ClipRRect(borderRadius: BorderRadius.circular(6), child: SizedBox(height: 14, child: Stack(fit: StackFit.expand, children: [const ColoredBox(color: Color(0x2E4B0D16)), Spring(from: 0, to: (mm[i] / newDepth).clamp(.05, 1), spring: Springs.slow, delay: Duration(milliseconds: 400 + i * 90), builder: (_, v, _) => FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: v.clamp(0, 1), heightFactor: 1, child: ColoredBox(color: mm[i] < 1.6 ? C.red : mm[i] < 3 ? const Color(0xFFD98200) : C.leaf, child: const SizedBox.expand())))]))), const SizedBox(height: 4), Text(t(n), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13, w: 600))]))),
        ]
      ]);
}

/// One bay with a roller shutter, a lamp and a floor. The shutter opens once, then the car switches its lights on.
class Bay extends StatelessWidget {
  final Vehicle? v;
  final bool on, empty;
  final String plate;
  final int delay;
  final Widget child;
  const Bay({super.key, this.v, this.on = false, this.empty = false, this.plate = '', this.delay = 0, required this.child});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
        final w = b.maxWidth, full = math.min(w * .84, 460.0), cw = v == null ? full : carW(v!, full), sh = empty ? 210.0 : cw / v!.ar + 74, bg = on ? C.marigold : empty ? C.blush : C.white;
        return AnimatedContainer(
            duration: const Duration(milliseconds: 300), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(34)),
            child: DefaultTextStyle(
                style: ts(17, c: C.maroon),
                child: Stack(children: [
                  Pattern(o: .06),
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Spring(
                        from: 0, to: 1, spring: const SpringDescription(mass: 1, stiffness: 26, damping: 9), delay: Duration(milliseconds: 260 + delay),
                        builder: (_, k, _) => SizedBox(
                            height: sh,
                            child: Stack(clipBehavior: Clip.hardEdge, children: [
                              Positioned(left: 12, right: 12, top: 12, bottom: 12, child: ClipRRect(borderRadius: BorderRadius.circular(24), child: Stack(children: [
                                const Positioned.fill(child: ColoredBox(color: C.maroon)),
                                const Pattern(o: .08, c: C.butter),
                                Positioned.fill(child: Live(builder: (_, t) => CustomPaint(painter: _BayLight(t, k)))),
                                if (v != null) Positioned(left: (w - 24 - cw) / 2, bottom: 15, child: Transform.translate(offset: Offset((1 - out(seg(k, .45, 1))) * -60, 0), child: Car(v!, w: full, roll: (1 - out(seg(k, .45, 1))) * -60))),
                                if (v != null) Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Beam(v!, cw, (w - 24 - cw) / 2, 15, seg(k, .86, 1))))),
                                if (empty) Positioned(left: 0, right: 0, bottom: 22, child: Center(child: Live(builder: (_, t) => AnimatedBuilder(animation: t, builder: (_, _) => Transform.translate(offset: Offset(math.sin(t.value * 1.2) * 70, 0), child: Transform.rotate(angle: math.sin(t.value * 1.2) * 70 / 44, child: const Pic('tyre-side', w: 88, h: 88))))))),
                                if (plate.isNotEmpty) Positioned(left: 0, right: 0, top: 14, child: Center(child: Plate(plate, h: 32))),
                                Positioned(left: 0, right: 0, top: 0, height: (sh - 24) * (1 - out(k)).clamp(.0, 1) + 9, child: CustomPaint(painter: _Shutter())),
                              ]))),
                            ]))),
                    child,
                  ]),
                ])));
      });
}

class _BayLight extends CustomPainter {
  final ValueListenable<double> t;
  final double k;
  _BayLight(this.t, this.k) : super(repaint: t);
  @override
  void paint(Canvas c, Size s) {
    final sway = math.sin(t.value * 1.3) * .05, o = Offset(s.width / 2, -10);
    c.drawRect(Rect.fromLTRB(0, s.height - 26, s.width, s.height), Paint()..color = const Color(0xFF35070E));
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(sway);
    c.drawPath(Path()..addPolygon([const Offset(-26, 16), const Offset(26, 16), Offset(s.width * .52, s.height + 10), Offset(-s.width * .52, s.height + 10)], true), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), [C.marigold.withValues(alpha: .5 * k.clamp(0, 1)), C.marigold.withValues(alpha: .06 * k.clamp(0, 1))]));
    c.restore();
    for (var x = -(0.0); x < s.width; x += 46) {
      c.drawRect(Rect.fromLTWH(x, s.height - 13, 23, 4), Paint()..color = C.marigold.withValues(alpha: .7));
    }
  }

  @override
  bool shouldRepaint(_BayLight o) => o.k != k;
}

class _Beam extends CustomPainter {
  final Vehicle v;
  final double cw, left, bottom, k;
  _Beam(this.v, this.cw, this.left, this.bottom, this.k);
  @override
  void paint(Canvas c, Size s) {
    if (k <= 0) return;
    final ch = cw / v.ar, x = left + cw * .965, y = s.height - bottom - ch * .5;
    c.drawPath(Path()..addPolygon([Offset(x, y - 4), Offset(s.width, y - 18), Offset(s.width, y + ch * .36), Offset(x, y + 9)], true), Paint()..shader = ui.Gradient.linear(Offset(x, y), Offset(s.width + 20, y), [Color.fromRGBO(255, 243, 205, .85 * k), Color.fromRGBO(255, 243, 205, .15 * k)]));
  }

  @override
  bool shouldRepaint(_Beam o) => o.k != k || o.v != v;
}

class _Shutter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = C.red);
    for (var y = s.height - 9; y > -12; y -= 13) {
      c.drawRect(Rect.fromLTWH(0, y, s.width, 2.4), Paint()..color = C.redDeep);
    }
    c.drawRect(Rect.fromLTWH(0, s.height - 8, s.width, 8), Paint()..color = C.butter);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s.width / 2, s.height - 4), width: 44, height: 5), const Radius.circular(3)), Paint()..color = C.maroon);
  }

  @override
  bool shouldRepaint(_) => true;
}
