import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../data/partners.dart';
import '../core/actions.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/live.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import '../data/vehicles.dart';
import '../ui/art.dart';
import '../ui/cards.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/logo.dart';
import '../ui/theme.dart';
import '../ui/wear.dart';
import 'buy.dart';
import 'home_parts.dart';
import 'scenes.dart';

const _wheel = ['Front left', 'Front right', 'Back left', 'Back right'];
Color _tone(Health h) => switch (h) { Health.good => C.leaf, Health.soon => C.marigold, Health.now => C.red };

/// ------------------------------------------------------------------ Tyre check: the customer measures, we draw
class CheckTyres extends StatefulWidget {
  final String? dot;
  const CheckTyres({super.key, this.dot});
  @override
  State<CheckTyres> createState() => _CheckTyresState();
}

class _CheckTyresState extends State<CheckTyres> {
  late final last = store.checks.where((c) => c.carId == store.car).firstOrNull;
  late final mm = [...(last?.mm ?? const [6.0, 6.0, 6.0, 6.0])];
  final set = <int>{};
  late final dot = TextEditingController(text: widget.dot ?? last?.dot ?? '');
  int on = 0;
  @override
  void dispose() {
    dot.dispose();
    super.dispose();
  }

  void _save() {
    Feel.bolt();
    store.set((s) => s.checks = [Check(carId: s.car, at: DateTime.now().millisecondsSinceEpoch, mm: [...mm], dot: dot.text), ...s.checks.take(11)]);
    toast(context, t('Saved. Compare it next month.'));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final age = tyreAge(dot.text, DateTime.now()), worst = mm.reduce(math.min), h = depthHealth(worst), ah = age == null ? Health.good : ageHealth(age), all = h.index > ah.index ? h : ah, was = s.checks.where((c) => c.carId == s.car).firstOrNull, wide = isWide(context), v = vehicleById(s.activeCar?.vehicle ?? 'swift');
        final car = AspectRatio(
            aspectRatio: wide ? 1 : 1.02,
            child: Tile(
                bg: C.maroon, padding: EdgeInsets.zero,
                child: LayoutBuilder(builder: (_, b) {
                  final z = b.maxWidth, ch = z * .8, cw = ch * .5;
                  Widget wheel(int i) {
                    final a = on == i, c = _tone(depthHealth(mm[i]));
                    return Positioned(
                        left: i.isEven ? 10 : null, right: i.isOdd ? 10 : null, top: i < 2 ? z * .07 : null, bottom: i >= 2 ? z * .07 : null,
                        child: Tap(
                            onTap: () { Feel.tick(); setState(() => on = i); }, checked: a, radio: true, label: '${t(_wheel[i])}, ${mm[i].toStringAsFixed(1)} mm',
                            child: AnimatedContainer(duration: const Duration(milliseconds: 240), curve: Curves.easeOutBack, width: z * (a ? .3 : .25), padding: const EdgeInsets.symmetric(vertical: 9), decoration: BoxDecoration(color: a ? C.butter : const Color(0xFF6B1D29), borderRadius: BorderRadius.circular(20)), child: Column(children: [
                              // The tyre from the front, filled as far as there is rubber
                              Container(width: 30, height: 50, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: a ? const Color(0x334B0D16) : const Color(0x33FFF0D2), borderRadius: BorderRadius.circular(9)), child: Align(alignment: Alignment.bottomCenter, child: Spring(from: 0, to: (mm[i] / newDepth).clamp(.04, 1), spring: Springs.soft, builder: (_, f, _) => FractionallySizedBox(heightFactor: f.clamp(0, 1), widthFactor: 1, child: ColoredBox(color: c))))),
                              const SizedBox(height: 5),
                              Text(mm[i].toStringAsFixed(1), style: ts(24, w: 800, h: 1, tab: true, c: a ? C.maroon : C.butter)),
                              Text(t(_wheel[i]), textAlign: TextAlign.center, style: ts(14, w: 650, h: 1.1, c: a ? C.maroon : C.butter)),
                            ]))));
                  }

                  return Stack(children: [
                    // The road runs under the car
                    Positioned.fill(child: Live(builder: (_, k) => CustomPaint(painter: _UnderRoad(k)))),
                    Center(child: Spring(from: z, to: 0, spring: Springs.slow, builder: (_, y, k) => Transform.translate(offset: Offset(0, y), child: k), child: SizedBox(width: cw, height: ch, child: const Pic('car-top', cache: 500)))),
                    for (var i = 0; i < 4; i++) wheel(i),
                  ]);
                })));
        final m = mm[on], bg = wearColor(m), ink = m < 2.4 ? C.white : C.maroon;
        Widget cut(String title, Widget child) => Expanded(child: Container(height: 146, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(13, 9, 10, 6), child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15, w: 700, c: C.maroon))), Expanded(child: child)])));
        return Page2(
            header: Top(t('Check your tyres')), side: wide ? car : null, bar: Btn(t('Save this check'), full: true, onTap: _save),
            children: [
              if (!wide) ...[Shout(t('Four tyres. One minute.'), size: 38), const SizedBox(height: 6), Text(t('Tap a wheel. Roll the tyre until the picture looks like yours.'), style: ts(17, w: 550)), const SizedBox(height: 14), car, const SizedBox(height: gap)],
              AnimatedContainer(
                  duration: const Duration(milliseconds: 200), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(34)),
                  child: LayoutBuilder(builder: (_, b) {
                    final w = b.maxWidth, tw = math.min(w * .96, 430.0), th = tw * 860 / 900;
                    return Stack(children: [
                      Pattern(o: .07, c: ink),
                      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Padding(padding: const EdgeInsets.fromLTRB(20, 16, 18, 0), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(_wheel[on]), style: ts(29, w: 800, c: ink)), Text(wearWord(m), style: ts(18, w: 700, c: ink))])), Text.rich(TextSpan(children: [TextSpan(text: m.toStringAsFixed(1), style: ts(50, w: 800, c: ink, tab: true, h: 1)), TextSpan(text: ' mm', style: ts(18, w: 700, c: ink))]))])),
                        Center(child: ClipRect(child: Align(alignment: Alignment.topCenter, heightFactor: .62, child: Spring(key: ValueKey(on), from: w, to: 0, spring: Springs.slow, builder: (_, x, k) => Transform.translate(offset: Offset(x, 0), child: Transform.rotate(angle: x / tw * 1.2, child: k)), child: WornTyre(m, w: tw, h: th))))),
                        Container(
                            decoration: BoxDecoration(color: bg, boxShadow: [BoxShadow(color: bg, blurRadius: 18, spreadRadius: 12)]), padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              WearSlider(mm: m, ink: ink, onChanged: (x) => setState(() { mm[on] = x; set.add(on); })),
                              Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(t('new'), style: ts(15, w: 700, c: ink)), Text(t('1.6 mm, the legal limit'), style: ts(15, w: 700, c: ink))])),
                              Row(children: [cut(t('Room for water'), GrooveCut(m)), const SizedBox(width: gap), cut(t('Stopping in the rain'), Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 6), child: WetStop(m, v)))]),
                              Padding(padding: const EdgeInsets.fromLTRB(6, 10, 6, 10), child: Text(wearWhy(m), style: ts(16, w: 650, c: ink))),
                              Btn(on < 3 ? t('Next wheel') : t('Back to the first wheel'), sm: true, kind: Kind.dark, full: true, onTap: () { Feel.play('roll', .3); setState(() => on = (on + 1) % 4); }),
                            ])),
                      ]),
                    ]);
                  })),
              const SizedBox(height: gap),
              Tile(
                  bg: C.cream,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(t('How old are they?'), style: ts(26, w: 800)),
                    const SizedBox(height: 5),
                    Text(t('Find the last 4 digits after DOT on the side of the tyre. 2323 means week 23 of 2023.'), style: ts(16)),
                    const SizedBox(height: 14),
                    _DotStamp(dot.text),
                    Field(t('4 digits'), dot, digits: true, max: 4, size: 24, showLabel: false, hint: '2323', error: dot.text.length == 4 && age == null ? t('That is not a week and a year. Check the digits.') : null, onChanged: (_) => setState(() {})),
                    if (age != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text('${t('About {n} years old', {'n': age.toStringAsFixed(1)})}. ${switch (ah) { Health.good => t('Still young.'), Health.soon => t('Have them looked at once a year.'), Health.now => t('Most makers advise a change at 10 years, whatever the tread.') }}', style: ts(17, w: 700))),
                  ])),
              const SizedBox(height: gap),
              AnimatedContainer(
                  duration: const Duration(milliseconds: 300), decoration: BoxDecoration(color: all == Health.good ? C.leaf : all == Health.soon ? C.marigold : C.red, borderRadius: BorderRadius.circular(rad)), padding: const EdgeInsets.all(20),
                  child: Builder(builder: (_) {
                    final ink = all == Health.soon ? C.maroon : C.white;
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(all == Health.good ? t('You are good to go') : all == Health.soon ? t('Start looking') : t('Time to change'), style: ts(34, w: 800, c: ink, h: 1.05))), const SizedBox(width: 10), Live(builder: (_, k) => AnimatedBuilder(animation: k, builder: (_, c) => Transform.rotate(angle: k.value * (all == Health.good ? 1.6 : all == Health.soon ? .7 : .15), child: c), child: const Pic('tyre-side', w: 62, h: 62, cache: 190)))]),
                      const SizedBox(height: 8),
                      Text(all == Health.good ? t('Check again next month, when the tyres are cold.') : all == Health.soon ? t('Grip in the rain drops first. Get them looked at.') : t('Under 1.6 mm a tyre is not legal and does not hold on a wet road. Please get them inspected.'), style: ts(17, c: ink)),
                      const SizedBox(height: 14),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [for (var i = 0; i < 4; i++) Expanded(child: Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : gap), child: Column(children: [SizedBox(height: 54, child: Align(alignment: Alignment.bottomCenter, child: Spring(from: 0, to: 6 + 48 * (mm[i] / newDepth).clamp(0, 1), spring: Springs.soft, delay: Duration(milliseconds: i * 70), builder: (_, h, _) => Container(height: math.max(2, h), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(9)))))), const SizedBox(height: 4), Text(mm[i].toStringAsFixed(1), style: ts(15, w: 750, c: ink))])))]),
                      if (was != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(t('Last check on {d}: lowest {n} mm', {'d': dayMonth(DateTime.fromMillisecondsSinceEpoch(was.at)), 'n': was.mm.reduce(math.min).toStringAsFixed(1)}), style: ts(15, w: 700, c: ink))),
                      Padding(padding: const EdgeInsets.only(top: 14), child: Wrap(spacing: gap, runSpacing: gap, children: [
                        if (all != Health.good) Btn(t('See tyres in your size'), kind: Kind.cream, sm: true, onTap: () => Go.to(context, '/shop')),
                        if (!s.remind.containsKey('pressure')) Btn(t('Remind me next month'), kind: all == Health.good ? Kind.cream : Kind.dark, sm: true, onTap: () { Feel.bolt(); s.set((s) => s.remind = {...s.remind, 'pressure': DateTime.now().millisecondsSinceEpoch}); toast(context, t('Done. It shows up on the home page in 30 days.')); }),
                      ])),
                    ]);
                  })),
              Padding(padding: const EdgeInsets.fromLTRB(6, 14, 6, 0), child: Text(t('This is a guide from the numbers you enter, not an inspection. Bulges, cuts or shaking need a mechanic.'), style: ts(15, c: C.mute))),
            ]);
      });
}

/// The road seen from above, running under the car.
class _UnderRoad extends CustomPainter {
  final ValueListenable<double> k;
  _UnderRoad(this.k) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width * .56, r = Rect.fromCenter(center: s.center(Offset.zero), width: w, height: s.height), y0 = (k.value * 150) % 64;
    c.drawRect(r, Paint()..color = C.rubber);
    final p = Paint()..color = C.marigold;
    for (final x in [r.left + 9, r.right - 13]) {
      c.drawRect(Rect.fromLTWH(x, 0, 4, s.height), Paint()..color = const Color(0x66FFF0D2));
    }
    for (var y = y0 - 64; y < s.height; y += 64) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width / 2 - 3, y, 6, 34), const Radius.circular(3)), p);
    }
  }

  @override
  bool shouldRepaint(_UnderRoad o) => false;
}

/// The code as it is pressed into the rubber; the four digits that matter light up.
class _DotStamp extends StatelessWidget {
  final String code;
  const _DotStamp(this.code);
  @override
  Widget build(BuildContext context) {
    final d = code.padRight(4, '·');
    return ExcludeSemantics(
        child: Container(
            height: 74, padding: const EdgeInsets.symmetric(horizontal: 14), decoration: BoxDecoration(color: C.rubber, borderRadius: BorderRadius.circular(20)),
            child: FittedBox(
                child: Row(children: [
              Text('DOT  XX YY  ', style: ts(25, w: 750, c: const Color(0xFF8C857F), ls: .06)),
              Live(
                  builder: (_, k) => AnimatedBuilder(
                      animation: k,
                      builder: (_, c) => Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), border: Border.all(width: 3.4, color: C.marigold.withValues(alpha: .6 + .4 * math.sin(k.value * 3)))), child: c),
                      child: Row(children: [for (var i = 0; i < 4; i++) Spring(key: ValueKey('$i${d[i]}'), from: 1.6, to: 1, spring: Springs.pop, builder: (_, v, c) => Transform.scale(scale: v, child: c), child: Text(d[i], style: ts(33, w: 800, c: C.butter, tab: true, h: 1.05, ls: .05)))]))),
            ]))));
  }
}

/// ------------------------------------------------------------------ Service visit without buying tyres
class ServiceVisit extends StatefulWidget {
  const ServiceVisit({super.key});
  @override
  State<ServiceVisit> createState() => _ServiceVisitState();
}

class _ServiceVisitState extends State<ServiceVisit> {
  final pick = <String>{};
  int tyres = 4;
  late String date = dayKey(nextDays(7).first), slot = freeSlots(date).first;
  bool busy = false;
  Future<void> _book() async {
    if (store.user == null) return Go.to(context, '/login');
    setState(() => busy = true);
    try {
      if (online) {
        await Remote.visit(services: [...pick], date: date, slot: slot);
      } else {
        await server(900);
        store.set((s) => s.visits = [Visit(id: uid('SV'), date: date, slot: slot, services: [...pick], carId: s.car), ...s.visits]);
      }
      Feel.done();
      if (!mounted) return;
      toast(context, t('Booked. Pay the service partner.'));
      Go.to(context, '/orders');
    } on Offline {
      if (mounted) toast(context, t('No connection. Nothing was booked. Try again.'));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final total = extras.where((x) => pick.contains(x.id)).fold(0, (n, x) => n + x.price * (x.perTyre ? tyres : 1)), car = s.activeCar, wide = isWide(context), v = vehicleById(car?.vehicle ?? 'swift');
        final stage = Tile(
            bg: C.marigold, height: wide ? 460 : 316, padding: EdgeInsets.zero, pattern: .07,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              Positioned.fill(child: LiftFilm(v, {...pick})),
              Positioned(left: 20, top: 18, right: 20, child: Shout(pick.isEmpty ? t('Balance. Align. Top up.') : pick.length == 3 ? t('The full works.') : t(extras.firstWhere((x) => x.id == pick.last).name), key: ValueKey(pick.isEmpty ? '' : '${pick.last}${pick.length == 3}'), size: wide ? 46 : 33)),
            ]));
        return Page2(
            header: Top(t('Book a service')), side: stage,
            bar: Row(children: [Expanded(flex: 2, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Price(total, size: 27), Text(t('pay the service partner'), style: ts(14, c: C.mute))])), const SizedBox(width: 10), Expanded(flex: 4, child: Btn(busy ? t('Booking…') : s.user == null ? t('Log in to go on') : t('Book the visit'), full: true, onTap: pick.isEmpty || busy ? null : _book))]),
            children: [
              H2(t('What do you feel?'), size: 26, padding: const EdgeInsets.fromLTRB(4, 18, 4, 11)),
              Wrap(spacing: gap, runSpacing: gap, children: [for (final (id, say) in const [('balancing', 'Steering shakes at speed'), ('alignment', 'Car pulls to one side'), ('nitrogen', 'Long highway drives')]) Chip2(t(say), on: pick.contains(id), onTap: () { Feel.bolt(); setState(() => pick.contains(id) ? pick.remove(id) : pick.add(id)); })]),
              H2(t('What does the car need?'), size: 26, padding: const EdgeInsets.fromLTRB(4, 20, 4, 11)),
              for (final x in extras) Padding(padding: const EdgeInsets.only(bottom: gap), child: ExtraTile(x, on: pick.contains(x.id), onTap: () => setState(() => pick.contains(x.id) ? pick.remove(x.id) : pick.add(x.id)))),
              if (extras.any((x) => x.perTyre && pick.contains(x.id))) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [Expanded(child: Text(t('How many tyres?'), style: ts(18, w: 750))), for (final n in [1, 2, 4]) Padding(padding: const EdgeInsets.only(left: gap), child: Chip2('$n', on: tyres == n, radio: true, onTap: () { Feel.tick(); setState(() => tyres = n); }))])),
              H2(t('When?'), size: 26, padding: const EdgeInsets.fromLTRB(4, 18, 4, 11)),
              Tile(bg: C.blush, padding: const EdgeInsets.all(12), child: SlotPick(date: date, slot: slot, service: Service.showroom, from: nextDays(7), on: (a, b) => setState(() { date = a; slot = b; }))),
              Padding(padding: const EdgeInsets.fromLTRB(6, 14, 6, 0), child: Text(partnerLines(myPartner(store)), style: ts(15, c: C.mute))),
            ]);
      });
}

/// ------------------------------------------------------------------ Care: reminders and the warranty wallet
const _rem = [('pressure', 'Tyre pressure', 'Every 30 days', 30, 'p-gauge'), ('rotate', 'Rotate the tyres', 'Every 6 months', 180, 'p-cross'), ('align', 'Wheel alignment', 'Every 6 months', 180, 'p-wrench')];

class Care extends StatefulWidget {
  const Care({super.key});
  @override
  State<Care> createState() => _CareState();
}

class _CareState extends State<Care> {
  String? open;
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final now = DateTime.now().millisecondsSinceEpoch, wide = isWide(context), tiny = MediaQuery.sizeOf(context).width < 360, cards = [for (final o in s.orders) if (o.pay == Pay.paid && (stageOf(o)?.index ?? 0) >= 4) for (final sub in o.subs) if (sub.status == SubStatus.active) for (final l in sub.lines) (o, sub, l)];
        Widget list(String title, bool yes, List<String> l) => Tile(bg: yes ? C.mint : C.blush, padding: const EdgeInsets.fromLTRB(16, 15, 12, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: ts(21, w: 800)), const SizedBox(height: 8), for (final x in l) Padding(padding: const EdgeInsets.only(top: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 22, height: 22, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: yes ? C.leaf : C.red), child: Ico(yes ? 'tick' : 'x', s: 13, w: 3.4, c: C.white)), const SizedBox(width: 8), Expanded(child: Text(t(x), style: ts(16, w: 600, h: 1.2)))]))]));
        return Page2(maxWidth: 760, header: Top(t('Care and warranty')), children: [
          Tile(bg: C.mint, height: tiny ? 306 : 250, padding: EdgeInsets.zero, pattern: .06, child: Stack(children: [Positioned(right: wide ? 40 : tiny ? 6 : -6, bottom: 0, width: wide ? 220 : tiny ? 118 : 168, height: wide ? 226 : tiny ? 140 : 200, child: const HelpScene(2)), Positioned(left: 20, top: 20, width: wide ? 340 : tiny ? 244 : 178, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Shout(t('Look after them'), size: wide ? 54 : 40), const SizedBox(height: 8), Text(t('Your warranty in one place, and small habits that make tyres last.'), style: ts(16, w: 600, h: 1.22))]))])),
          H2(t('Warranty cards'), size: 28, padding: const EdgeInsets.fromLTRB(4, 26, 4, 12)),
          if (cards.isEmpty) ...[
            _WarrantyCard(tyre: carTyres.firstWhere((x) => x.brand == 'mrf', orElse: () => tyres.first), qty: 4, from: DateTime.now(), sample: true, open: false),
            Padding(padding: const EdgeInsets.fromLTRB(6, 2, 6, 0), child: Text(t('Once your tyres are fitted or delivered, their warranty cards slide in here.'), style: ts(16))),
          ],
          for (final (i, (o, sub, l)) in cards.indexed)
            Builder(builder: (_) {
              final k = '${o.id}${l.sku}', up = open == k;
              return Reveal(key: ValueKey(k), delay: i * 70, turn: .03, child: _WarrantyCard(tyre: tyreBySku(l.sku), qty: l.qty, from: fromKey(o.date), order: o.id, seller: partnerById(sub.seller).area, open: up, onTap: () { Feel.pop(); setState(() => open = up ? null : k); }));
            }),
          H2(t('What the card promises'), size: 28, padding: const EdgeInsets.fromLTRB(4, 26, 4, 12)),
          Cols(2, [list(t('Covered'), true, const ['Faults in the rubber', 'Faults in the steel', 'Faults from the factory']), list(t('Not covered'), false, const ['Cuts', 'Punctures', 'Normal wear'])]),
          Padding(padding: const EdgeInsets.fromLTRB(6, 9, 6, 0), child: Text(t('The maker gives the warranty and decides each claim. The full terms are on the maker’s card.'), style: ts(15, c: C.mute))),
          H2(t('If something is wrong'), size: 28, padding: const EdgeInsets.fromLTRB(4, 26, 4, 12)),
          const _ClaimRoad(),
          const SizedBox(height: 10),
          Btn(t('Tell us about a tyre'), kind: Kind.dark, full: true, onTap: () => Go.to(context, '/help?topic=Warranty')),
          H2(t('Small habits, long life'), size: 28, padding: const EdgeInsets.fromLTRB(4, 26, 4, 12)),
          Cols(wide ? 4 : 2, [
            for (final (i, (pic, a, b, col)) in const [
              ('i-check', 'Pressure when cold', 'Once a month, before you drive. The right number is in the car’s handbook.', C.white),
              ('i-compare', 'Swap front and back', 'Every six months, so all four wear alike.', C.cream),
              ('i-tools', 'Straight wheels', 'If the car pulls to one side, have it measured.', C.blush),
              ('i-tape', 'Watch the wear bars', 'Level with the tread means it is time.', C.mint),
            ].indexed)
              Reveal(delay: i * 60, turn: i.isEven ? -.05 : .05, child: Tile(bg: col, height: MediaQuery.sizeOf(context).width < 360 ? 244 : 214, padding: const EdgeInsets.fromLTRB(15, 12, 12, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Live(builder: (_, k) => AnimatedBuilder(animation: k, builder: (_, c) => Transform.translate(offset: Offset(0, -math.sin(k.value * 2 + i).abs() * 7), child: Transform.rotate(angle: math.sin(k.value * 1.6 + i) * .08, child: c)), child: Pic(pic, h: 74))), const Spacer(), Text(t(a), style: ts(18.5, w: 800, h: 1.08)), const SizedBox(height: 4), Text(t(b), style: ts(14.5, w: 550, h: 1.18))]))),
          ]),
          H2(t('Reminders'), size: 28, padding: const EdgeInsets.fromLTRB(4, 26, 4, 4)),
          Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 12), child: Text(t('Off until you switch them on. They show up on the home page.'), style: ts(15, c: C.mute))),
          for (final (i, (id, n, every, d, pic)) in _rem.indexed)
            Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: Reveal(
                    delay: i * 60,
                    child: Builder(builder: (_) {
                      final at = s.remind[id], isOn = at != null, gone = isOn ? (now - at) / 864e5 : 0.0, due = gone > d;
                      return Tile(
                          bg: due ? C.marigold : C.white, padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
                          child: Column(children: [
                            Tap(onTap: () { Feel.tick(); s.set((s) => s.remind = isOn ? ({...s.remind}..remove(id)) : {...s.remind, id: now}); }, label: '${t(n)}, ${t(every)}', checked: isOn, child: Row(children: [SizedBox(width: 62, child: Center(child: Pic(pic, h: 54))), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(n), style: ts(19, w: 750)), Text(!isOn ? t(every) : due ? t('Due now') : t('In {n} days', {'n': (d - gone).ceil()}), style: ts(15, w: due ? 750 : 450))])), Switch2(isOn)])),
                            if (isOn && !due) Padding(padding: const EdgeInsets.only(top: 10), child: ClipRRect(borderRadius: BorderRadius.circular(5), child: SizedBox(height: 9, child: Stack(fit: StackFit.expand, children: [const ColoredBox(color: Color(0x1F4B0D16)), Align(alignment: Alignment.centerLeft, child: Spring(from: 0, to: (1 - gone / d).clamp(.02, 1), spring: Springs.slow, builder: (_, v, _) => FractionallySizedBox(widthFactor: v.clamp(0, 1), heightFactor: 1, child: const ColoredBox(color: C.leaf))))])))),
                            if (due) Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [Expanded(child: Btn(t('Done today'), sm: true, kind: Kind.dark, full: true, onTap: () { Feel.bolt(); s.set((s) => s.remind = {...s.remind, id: now}); })), if (id != 'pressure') ...[const SizedBox(width: gap), Expanded(child: Btn(t('Book it'), sm: true, kind: Kind.cream, full: true, onTap: () => Go.to(context, '/service')))]])),
                          ]));
                    }))),
        ]);
      });
}

/// One warranty as a card in the brand's colour, with a seal that turns and the time that is left.
class _WarrantyCard extends StatelessWidget {
  final Tyre tyre;
  final int qty;
  final DateTime from;
  final String order, seller;
  final bool sample, open;
  final VoidCallback? onTap;
  const _WarrantyCard({required this.tyre, required this.qty, required this.from, this.order = '', this.seller = '', this.sample = false, required this.open, this.onTap});
  @override
  Widget build(BuildContext context) {
    final x = tyre, bg = C.brand(x.brand), ink = C.ink(bg), end = DateTime(from.year + x.warranty, from.month, from.day), left = (end.difference(DateTime.now()).inDays / math.max(1, end.difference(from).inDays)).clamp(0.0, 1.0), till = t('Warranty until {d}', {'d': '${dayMonth(end)} ${end.year}'});
    return Padding(
        padding: const EdgeInsets.only(bottom: gap),
        child: Tile(
            bg: bg, padding: const EdgeInsets.fromLTRB(20, 15, 14, 17), pattern: .08, onTap: onTap, label: '${x.name}, $till',
            child: DefaultTextStyle(
                style: ts(16, c: ink),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [Logo(h: 24, ink: ink, tyre: bg == C.red ? C.maroon : C.marigold), const Spacer(), if (sample) Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4), decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(10)), child: Text(t('Sample'), style: ts(15, w: 750, c: C.maroon)))]),
                  const SizedBox(height: 10),
                  Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.maker.name, style: ts(16, w: 700, c: ink)), Text(x.name, style: ts(29, w: 800, c: ink, h: 1.08)), const SizedBox(height: 5), Text('$qty × ${x.size}'), Text(till, style: ts(16, w: 750, c: ink))])), Spring(to: open ? math.pi * 2 : 0, spring: Springs.slow, builder: (_, v, k) => Transform.rotate(angle: v, child: k), child: TyrePic(x.img, h: 112, lift: x.img == 'tyre-mrf'))]),
                  const SizedBox(height: 12),
                  ClipRRect(borderRadius: BorderRadius.circular(5), child: SizedBox(height: 9, child: Stack(fit: StackFit.expand, children: [ColoredBox(color: ink.withValues(alpha: .22)), Align(alignment: Alignment.centerLeft, child: Spring(from: 0, to: left, spring: Springs.slow, delay: const Duration(milliseconds: 350), builder: (_, v, _) => FractionallySizedBox(widthFactor: v.clamp(0, 1), heightFactor: 1, child: ColoredBox(color: ink))))]))),
                  const SizedBox(height: 5),
                  Text(t('{n} years from the maker', {'n': x.warranty}), style: ts(15, w: 650, c: ink)),
                  AnimatedSize(duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: !open ? const SizedBox(width: double.infinity) : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Dash(c: ink)), Text('${t('Order')} $order\n${t('Service partner')}, ${t(seller)}'), const SizedBox(height: 6), Text(t('Covers making faults. Cuts, punctures and normal wear are not covered. The maker decides each claim.')), const SizedBox(height: 12), Btn(t('Ask for a claim'), sm: true, kind: Kind.cream, full: true, onTap: () => Go.to(context, '/help?order=$order&topic=Warranty'))])),
                ]))));
  }
}

/// Three steps of a claim. A tyre rolls from one to the next.
class _ClaimRoad extends StatelessWidget {
  const _ClaimRoad();
  static const steps = [('i-help', 'You tell us', 'A photo and a few words are enough to start.'), ('i-check', 'We look at the tyre', 'Take it to the service partner, or keep it on the vehicle.'), ('i-care', 'The maker decides', 'We send it in and tell you the answer.')];
  @override
  Widget build(BuildContext context) => Tile(
      bg: C.cream, padding: const EdgeInsets.fromLTRB(14, 18, 16, 18),
      child: Stack(children: [
        Positioned(left: 25, top: 26, bottom: 26, width: 8, child: DecoratedBox(decoration: BoxDecoration(color: const Color(0x334B0D16), borderRadius: BorderRadius.circular(4)))),
        Positioned.fill(child: Live(builder: (_, k) => AnimatedBuilder(animation: k, child: const Pic('tyre-side', w: 34, h: 34, cache: 110), builder: (_, c) { final q = calm() ? 0.0 : (k.value % 5.4) / 5.4, y = ease(seg(q, .1, .35)) + ease(seg(q, .5, .75)) - 1; return Align(alignment: Alignment(-1, y * .8), child: Opacity(opacity: 1 - seg(q, .92, 1), child: Transform.translate(offset: const Offset(12, 0), child: Transform.rotate(angle: y * 9, child: c)))); }))),
        Column(children: [for (final (i, (pic, a, b)) in steps.indexed) SizedBox(height: MediaQuery.sizeOf(context).width < 360 ? 122 : 84, child: Row(children: [const SizedBox(width: 62), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${i + 1}. ${t(a)}', style: ts(20, w: 800, h: 1.1)), const SizedBox(height: 2), Text(t(b), style: ts(15.5, w: 550, h: 1.18))])), const SizedBox(width: 8), Pic(pic, h: 58)]))]),
      ]));
}

/// ------------------------------------------------------------------ Tell a friend
class Refer extends StatefulWidget {
  const Refer({super.key});
  @override
  State<Refer> createState() => _ReferState();
}

class _ReferState extends State<Refer> {
  final box = GlobalKey();
  @override
  void initState() {
    super.initState();
    if (store.refer.isEmpty && !online) WidgetsBinding.instance.addPostFrameCallback((_) => store.set((s) => s.refer = uid('TY')));
  }

  Future<void> _share() async {
    Feel.bolt();
    final r = box.currentContext?.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(ShareParams(text: t('I get my tyres from Tyre It in Jhansi. Real tyres, fitted right. Use my code {c}.', {'c': store.refer}), sharePositionOrigin: r == null ? null : r.localToGlobal(Offset.zero) & r.size));
    } catch (_) {
      if (mounted) toast(context, t('Sharing is not available here. Your code is {c}', {'c': store.refer}));
    }
  }

  Offset tilt = Offset.zero;
  void _copy() {
    Clipboard.setData(ClipboardData(text: store.refer));
    Feel.play('stamp', .45);
    toast(context, t('Code copied'));
  }

  @override
  Widget build(BuildContext context) => Watch((context, s) => Page2(bg: C.red, pattern: .1, maxWidth: 560, header: Top(t('Tell a friend')), bar: KeyedSubtree(key: box, child: s.refer.isEmpty ? Btn(t('Sign in to get your code'), kind: Kind.cream, full: true, onTap: () => Go.to(context, '/login')) : Btn(t('Share my code'), icon: 'share', kind: Kind.cream, full: true, onTap: _share)), children: [
        Shout(t('Good tyres. Pass it on.'), size: 54, c: C.butter),
        const SizedBox(height: 4),
        const SizedBox(height: 176, child: HelpScene(3)),
        // The ticket hangs from the gift and leans to the finger
        GestureDetector(
            onPanUpdate: (d) => setState(() => tilt = Offset((tilt.dx + d.delta.dx / 160).clamp(-1, 1), (tilt.dy + d.delta.dy / 160).clamp(-1, 1))), onPanEnd: (_) => setState(() => tilt = Offset.zero), onPanCancel: () => setState(() => tilt = Offset.zero),
            child: Spring(
                from: 1, to: 0, spring: Springs.drop, builder: (_, v, k) => Transform.translate(offset: Offset(0, v * 360), child: Transform.rotate(angle: -.03 + v * .2, child: k)),
                child: Spring(
                    to: tilt.dx, spring: Springs.soft,
                    builder: (_, x, k) => Spring(to: tilt.dy, spring: Springs.soft, builder: (_, y, k) => Transform(alignment: Alignment.center, transform: Matrix4.identity()..setEntry(3, 2, .0013)..rotateY(x * .5)..rotateX(-y * .4), child: k), child: k),
                    child: ClipPath(
                        clipper: _Ticket(),
                        child: Stack(children: [
                          Container(
                              color: C.butter, padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
                              child: Column(children: [
                                const Logo(h: 40),
                                const SizedBox(height: 12),
                                Text(t('Your code'), style: ts(17, w: 700, c: C.maroon)),
                                Tap(onTap: _copy, label: '${t('Copy the code')} ${s.refer}', child: FittedBox(child: Text(s.refer, style: ts(54, w: 800, ls: .05, c: C.maroon)))),
                                Text(t('Tap it to copy'), style: ts(15, w: 600, c: C.mute)),
                                const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Dash(c: C.maroon)),
                                Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final b in ['ceat', 'apollo', 'jk']) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: TyrePic('tyre-$b', h: 78))]),
                              ])),
                          // A light runs over the paper now and then
                          Positioned.fill(child: IgnorePointer(child: Live(builder: (_, k) => CustomPaint(painter: _Glint(k))))),
                        ]))))),
        const SizedBox(height: 26),
        for (final (i, (pic, a, b)) in const [('i-refer', 'Send the code', 'On WhatsApp, by message, any way you like.'), ('i-home', 'Your friend comes by', 'They tell the service partner the code.'), ('i-care', 'Both are remembered', 'The reward will be announced before launch.')].indexed)
          Reveal(from: Offset(i.isEven ? -80 : 80, 20), delay: i * 70, child: Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: const Color(0xFFB81F12), r: 24, padding: const EdgeInsets.fromLTRB(14, 12, 16, 12), child: Row(children: [Pic(pic, h: 58), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${i + 1}. ${t(a)}', style: ts(20, w: 800, c: C.butter, h: 1.1)), const SizedBox(height: 2), Text(t(b), style: ts(16, w: 550, c: C.white, h: 1.2))]))])))),
      ]));
}

class _Glint extends CustomPainter {
  final ValueListenable<double> k;
  _Glint(this.k) : super(repaint: k);
  @override
  void paint(Canvas c, Size s) {
    final f = seg(k.value % 4, 1, 1.9);
    if (f <= 0 || f >= 1 || calm()) return;
    final x = -80 + f * (s.width + 160);
    c.drawPath(Path()..addPolygon([Offset(x + 40, 0), Offset(x + 90, 0), Offset(x + 20, s.height), Offset(x - 30, s.height)], true), Paint()..color = const Color(0x66FFFFFF));
  }

  @override
  bool shouldRepaint(_Glint o) => false;
}

class _Ticket extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path.combine(PathOperation.difference, Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(rad))), Path()
    ..addOval(Rect.fromCircle(center: Offset(0, s.height * .56), radius: 15))
    ..addOval(Rect.fromCircle(center: Offset(s.width, s.height * .56), radius: 15)));
  @override
  bool shouldReclip(_) => false;
}

/// A road that leads nowhere.
class Lost extends StatelessWidget {
  const Lost({super.key});
  @override
  Widget build(BuildContext context) => Page2(bg: C.marigold, pattern: .07, header: const Top(''), children: [
        const SizedBox(height: 40),
        Center(child: Clock(builder: (_, k) => Transform.rotate(angle: math.sin(k * 1.6) * .07, child: const Doodle('look', w: 210)))),
        const SizedBox(height: 24),
        Shout(t('Wrong turn'), size: 54, align: TextAlign.center),
        const SizedBox(height: 10),
        Text(t('This page does not exist.'), textAlign: TextAlign.center),
        const SizedBox(height: 22),
        Center(child: Btn(t('Take me home'), kind: Kind.dark, onTap: () => Go.to(context, '/'))),
      ]);
}
