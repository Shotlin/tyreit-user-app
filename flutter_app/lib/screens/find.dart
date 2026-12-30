import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/ocr.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/cards.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';
import 'scenes.dart';
import 'shop.dart';

/// ------------------------------------------------------------------ Search
class Search extends StatefulWidget {
  const Search({super.key});
  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  final c = TextEditingController(), fn = FocusNode();
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 520), () {
      if (mounted) fn.requestFocus();
    });
  }

  @override
  void dispose() {
    c.dispose();
    fn.dispose();
    super.dispose();
  }

  void _q(String s) => setState(() => c.text = s);
  @override
  Widget build(BuildContext context) {
    final q = c.text, r = searchAll(q), none = q.trim().length > 1 && r.tyres.isEmpty && r.cars.isEmpty && r.brands.isEmpty;
    Widget h(String s) => Padding(padding: const EdgeInsets.fromLTRB(4, 22, 4, 10), child: Text(s, style: ts(21, w: 750)));
    return Page2(
        maxWidth: 1000,
        header: Padding(padding: const EdgeInsets.fromLTRB(pad, 8, pad, 8), child: Row(children: [IcoBtn('x', label: t('Close'), onTap: () => Go.back(context)), const SizedBox(width: 10), Expanded(child: Field(t('Search by size, brand or vehicle'), c, focus: fn, showLabel: false, hint: t('Try 185 65 15'), lead: const Ico('search', c: C.maroon), trail: q.isEmpty ? null : IcoBtn('x', label: t('Clear'), bg: Colors.transparent, onTap: () => _q('')), onChanged: (_) => setState(() {})))])),
        children: [
          if (q.trim().isEmpty) ...[
            Tile(bg: C.mint, height: 116, padding: EdgeInsets.zero, onTap: () => Go.to(context, '/scan'), label: t('Read the sidewall'), child: Stack(children: [Positioned(right: -20, top: -14, child: ClipOval(child: const Pic('sidewall', w: 150, h: 150, fit: BoxFit.cover, align: Alignment.topCenter))), Positioned(left: 20, top: 20, right: 140, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Read the sidewall'), style: ts(23, w: 800, h: 1.05)), const SizedBox(height: 5), Text(t('Take a photo of your old tyre'), style: ts(15))]))])),
            h(t('Car sizes')), Wrap(spacing: gap, runSpacing: gap, children: [for (final s in carSizeList.take(8)) Chip2(s, onTap: () => _q(s))]),
            h(t('Bike, truck and farm sizes')), Wrap(spacing: gap, runSpacing: gap, children: [for (final k in Segment.values) if (k != Segment.passengerCar) for (final s in sizesOf(k).take(2)) Chip2(s, onTap: () => _q(s))]),
            h(t('Vehicles')), Wrap(spacing: gap, runSpacing: gap, children: [for (final v in vehicles) Chip2(v.model, onTap: () => _q(v.model))]),
            h(t('Brands')), Wrap(spacing: gap, runSpacing: gap, children: [for (final b in brands) Chip2(b.name, onTap: () => _q(b.name))]),
          ],
          if (r.size != null) Tile(bg: r.tyres.isEmpty ? C.blush : C.marigold, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Shout(r.size!, key: ValueKey(r.size), size: 48), const SizedBox(height: 6), Text(r.tyres.isEmpty ? t('We do not stock this size yet.') : t('{n} tyres in this size', {'n': r.tyres.length}), style: ts(17, w: 600))])),
          for (final v in r.cars) Padding(padding: const EdgeInsets.only(top: gap), child: Reveal(from: const Offset(80, 0), child: Tile(height: 118, padding: EdgeInsets.zero, onTap: () => Go.to(context, '/add-car?v=${v.id}'), label: v.name, child: Stack(children: [Positioned(right: -8, bottom: 6, child: CarIn(v, w: 190, from: 240)), Positioned(left: 20, top: 20, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.name, style: ts(22, w: 800, h: 1.1)), const SizedBox(height: 4), Text(t('Find tyres for this car'), style: ts(15, c: C.mute))]))])))),
          const SizedBox(height: gap),
          if (r.tyres.isNotEmpty) Cols(isWide(context) ? 4 : 2, [for (var i = 0; i < math.min(12, r.tyres.length); i++) TyreCard(r.tyres[i], key: ValueKey(r.tyres[i].sku), i: i)]),
          if (none) Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Column(children: [const Doodle('look', w: 160), const SizedBox(height: 18), Text(t('Nothing by that name'), style: ts(29, w: 800)), const SizedBox(height: 10), Text(t('Try the numbers on your tyre, like 185/65 R15.'), textAlign: TextAlign.center), const SizedBox(height: 18), Btn(t('Choose a size'), onTap: () => Go.to(context, '/size'))])),
        ]);
  }
}

/// ------------------------------------------------------------------ Brand dial
class BrandDial extends StatefulWidget {
  const BrandDial({super.key});
  @override
  State<BrandDial> createState() => _BrandDialState();
}

class _BrandDialState extends State<BrandDial> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final b = brands[i], bg = C.brand(b.id), ink = C.ink(bg), z = MediaQuery.sizeOf(context), wide = isWide(context), d = math.min(math.min(z.width * (wide ? .5 : 1.02), z.height * .56), 560.0), low = lowestPrice(b.id);
    return AnimatedContainer(
        duration: const Duration(milliseconds: 420), color: bg,
        child: Material(
            color: Colors.transparent,
            child: DefaultTextStyle(
                style: ts(17, c: ink),
                child: Stack(children: [
                  Pattern(o: .08, c: ink),
                  SafeArea(
                      child: Column(children: [
                    if (wide) const WebTop(),
                    SizedBox(height: 64, child: Padding(padding: const EdgeInsets.symmetric(horizontal: pad), child: Row(children: [IcoBtn('back', label: t('Go back'), fg: ink, bg: ink.withValues(alpha: .14), onTap: () => Go.back(context)), const Spacer()]))),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: SizedBox(width: double.infinity, height: wide ? 120 : 92, child: FittedBox(fit: BoxFit.scaleDown, alignment: wide ? Alignment.center : Alignment.centerLeft, child: Shout(b.name, key: ValueKey(b.id), size: wide ? 110 : 84, c: ink)))),
                    AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: Text('${t(b.line)}. ${t('From {p} a tyre', {'p': rupee(low)})}', key: ValueKey(b.id), textAlign: TextAlign.center, style: ts(17, w: 650, c: ink))),
                    Expanded(child: Center(child: Spring(from: 1, to: 0, builder: (_, v, k) => Transform.translate(offset: Offset(0, v * 300), child: Transform.rotate(angle: v * 2, child: k)), child: Dial(size: d, labels: [for (final b in brands) b.name], value: i, ink: ink, ring: ink.withValues(alpha: .13), onChange: (n) => setState(() => i = n), center: IgnorePointer(child: TyrePic('tyre-${b.id}', key: ValueKey(b.id), h: d * .3, lift: b.id == 'mrf')))))),
                    Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 16), child: SizedBox(width: 480, child: Btn(t('Shop {b}', {'b': b.name}), full: true, kind: C.dark(bg) ? Kind.cream : Kind.dark, onTap: () { shopFilter.value = Filter(brands: {b.id}); Go.to(context, '/shop'); }))),
                  ])),
                ]))));
  }
}

/// A true-to-scale drawing: side view and front view from the numbers alone. [mm] is how many millimetres fit in the height.
class SizeDraw extends CustomPainter {
  final double w, p, r, mm, turn;
  final Color ink, rim, line;
  final bool front;
  SizeDraw({required this.w, required this.p, required this.r, this.mm = 760, this.turn = 0, this.ink = C.rubber, this.rim = const Color(0xFFDAD3CB), this.line = C.butter, this.front = true});
  @override
  void paint(Canvas c, Size s) {
    final k = s.height / mm, side = w * p / 100, R = (r * 12.7 + side) * k, ri = r * 12.7 * k, wd = w * k, all = R * 2 + (front ? wd + 26 : 0), o = Offset((s.width - all) / 2 + R, s.height - R);
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(turn);
    final tread = Path();
    const n = 46;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      for (final (f, q) in [(0.0, R), (.62, R), (.7, R - 4), (.94, R - 4)]) {
        final z = a + f * 2 * math.pi / n, e = Offset(math.cos(z), math.sin(z)) * q;
        i == 0 && f == 0 ? tread.moveTo(e.dx, e.dy) : tread.lineTo(e.dx, e.dy);
      }
    }
    c.drawPath(tread..close(), Paint()..color = ink);
    c.drawCircle(Offset.zero, R - 9, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = line.withValues(alpha: .22));
    c.drawCircle(Offset.zero, ri + 5, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = line.withValues(alpha: .3));
    c.drawCircle(Offset.zero, ri, Paint()..color = rim);
    c.drawCircle(Offset.zero, ri * .86, Paint()..color = const Color(0xFF2B2522));
    for (var i = 0; i < 5; i++) {
      c.save();
      c.rotate(i * 2 * math.pi / 5);
      c.drawPath(Path()
        ..moveTo(-ri * .12, 0)
        ..lineTo(-ri * .2, -ri * .9)
        ..lineTo(ri * .2, -ri * .9)
        ..lineTo(ri * .12, 0)
        ..close(), Paint()..color = rim);
      c.restore();
    }
    c.drawCircle(Offset.zero, ri * .22, Paint()..color = rim);
    c.drawCircle(Offset.zero, ri * .1, Paint()..color = C.red);
    c.restore();
    if (!front) return;
    final f = Rect.fromLTWH(o.dx + R + 26, s.height - R * 2, wd, R * 2);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(f, Radius.circular(wd * .17)));
    c.drawRect(f, Paint()..color = ink);
    final off = (turn * R) % 15;
    for (var y = f.top - 15 + off; y < f.bottom; y += 15) {
      c.drawLine(Offset(f.left, y + 5), Offset(f.left + wd * .24, y), Paint()..color = line.withValues(alpha: .2)..strokeWidth = 3);
      c.drawLine(Offset(f.right, y + 5), Offset(f.right - wd * .24, y), Paint()..color = line.withValues(alpha: .2)..strokeWidth = 3);
    }
    for (final x in [.28, .5, .72]) {
      c.drawRect(Rect.fromLTWH(f.left + wd * x - 2, f.top, 4, f.height), Paint()..color = const Color(0xFF000000));
    }
    c.restore();
  }

  @override
  bool shouldRepaint(SizeDraw o) => o.w != w || o.p != p || o.r != r || o.turn != turn;
}

/// Springs the drawing from one size to the next.
class SizeView extends StatelessWidget {
  final int w, p, r;
  final double h, mm;
  final bool front;
  final Color ink;
  final double turn;
  const SizeView(this.w, this.p, this.r, {super.key, required this.h, this.mm = 760, this.front = true, this.ink = C.rubber, this.turn = 0});
  @override
  Widget build(BuildContext context) => Spring(from: 100, to: w.toDouble(), spring: Springs.drop, builder: (_, a, _) => Spring(from: 50, to: p.toDouble(), spring: Springs.drop, builder: (_, b, _) => Spring(from: 12, to: r.toDouble(), spring: Springs.drop, builder: (_, c, _) => CustomPaint(size: Size(double.infinity, h), painter: SizeDraw(w: a, p: b, r: c, mm: mm, front: front, ink: ink, turn: turn + (a - w) * .02)))));
}

List<int> _uniq(int Function(({int w, int p, int r})) f) => carSizeList.map((s) => f(parseSize(s)!)).toSet().toList()..sort();

class SizePick extends StatefulWidget {
  final String? start;
  const SizePick({super.key, this.start});
  @override
  State<SizePick> createState() => _SizePickState();
}

class _SizePickState extends State<SizePick> {
  late var d = parseSize(widget.start ?? carSize(store.activeCar) ?? '185/65 R15') ?? (w: 185, p: 65, r: 15);
  final ws = _uniq((z) => z.w), ps = _uniq((z) => z.p), rs = _uniq((z) => z.r);
  @override
  void initState() {
    super.initState();
    int near(List<int> l, int v) => l.reduce((a, b) => (a - v).abs() <= (b - v).abs() ? a : b);
    d = (w: near(ws, d.w), p: near(ps, d.p), r: near(rs, d.r));
  }

  @override
  Widget build(BuildContext context) {
    final size = '${d.w}/${d.p} R${d.r}', list = newIn(size), m = sizeMath(size);
    var near = carSizeList.where((s) => parseSize(s)!.w == d.w).toList();
    if (near.isEmpty) near = carSizeList.take(3).toList();
    final h = MediaQuery.sizeOf(context).height;
    return Page2(
        bg: C.red, pattern: .07, header: Top(t('I know my size')),
        bar: Btn(list.isEmpty ? t('Not in stock in Jhansi') : t('See {n} tyres', {'n': list.length}), full: true, kind: Kind.cream, onTap: list.isEmpty ? null : () { shopFilter.value = Filter(size: size, mine: false); Go.to(context, '/shop'); }),
        children: [
          SizeView(d.w, d.p, d.r, h: (h * .3).clamp(170, 300)),
          Container(height: 6, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(3))),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(size, style: ts(44, w: 800, tab: true)))), Text('${t('{n} cm tall', {'n': (m.dia / 10).round()})}\n${t('{n} cm wide', {'n': (d.w / 10).toStringAsFixed(1)})}', textAlign: TextAlign.right, style: ts(15, w: 700))]),
          const SizedBox(height: 12),
          Row(children: [_Reel(t('Width'), 'mm', ws, d.w, (v) => setState(() => d = (w: v, p: d.p, r: d.r))), const SizedBox(width: gap), _Reel(t('Side height'), '%', ps, d.p, (v) => setState(() => d = (w: d.w, p: v, r: d.r))), const SizedBox(width: gap), _Reel(t('Rim'), 'inch', rs, d.r, (v) => setState(() => d = (w: d.w, p: d.p, r: v)))]),
          if (list.isEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Wrap(spacing: gap, runSpacing: gap, crossAxisAlignment: WrapCrossAlignment.center, children: [Text(t('We stock these near it:'), style: ts(15, w: 700)), for (final s in near) Chip2(s, onTap: () { Feel.bolt(); setState(() => d = parseSize(s)!); })])),
          Padding(padding: const EdgeInsets.fromLTRB(4, 20, 4, 10), child: Text(t('Not a car?'), style: ts(21, w: 750))),
          Wrap(spacing: gap, runSpacing: gap, children: [for (final k in Segment.values) if (k != Segment.passengerCar) Chip2(t(segmentNames[k]!), onTap: () { shopFilter.value = Filter(seg: k, mine: false); Go.to(context, '/shop'); })]),
        ]);
  }
}

class _Reel extends StatefulWidget {
  final String label, unit;
  final List<int> vals;
  final int v;
  final ValueChanged<int> on;
  const _Reel(this.label, this.unit, this.vals, this.v, this.on);
  @override
  State<_Reel> createState() => _ReelState();
}

class _ReelState extends State<_Reel> {
  late final c = FixedExtentScrollController(initialItem: widget.vals.indexOf(widget.v));
  bool auto = false;
  @override
  void didUpdateWidget(_Reel o) {
    super.didUpdateWidget(o);
    final i = widget.vals.indexOf(widget.v);
    if (c.hasClients && c.selectedItem != i && !auto) {
      auto = true;
      c.animateToItem(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack).whenComplete(() => auto = false);
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _by(int k) {
    final i = (widget.vals.indexOf(widget.v) + k).clamp(0, widget.vals.length - 1);
    widget.on(widget.vals[i]);
  }

  @override
  Widget build(BuildContext context) => Expanded(
      child: Semantics(
          label: widget.label, value: '${widget.v} ${widget.unit}', increasedValue: '${widget.vals[(widget.vals.indexOf(widget.v) + 1).clamp(0, widget.vals.length - 1)]} ${widget.unit}', decreasedValue: '${widget.vals[(widget.vals.indexOf(widget.v) - 1).clamp(0, widget.vals.length - 1)]} ${widget.unit}', onIncrease: () => _by(1), onDecrease: () => _by(-1), excludeSemantics: true,
          child: Column(children: [
            Text(widget.label, maxLines: 1, style: ts(15, w: 700)),
            const SizedBox(height: 7),
            Container(
                height: 168, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: const Color(0x24FFFFFF), borderRadius: BorderRadius.circular(24)),
                child: Stack(alignment: Alignment.center, children: [
                  Container(height: 54, margin: const EdgeInsets.symmetric(horizontal: 5), decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(18))),
                  ListWheelScrollView(controller: c, itemExtent: 54, diameterRatio: 1.5, physics: const FixedExtentScrollPhysics(), onSelectedItemChanged: (i) { if (!auto) { Feel.tick(); widget.on(widget.vals[i]); } }, children: [for (final n in widget.vals) Tap(onTap: () => widget.on(n), child: Center(child: Text('$n', style: ts(n == widget.v ? 32 : 23, w: 800, c: n == widget.v ? C.maroon : C.white, h: 1.1))))]),
                ])),
          ])));
}

/// ------------------------------------------------------------------ Read the sidewall with the camera
class Scan extends StatefulWidget {
  const Scan({super.key});
  @override
  State<Scan> createState() => _ScanState();
}

class _ScanState extends State<Scan> {
  String st = 'aim';
  String? size, dot;
  XFile? shot;
  Uint8List? bytes;
  final c = TextEditingController();
  Future<void> _photo(ImageSource from) async {
    try {
      final f = await ImagePicker().pickImage(source: from, maxWidth: 2200, imageQuality: 92);
      if (f == null || !mounted) return;
      final b = await f.readAsBytes();
      setState(() {
        shot = f;
        bytes = b;
        st = 'read';
      });
      final r = readSidewall(await readPhoto(f.path));
      if (!mounted) return;
      r.size == null ? Feel.no() : Feel.bolt();
      setState(() {
        size = r.size;
        dot = r.dot;
        st = r.size == null ? 'type' : 'got';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => st = 'type');
      toast(context, t('The photo could not be read. Type the numbers instead.'));
    }
  }

  Future<void> _demo() async {
    setState(() {
      shot = null;
      bytes = null;
      st = 'read';
    });
    await Future.delayed(Duration(milliseconds: calm() ? 300 : 1900));
    if (!mounted) return;
    Feel.bolt();
    setState(() {
      size = '185/65 R15';
      dot = null;
      st = 'got';
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final got = st == 'got', stocked = tyres.any((x) => x.isNew && x.size == size), typed = normaliseSize(c.text), h = MediaQuery.sizeOf(context).height, col = got ? const Color(0xFF7BE0AE) : C.butter;
    return Page2(
        bg: C.rubber, header: Top(t('Read the sidewall')),
        bar: got
            ? Btn(stocked ? t('See tyres in {s}', {'s': size!}) : t('We do not stock this size yet.'), full: true, onTap: stocked ? () { shopFilter.value = Filter(size: size, mine: false); Go.to(context, '/shop'); } : null)
            : Row(children: [Expanded(child: Btn(st == 'read' ? t('Reading…') : canRead ? t('Take a photo') : t('Choose a photo'), icon: 'cam', full: true, onTap: st == 'read' ? null : () => _photo(canRead ? ImageSource.camera : ImageSource.gallery))), if (canRead && st != 'read') ...[const SizedBox(width: 8), IcoBtn('doc', label: t('Choose a photo'), s: 56, bg: const Color(0x26FFFFFF), fg: C.butter, onTap: () => _photo(ImageSource.gallery))]]),
        children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(rad),
              child: SizedBox(
                  height: (h * .5).clamp(260, 560),
                  child: Stack(fit: StackFit.expand, children: [
                    Spring(to: st == 'aim' ? 1 : 1.07, builder: (_, v, k) => Transform.scale(scale: v, child: k), child: bytes != null ? Image.memory(bytes!, fit: BoxFit.cover) : const Pic('sidewall', fit: BoxFit.cover)),
                    Center(child: Spring(to: got ? .94 : 1, spring: Springs.pop, builder: (_, v, k) => Transform.scale(scale: v, child: k), child: FractionallySizedBox(widthFactor: .92, heightFactor: .34, child: st == 'read' ? Clock(builder: (_, k) => CustomPaint(painter: _Frame(col, (math.sin(k * 4.6) + 1) / 2))) : CustomPaint(painter: _Frame(col, null))))),
                    if (st == 'aim') Align(alignment: Alignment.topCenter, child: Container(margin: const EdgeInsets.all(12), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11), decoration: BoxDecoration(color: const Color(0xE61A1614), borderRadius: BorderRadius.circular(18)), child: Text(canRead ? t('Hold the phone so the big numbers fill the frame.') : t('The website cannot read photos. The phone app does. Here you can type the numbers.'), textAlign: TextAlign.center, style: ts(15, w: 650, c: C.butter)))),
                    if (got) Align(alignment: Alignment.bottomCenter, child: Padding(padding: const EdgeInsets.all(10), child: Spring(from: 220, to: 0, spring: Springs.drop, builder: (_, v, k) => Transform.translate(offset: Offset(0, v), child: k), child: Tile(bg: C.marigold, child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(bytes == null ? t('Read from our sample picture') : t('We read'), style: ts(15, w: 700)), FittedBox(child: Text(size!, style: ts(42, w: 800))), if (dot != null) Text(t('Made in week {w} of 20{y}', {'w': dot!.substring(0, 2), 'y': dot!.substring(2)}), style: ts(15, w: 600))])), const Mark(s: 44)]))))),
                  ]))),
          const SizedBox(height: 10),
          if (st == 'type') Tile(bg: C.red, padding: const EdgeInsets.all(16), child: Text(canRead ? t('We could not find a size in that photo. Move closer, wipe the tyre, or type it.') : t('Look for three numbers like 185/65 R15 and type them here.'), style: ts(16, w: 650))),
          if (!got) ...[
            Field(t('Or type the numbers'), c, hint: '185 65 15', digits: false, max: 14, size: 24, onChanged: (_) => setState(() {})),
            if (typed != null) Padding(padding: const EdgeInsets.only(top: 10), child: Btn(t('Use {s}', {'s': typed}), kind: Kind.marigold, full: true, onTap: () { Feel.bolt(); setState(() { size = typed; dot = null; bytes = null; st = 'got'; }); })),
            const SizedBox(height: 10),
            Btn(t('Try it on a sample picture'), kind: Kind.dark, full: true, sm: true, onTap: st == 'read' ? null : _demo),
          ] else ...[
            Row(children: [for (final (a, b) in [(sizeParts(size!).w, 'Width'), if (sizeParts(size!).side.isNotEmpty) (sizeParts(size!).side.substring(1), 'Side height'), (sizeParts(size!).rim, 'Rim')]) Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 3), padding: const EdgeInsets.symmetric(vertical: 14), decoration: BoxDecoration(color: const Color(0x1AFFFFFF), borderRadius: BorderRadius.circular(22)), child: Column(children: [FittedBox(fit: BoxFit.scaleDown, child: Text(a, style: ts(30, w: 800))), Text(t(b), style: ts(15))])))]),
            const SizedBox(height: 10),
            Row(children: [Expanded(child: Btn(t('Scan again'), kind: Kind.dark, sm: true, full: true, onTap: () => setState(() => st = 'aim'))), if (dot != null) ...[const SizedBox(width: gap), Expanded(child: Btn(t('Check its age'), kind: Kind.marigold, sm: true, full: true, onTap: () => Go.to(context, '/check?dot=$dot')))]]),
          ],
          const SizedBox(height: 8),
        ]);
  }
}

class _Frame extends CustomPainter {
  final Color c;
  final double? y;
  _Frame(this.c, this.y);
  @override
  void paint(Canvas k, Size s) {
    final p = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final (x, z) in [(0, 0), (1, 0), (1, 1), (0, 1)]) {
      k.save();
      k.translate(x * s.width, z * s.height);
      k.scale(x == 1 ? -1 : 1, z == 1 ? -1 : 1);
      k.drawPath(Path()
        ..moveTo(0, 34)
        ..lineTo(0, 14)
        ..quadraticBezierTo(0, 0, 14, 0)
        ..lineTo(34, 0), p);
      k.restore();
    }
    if (y != null) k.drawLine(Offset(10, s.height * y!), Offset(s.width - 10, s.height * y!), p..color = C.red);
  }

  @override
  bool shouldRepaint(_Frame o) => o.y != y || o.c != c;
}

/// ------------------------------------------------------------------ Help me choose: three questions, one honest ranking
class Choose extends StatefulWidget {
  const Choose({super.key});
  @override
  State<Choose> createState() => _ChooseState();
}

class _ChooseState extends State<Choose> {
  int step = 0;
  String road = '', care = '';
  int km = 0;
  void _next(VoidCallback f) {
    Feel.bolt();
    setState(() {
      f();
      step++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final car = store.activeCar, size = carSize(car) ?? '185/65 R15';
    final qs = [
      (t('Where do you drive most?'), C.marigold, [('City', t('City streets'), 'strip-city'), ('Highway', t('Highways'), 'strip-highway'), ('Rain', t('Wet and broken roads'), 'strip-monsoon')], (String v) => _next(() => road = v)),
      (t('What matters most?'), C.blush, [('price', t('A good price'), 'd-receipt'), ('life', t('A long warranty'), 'd-cool'), ('quiet', t('Easy long drives'), 'd-sleep')], (String v) => _next(() => care = v)),
      (t('How far in a day?'), C.mint, [('15', t('Under 20 km'), 'd-auto'), ('40', t('20 to 60 km'), 'd-run'), ('90', t('More than 60 km'), 'd-wave')], (String v) => _next(() => km = int.parse(v))),
    ];
    final done = step >= 3, res = done ? choose((road: road, care: care, kmDay: km), size) : <Pick>[], bg = done ? C.red : qs[step].$2;
    return AnimatedSwitcher(
        duration: Duration(milliseconds: calm() ? 0 : 420), switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (k, a) => SlideTransition(position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(a), child: RotationTransition(turns: Tween(begin: .03, end: 0.0).animate(a), child: k)),
        child: Page2(
            key: ValueKey(step), bg: bg, pattern: .07,
            header: Top(done ? t('Our pick') : '${step + 1} / 3'),
            children: done
                ? [
                    if (res.isEmpty) Text(t('Nothing matches')) else ...[
                      Shout('${res.first.t.maker.name} ${res.first.t.name}', size: 52),
                      const SizedBox(height: 6),
                      Text(car == null ? t('In size {s}. Add your vehicle for an exact match.', {'s': size}) : t('Right for your {car}', {'car': vehicleById(car.vehicle).model}), style: ts(17, w: 600)),
                      SizedBox(height: 330, child: Center(child: TyreSpin(brand: res.first.t.spin!, size: 320, label: res.first.t.name))),
                      for (var i = 0; i < res.first.why.length; i++) Reveal(from: const Offset(120, 0), delay: 300 + i * 110, child: Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: C.butter, r: 20, padding: const EdgeInsets.all(14), child: Row(children: [const Mark(), const SizedBox(width: 12), Expanded(child: Text(t(res.first.why[i]), style: ts(18, w: 700)))])))),
                      const SizedBox(height: 6),
                      Btn(t('See it for {p}', {'p': rupee(res.first.t.price)}), full: true, kind: Kind.marigold, onTap: () => Go.to(context, '/tyre/${res.first.t.sku}')),
                      H2(t('Next in line'), size: 27),
                      Cols(isWide(context) ? 3 : 2, [for (var i = 1; i < math.min(res.length, isWide(context) ? 4 : 3); i++) TyreCard(res[i].t, i: i)]),
                      const SizedBox(height: 14),
                      Text(t('Ranked only by what the tyre is made for, price, warranty and stock.'), style: ts(15)),
                      const SizedBox(height: 14),
                      Btn(t('Ask me again'), kind: Kind.dark, full: true, icon: 'refresh', onTap: () => setState(() => step = 0)),
                    ]
                  ]
                : [
                    const SizedBox(height: 8),
                    Shout(qs[step].$1, size: 50),
                    const SizedBox(height: 22),
                    for (var i = 0; i < 3; i++)
                      Reveal(
                          from: Offset(i.isEven ? -120 : 120, 40), turn: i.isEven ? -.06 : .06, delay: 160 + i * 90,
                          child: Padding(
                              padding: const EdgeInsets.only(bottom: gap),
                              child: Tile(bg: C.white, height: 138, padding: EdgeInsets.zero, label: qs[step].$3[i].$2, onTap: () => qs[step].$4(qs[step].$3[i].$1), child: Stack(children: [if (qs[step].$3[i].$3.startsWith('strip')) Positioned(left: 0, right: 0, bottom: 0, child: Clock(builder: (_, k) => Strip(qs[step].$3[i].$3, h: 82, x: k * 14))) else Positioned(right: 18, top: 18, bottom: 18, child: Pic(qs[step].$3[i].$3, tint: C.maroon, h: 100)), Positioned(left: 20, top: 16, right: 130, child: Text(qs[step].$3[i].$2, style: ts(24, w: 800, h: 1.05)))])))),
                    if (step > 0) Btn(t('Go back'), kind: Kind.soft, sm: true, onTap: () => setState(() => step--)),
                  ]));
  }
}

/// ------------------------------------------------------------------ Two sizes side by side, to scale
class SizeLab extends StatefulWidget {
  const SizeLab({super.key});
  @override
  State<SizeLab> createState() => _SizeLabState();
}

class _SizeLabState extends State<SizeLab> {
  late String a = carSegment(store.activeCar) == Segment.passengerCar ? carSize(store.activeCar)! : '185/65 R15', b = a == '195/55 R16' ? '185/65 R15' : '195/55 R16';
  @override
  Widget build(BuildContext context) {
    final x = sizeMath(a), y = sizeMath(b), real = trueSpeed(100, a, b), diff = (y.dia - x.dia) / x.dia * 100, pa = parseSize(a)!, pb = parseSize(b)!, wide = isWide(context);
    Widget pick(String v, ValueChanged<String> on, Color bg) => SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, children: [for (final s in carSizeList) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(s, on: s == v, radio: true, onBg: bg, onTap: () { Feel.tick(); setState(() => on(s)); }))]));
    return Page2(maxWidth: 760, bg: C.cream, header: Top(t('Compare two sizes')), children: [
      Shout(t('Same road. Different work.'), size: 38),
      const SizedBox(height: 12),
      Tile(
          bg: C.marigold, height: wide ? 380 : 296, padding: EdgeInsets.zero, pattern: .07,
          child: Stack(children: [
            Positioned.fill(child: RollPair(x.dia, y.dia, pa.w, pb.w)),
            for (final (i, v) in [a, b].indexed) Positioned(left: i == 0 ? 14 : null, right: i == 1 ? 14 : null, top: 14, child: Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6), decoration: BoxDecoration(color: i == 0 ? C.rubber : C.red, borderRadius: BorderRadius.circular(13)), child: Text(v, style: ts(18, w: 800, c: C.white)))),
          ])),
      const SizedBox(height: gap),
      Tile(bg: C.white, padding: const EdgeInsets.fromLTRB(18, 14, 16, 15), child: Text(diff.abs() < .5 ? t('Both turn the same. Your dial stays right.') : diff > 0 ? t('The new tyre is taller. It turns less, so the dial shows too little.') : t('The new tyre is smaller. It turns more, so the dial shows too much.'), style: ts(19, w: 750, h: 1.2))),
      Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 8), child: Text(t('On the car now'), style: ts(16, w: 750))), pick(a, (s) => a = s, C.rubber),
      Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 8), child: Text(t('Thinking of'), style: ts(16, w: 750))), pick(b, (s) => b = s, C.maroon),
      const SizedBox(height: 14),
      Tile(
          bg: C.maroon, padding: const EdgeInsets.all(20),
          child: Row(children: [
            SizedBox(width: 134, height: 134, child: Spring(from: 0, to: real, spring: Springs.slow, builder: (_, v, _) => CustomPaint(painter: _Speedo(v, 100)))),
            const SizedBox(width: 18),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('When the dial says 100'), style: ts(16, w: 600)), const SizedBox(height: 4), Text('${real.toStringAsFixed(1)} km/h', style: ts(33, w: 800)), const SizedBox(height: 4), Text(real > 100.5 ? t('You drive faster than it shows.') : real < 99.5 ? t('You drive slower than it shows.') : t('The dial stays right.'), style: ts(16))])),
          ])),
      const SizedBox(height: gap),
      Tile(child: Column(children: [Kv(t('Full height'), '${x.dia.round()} → ${y.dia.round()} mm'), Kv(t('Side height'), '${x.side.round()} → ${y.side.round()} mm'), Kv(t('Width'), '${pa.w} → ${pb.w} mm'), Kv(t('Difference'), '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)} %'), Kv(t('Ground clearance'), '${(y.dia - x.dia) / 2 >= 0 ? '+' : ''}${((y.dia - x.dia) / 2).toStringAsFixed(0)} mm')])),
      const SizedBox(height: gap),
      Tile(bg: C.red, padding: const EdgeInsets.all(16), child: Text(t('This is only arithmetic. We fit the size your car maker lists, nothing else.'), style: ts(17, w: 700))),
    ]);
  }
}

class _Speedo extends CustomPainter {
  final double v, dial;
  _Speedo(this.v, this.dial);
  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), r = s.width / 2;
    c.drawCircle(o, r, Paint()..color = C.rubber);
    double a(double k) => math.pi * .75 + k / 160 * math.pi * 1.5;
    for (var k = 0; k <= 160; k += 10) {
      final e = Offset(math.cos(a(k.toDouble())), math.sin(a(k.toDouble())));
      c.drawLine(o + e * (r - 6), o + e * (r - (k % 20 == 0 ? 18 : 12)), Paint()
        ..color = C.butter
        ..strokeWidth = k % 20 == 0 ? 3 : 1.5);
    }
    void hand(double k, Color col, double w) => c.drawLine(o, o + Offset(math.cos(a(k)), math.sin(a(k))) * (r - 24), Paint()
      ..color = col
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round);
    hand(dial, const Color(0x66FFF0D2), 4);
    hand(v, C.red, 6);
    c.drawCircle(o, 9, Paint()..color = C.butter);
  }

  @override
  bool shouldRepaint(_Speedo o) => o.v != v;
}
