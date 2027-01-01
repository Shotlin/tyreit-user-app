import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/vehicles.dart';
import '../ui/contact.dart';
import '../data/partners.dart';
import '../core/actions.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/live.dart';
import '../data/api.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import '../ui/art.dart';
import '../ui/cards.dart';
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/logo.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';

typedef Look = ({Color bg, String title, String who, String? ride});
Look look(Service s) => switch (s) {
      Service.showroom => (bg: C.red, title: 'Delivery at the service partner', who: 'fitter-roll', ride: null),
      Service.pickup => (bg: C.marigold, title: 'Pickup and drop', who: 'driver-solo', ride: 'car-34'),
      Service.delivery => (bg: C.mint, title: 'Send me the tyres', who: 'courier-solo', ride: 'van'),
    };

/// The people of each service, in layers: ride behind, person in front.
class Crew extends StatelessWidget {
  final Service s;
  final double h;
  const Crew(this.s, {super.key, required this.h});
  @override
  Widget build(BuildContext context) {
    final l = look(s);
    return SizedBox(
        height: h, width: h * (l.ride == null ? .92 : 1.3),
        child: Stack(clipBehavior: Clip.none, children: [
          if (l.ride != null) Positioned(right: h * .16, bottom: 0, child: Spring(from: -160, to: 0, spring: Springs.slow, builder: (_, x, k) => Transform.translate(offset: Offset(x, 0), child: k), child: l.ride == 'van' ? Van(w: h * 1.14) : Pic(l.ride!, w: h * 1.14, cache: 700))),
          Positioned(right: 0, bottom: 0, child: Spring(from: 130, to: 0, spring: Springs.soft, delay: const Duration(milliseconds: 90), builder: (_, x, k) => Transform.translate(offset: Offset(x, 0), child: k), child: Pic(l.who, h: h * (l.ride == null ? 1 : .98), cache: s == Service.showroom ? 600 : 260))),
        ]));
  }
}

/// ------------------------------------------------------------------ Cart
class Cart extends StatelessWidget {
  const Cart({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final n = s.cartCount, total = s.cart.fold(0, (a, l) => a + l.qty * tyreBySku(l.sku).price), warn = cartWarnings(s), out = soldOut(s), sizes = warn.any((w) => w.id == 'size'), wide = isWide(context);
        void drop(String sku) {
          final was = s.cart;
          Feel.thud();
          s.setQty(sku, 0);
          toast(context, t('{x} removed', {'x': tyreBySku(sku).name}), t('Undo'), () => s.set((s) => s.cart = was));
        }

        if (s.cart.isEmpty) {
          return Page2(bg: C.blush, pattern: .06, header: Top(t('Cart')), children: [
            const SizedBox(height: 50),
            Center(child: Clock(builder: (_, k) => Transform.translate(offset: Offset(math.sin(k * 2.4) * 9, 0), child: const Doodle('trolley', w: 240)))),
            const SizedBox(height: 26),
            Shout(t('An empty road'), size: 50, align: TextAlign.center),
            const SizedBox(height: 12),
            Text(t('Pick your tyres and they will roll in here.'), textAlign: TextAlign.center),
            const SizedBox(height: 22),
            Center(child: Btn(t('Go to the shop'), onTap: () => Go.to(context, '/shop'))),
          ]);
        }
        final road = Tile(
            bg: C.marigold, padding: const EdgeInsets.only(top: 18), pattern: .07,
            child: Column(children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: Text(nTyres(n), style: ts(30, w: 800))), Flexible(child: Align(alignment: Alignment.centerRight, heightFactor: 1, child: Price(total, size: 36)))])),
              TyreRoad(n, h: wide ? 230 : 150),
            ]));
        return Page2(
            header: Top(t('Cart')), side: road,
            bar: Row(children: [
              Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Price(total, size: 26), Text(t('tyres only'), style: ts(14, c: C.mute))])),
              const SizedBox(width: 10),
              Expanded(flex: 4, child: Btn(out ? t('Remove what is sold out') : sizes ? t('Keep one size only') : t('Choose how to get it'), full: true, onTap: out || sizes ? null : () => Go.to(context, '/checkout'))),
            ]),
            children: [
              for (final w in warn)
                Padding(
                    padding: const EdgeInsets.only(top: gap),
                    child: Semantics(container: true, liveRegion: true, child: Reveal(child: Tile(bg: w.id == 'stock' || w.id == 'mix' ? C.cream : C.red, r: 22, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), child: Row(children: [Ico(w.id == 'stock' ? 'clock' : 'help'), const SizedBox(width: 12), Expanded(child: Text(t(w.text, w.vars), style: ts(16, w: 700)))]))))),
              for (final g in bySeller(s.cart)) ...[
                Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 8), child: Text(t('From the service partner, {a}', {'a': t(partnerById(g.seller).area)}), style: ts(15, w: 700))),
                for (final l in g.lines) Padding(key: ValueKey(l.sku), padding: const EdgeInsets.only(bottom: gap), child: _Row(l, onDrop: () => drop(l.sku))),
              ],
              if (saved(s.cart) > 0) Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 0), child: Tile(bg: C.mint, r: 22, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), child: Text(t('You save {p} on M.R.P.', {'p': rupee(saved(s.cart))}), style: ts(19, w: 800)))),
              Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 0), child: Text(t('Prices include GST. Fitting or delivery is added in the next step, before you pay. Change or return is free. For a change of size you pay only the price difference.'), style: ts(15, c: C.mute))),
            ]);
      });
}

class _Row extends StatelessWidget {
  final Line l;
  final VoidCallback onDrop;
  const _Row(this.l, {required this.onDrop});
  @override
  Widget build(BuildContext context) {
    final x = tyreBySku(l.sku), max = l.qty >= maxOf(l.sku);
    return Dismissible(
        key: ValueKey('d${l.sku}'), direction: DismissDirection.endToStart, onDismissed: (_) => onDrop(),
        background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 26), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(rad)), child: const Ico('bin', c: C.white)),
        child: Tile(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              SizedBox(width: 92, child: Tile(bg: C.card(x.brand), r: 20, padding: EdgeInsets.zero, height: 116, onTap: () => Go.to(context, '/tyre/${x.sku}'), label: t('Open {x}', {'x': x.name}), child: Center(child: Spring(key: ValueKey(l.qty), from: .4, to: 0, spring: Springs.pop, builder: (_, v, k) => Transform.rotate(angle: v, child: k), child: TyrePic(x.img, h: 92, lift: x.img == 'tyre-mrf'))))),
              const SizedBox(width: 13),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Padding(padding: const EdgeInsets.only(top: 5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.name, style: ts(20, w: 800, h: 1.1)), Text('${x.maker.name}, ${x.size}', style: ts(15, c: C.mute)), if (!x.isNew) Text(t(x.name), style: ts(15, w: 700, c: C.redDeep)), if (l.car != null && l.car != store.car && lineCar(store, l) != null) Text(t('For your {car}', {'car': vehicleById(lineCar(store, l)!.vehicle).model}), style: ts(15, w: 700, c: C.leaf)), Mrp(x, qty: l.qty, size: 13.5, c: C.mute), if (x.stock != Stock.inStock) Text(stockText(x), style: ts(15, w: 700, c: C.redDeep))]))),
                  IcoBtn('bin', label: t('Remove {x}', {'x': x.name}), s: 44, bg: Colors.transparent, onTap: onDrop),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  Container(decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(16)), child: Row(children: [IcoBtn('minus', label: t('One less'), s: 44, bg: Colors.transparent, onTap: () { Feel.tick(); l.qty == 1 ? onDrop() : store.setQty(l.sku, l.qty - 1); }), SizedBox(width: 22, child: Semantics(container: true, liveRegion: true, child: Text('${l.qty}', textAlign: TextAlign.center, style: ts(19, w: 800)))), Opacity(opacity: max ? .35 : 1, child: IcoBtn('plus', label: t('One more'), s: 44, bg: Colors.transparent, onTap: max ? null : () { Feel.tick(); store.setQty(l.sku, l.qty + 1); }))])),
                  const SizedBox(width: 8),
                  Expanded(child: Align(alignment: Alignment.centerRight, child: Price(x.price * l.qty, size: 20))),
                  const SizedBox(width: 6),
                ]),
              ])),
            ])));
  }
}

/// ------------------------------------------------------------------ Shared pieces
class BillRows extends StatelessWidget {
  final Bill b;
  const BillRows(this.b, {super.key});
  Widget _r(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Expanded(child: Text(k, style: ts(16))), const SizedBox(width: 12), Text(v, style: ts(17, w: 700))]));
  @override
  Widget build(BuildContext context) => Column(children: [
        _r(t('Tyres'), rupee(b.tyres)),
        if (b.fittingFree) _r(t('Fitting'), t('Free')) else if (b.fitting > 0) _r(t('Fitting'), rupee(b.fitting)),
        if (b.extras > 0) _r(t('Extras'), rupee(b.extras)),
        if (b.fee > 0) _r(t('Pickup or delivery'), rupee(b.fee)),
        _r(t('GST'), t('Included')),
        const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Dash()),
        Row(children: [Expanded(child: Text(t('Total'), style: ts(21, w: 800))), Num(b.total, style: ts(25, w: 800, c: DefaultTextStyle.of(context).style.color))]),
      ]);
}

class Dash extends StatelessWidget {
  final Color c;
  const Dash({super.key, this.c = const Color(0x664B0D16)});
  @override
  Widget build(BuildContext context) => SizedBox(height: 2, child: CustomPaint(size: Size.infinite, painter: _DashP(c)));
}

class _DashP extends CustomPainter {
  final Color c;
  _DashP(this.c);
  @override
  void paint(Canvas k, Size s) {
    for (var x = 0.0; x < s.width; x += 13) {
      k.drawRect(Rect.fromLTWH(x, 0, 8, 2), Paint()..color = c);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class AddressForm extends StatefulWidget {
  final Address? start;
  final ValueChanged<Address> onSave;
  const AddressForm({super.key, this.start, required this.onSave});
  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  late String label = widget.start?.label ?? 'Home';
  late final name = TextEditingController(text: widget.start?.name ?? store.user?.name ?? ''), phone = TextEditingController(text: widget.start?.phone ?? store.user?.phone ?? ''), line = TextEditingController(text: widget.start?.line ?? ''), pin = TextEditingController(text: widget.start?.pin ?? store.pin);
  bool bad = false, finding = false;
  late String? map = widget.start?.map;
  late String? area = widget.start == null ? null : localityOf(widget.start!.pin)?.name;

  void _area(Locality l) {
    Feel.tick();
    setState(() {
      area = l.name;
      pin.text = l.pin;
    });
  }

  Future<void> _here() async {
    setState(() => finding = true);
    final at = await whereAmI(context);
    if (!mounted) return;
    setState(() => finding = false);
    if (at == null) return;
    map = mapLink(at.lat, at.lng);
    final l = nearestLocality(at.lat, at.lng);
    _area(l);
    if (kmBetween(at.lat, at.lng, l.lat, l.lng) > 8) toast(context, t('You seem to be outside the areas we serve. Check the area and PIN.'));
  }

  @override
  void dispose() {
    for (final c in [name, phone, line, pin]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = [name.text.trim().length < 2 ? t('Who should we ask for?') : null, !isPhone(phone.text) ? t('Enter a 10 digit mobile number') : null, line.text.trim().length < 8 ? t('House, street and landmark, please') : null, zones[pin.text] == null ? t('We do not serve this PIN yet') : null];
    void up(String _) => setState(() {});
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: gap, runSpacing: gap, children: [for (final l in ['Home', 'Work', 'Other']) Chip2(t(l), on: label == l, radio: true, onTap: () { Feel.tick(); setState(() => label = l); })]),
      Field(t('Name'), name, fill: const [AutofillHints.name], max: 40, error: bad ? e[0] : null, onChanged: up),
      Field(t('Mobile number'), phone, digits: true, max: 10, fill: const [AutofillHints.telephoneNumberNational], error: bad ? e[1] : null, onChanged: up),
      Field(t('Address'), line, fill: const [AutofillHints.fullStreetAddress], max: 160, error: bad ? e[2] : null, onChanged: up),
      Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 8), child: Text(t('Your area'), style: ts(15, w: 700))),
      SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, children: [for (final l in localities) Padding(padding: const EdgeInsets.only(right: 6), child: Chip2(t(l.name), on: area == l.name, radio: true, onTap: () => _area(l)))])),
      const SizedBox(height: 10),
      Btn(finding ? t('Finding you…') : map != null ? t('Location added. Tap to update') : t('Use my current location'), sm: true, full: true, kind: Kind.soft, icon: 'pin', onTap: finding ? null : _here),
      Field(t('PIN code'), pin, digits: true, max: 6, fill: const [AutofillHints.postalCode], error: bad ? e[3] : null, onChanged: (_) => setState(() => area = null)),
      const SizedBox(height: 18),
      Btn(t('Save address'), full: true, onTap: () {
        if (e.any((x) => x != null)) {
          Feel.no();
          return setState(() => bad = true);
        }
        Feel.bolt();
        widget.onSave(Address(id: widget.start?.id ?? uid('ad'), label: label, name: name.text.trim(), phone: phone.text, line: line.text.trim(), pin: pin.text, map: map));
      }),
    ]);
  }
}

bool isPhone(String s) => RegExp(r'^[6-9]\d{9}$').hasMatch(s);

/// Day chips, then a tyre you turn to the hour.
class SlotPick extends StatelessWidget {
  final String date, slot;
  final Service service;
  final List<DateTime> from;
  final void Function(String date, String slot) on;
  final Color ring;
  const SlotPick({super.key, required this.date, required this.slot, required this.service, required this.from, required this.on, this.ring = const Color(0x1F4B0D16)});
  @override
  Widget build(BuildContext context) {
    final del = service == Service.delivery, free = timesFor(service, date);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
          height: 86,
          child: ListView.separated(
              scrollDirection: Axis.horizontal, itemCount: from.length, separatorBuilder: (_, _) => const SizedBox(width: gap),
              itemBuilder: (_, i) {
                final k = dayKey(from[i]), a = k == date, f = timesFor(service, k);
                return Tap(onTap: () { Feel.tick(); if (f.isNotEmpty) on(k, f.contains(slot) ? slot : f.first); }, checked: a, radio: true, label: '${dayName(from[i], long: true)} ${dayMonth(from[i])}', child: AnimatedContainer(duration: const Duration(milliseconds: 220), width: 68, decoration: BoxDecoration(color: a ? C.maroon : const Color(0xE6FFFFFF), borderRadius: BorderRadius.circular(20)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(dayName(from[i]), style: ts(14, w: 650, c: a ? C.butter : C.maroon)), Text('${from[i].day}', style: ts(26, w: 800, c: a ? C.butter : C.maroon, h: 1.1))])));
              })),
      const SizedBox(height: 14),
      if (free.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(t('No times left on this day.'), textAlign: TextAlign.center, style: ts(18, w: 700)))
      else if (del)
        for (final w in free) Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: slot == w ? C.maroon : C.white, r: 20, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16), checked: slot == w, radio: true, label: slotText(w), onTap: () { Feel.tick(); on(date, w); }, child: Row(children: [Expanded(child: Text(slotText(w), style: ts(18, w: 700, c: slot == w ? C.butter : null))), if (slot == w) const Mark()])))
      else
        Center(child: LayoutBuilder(builder: (_, b) { final z = math.min(b.maxWidth, 330.0); return Dial(key: ValueKey(date), size: z, labels: [for (final x in free) x == asap ? t('Soonest') : x], value: math.max(0, free.indexOf(slot)), ring: ring, onChange: (i) => on(date, free[i]), center: IgnorePointer(child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(16)), child: Text(slot == asap ? t('Soonest') : slot, style: ts(27, w: 800, c: C.butter, h: 1))))); })),
    ]);
  }
}

/// A box that opens to the next question and folds to a one-line answer.
class _Step extends StatefulWidget {
  final bool on, done;
  final Color c;
  final String title, sum;
  final VoidCallback open;
  final Widget child;
  const _Step({super.key, required this.on, required this.done, required this.c, required this.title, this.sum = '', required this.open, required this.child});
  @override
  State<_Step> createState() => _StepState();
}

class _StepState extends State<_Step> {
  @override
  void didUpdateWidget(_Step o) {
    super.didUpdateWidget(o);
    if (widget.on && !o.on) {
      Future.delayed(const Duration(milliseconds: 360), () {
        if (mounted) Scrollable.ensureVisible(context, alignment: .02, duration: Duration(milliseconds: calm() ? 1 : 420), curve: Curves.easeOutCubic);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.on, can = on || widget.done;
    return Padding(
        padding: const EdgeInsets.only(bottom: gap),
        child: AnimatedOpacity(
            opacity: can ? 1 : .72, duration: const Duration(milliseconds: 200),
            child: Tile(
                bg: on ? widget.c : C.white, padding: EdgeInsets.zero,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Tap(squash: .99, onTap: can ? () { Feel.tick(); widget.open(); } : null, label: widget.title, expanded: on, child: Padding(padding: const EdgeInsets.fromLTRB(18, 17, 18, 17), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 240), style: ts(on ? 30 : 21, w: 800, h: 1.1, c: C.maroon), child: Text(widget.title)), if (!on && widget.done) Text(widget.sum, style: ts(16, w: 650))])), if (widget.done && !on) const Mark()]))),
                  AnimatedSize(duration: Duration(milliseconds: calm() ? 0 : 360), curve: Curves.easeOutBack, alignment: Alignment.topCenter, child: on ? Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), child: widget.child) : const SizedBox(width: double.infinity)),
                ]))));
  }
}

/// ------------------------------------------------------------------ Checkout
class Checkout extends StatefulWidget {
  const Checkout({super.key});
  @override
  State<Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> {
  int step = 0;
  bool busy = false, nudge = false;
  @override
  void initState() {
    super.initState();
    if (online) Remote.forgetTimes();
    final d = store.draft;
    if (store.cart.isNotEmpty && (d == null || !days(store).any((x) => dayKey(x) == d.date) || tooSoon(d.date, d.slot))) store.draft = makeDraft(store);
    // Pickup was chosen earlier and the cart has since gained a truck or loader tyre.
    if (store.draft?.service == Service.pickup && !_canCollect) store.draft = store.draft!.copy(service: Service.showroom);
  }

  bool get _canCollect => store.cart.every((l) => pickupFor(tyreBySku(l.sku).seg));

  void _up(Draft Function(Draft) f) => store.set((s) => s.draft = f(s.draft!));
  Future<void> _finish() async {
    final s = store;
    if (!s.draft!.agree) {
      Feel.no();
      return setState(() => nudge = true);
    }
    if (s.user == null) return Go.to(context, '/login');
    if (soldOut(s)) return Go.back(context);
    if (tooSoon(s.draft!.date, s.draft!.slot)) {
      Feel.no();
      toast(context, t('That time is now too close. Pick a later one.'));
      final k = dayKey(days(s).first);
      _up((d) => d.copy(date: k, slot: timesFor(d.service, k).firstOrNull ?? d.slot));
      return setState(() => step = s.draft!.service == Service.showroom ? 1 : 2);
    }
    setState(() => busy = true);
    try {
      if (online) {
        // The server decides whether the partner has to confirm stock before any money moves.
        final o = await Remote.hold();
        if (o.pay == Pay.hold && o.ask == null) {
          Remote.placed(o);
          if (mounted) Go.swap(context, '/order/${o.id}');
        } else if (mounted) {
          Go.to(context, '/pay');
        }
      } else if (needsCheck(s)) {
        await server(900);
        final o = place(Pay.hold, '');
        if (mounted) Go.swap(context, '/order/${o.id}');
      } else {
        await reserve();
        if (mounted) Go.to(context, '/pay');
      }
    } on Taken {
      if (mounted) _race();
    } on ApiError catch (e) {
      Remote.forgetTimes();
      if (mounted) {
        toast(context, t(apiSays(e)));
        setState(() {});
      }
    } on Offline {
      if (mounted) toast(context, t('No connection. Nothing was booked. Try again.'), t('Retry'), _finish);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _race() => sheet(context, t('Someone was faster'), (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Center(child: Doodle('run', w: 170)),
        const SizedBox(height: 14),
        Text(t('The last of these tyres was just taken. You have not paid anything. Try again, or pick another tyre in your size.')),
        const SizedBox(height: 18),
        Row(children: [Btn(t('Try again'), kind: Kind.soft, onTap: () { Navigator.pop(c); _finish(); }), const SizedBox(width: gap), Expanded(child: Btn(t('See other tyres'), full: true, onTap: () { Navigator.pop(c); Go.to(context, '/shop'); }))]),
      ]));
  void _addAddress() => sheet(context, t('New address'), (c) => AddressForm(onSave: (a) {
        store.set((s) {
          s.addresses = [...s.addresses, a];
          s.draft = s.draft!.copy(address: a.id);
        });
        Navigator.pop(c);
      }));
  void _helper() => sheet(context, t('Who hands over the car?'), (c) => _HelperForm((h) {
        _up((d) => h == null ? d.copy(noHelper: true) : d.copy(helper: h));
        Navigator.pop(c);
      }));
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final d = s.draft;
        if (s.cart.isEmpty || d == null) return Page2(header: Top(t('Checkout')), children: [const SizedBox(height: 60), Center(child: Shout(t('Your cart is empty'), size: 34, align: TextAlign.center)), const SizedBox(height: 18), Center(child: Btn(t('Go to the shop'), onTap: () => Go.to(context, '/shop')))]);
        final b = draftBill(s), check = needsCheck(s), date = fromKey(d.date), addr = s.addresses.where((a) => a.id == d.address).firstOrNull, sv = d.service, qty = s.cartCount, wide = isWide(context);
        bool okA(Address? a) => a != null && (sv == Service.pickup ? canPickup(a.pin) : deliveryRate(a.pin) != null);
        final steps = ['service', if (sv != Service.showroom) 'address', 'slot', if (sv != Service.delivery) 'extras', 'review'], at = steps[math.min(step, steps.length - 1)];
        bool done(String k) => step > steps.indexOf(k);
        void go(String k) => setState(() => step = steps.indexOf(k));
        void next() {
          Feel.bolt();
          setState(() => step = math.min(steps.length - 1, step + 1));
        }

        final review = at == 'review';
        return Page2(
            header: Top(t('Checkout'), actions: [Text(nTyres(qty), style: ts(16, w: 700)), const SizedBox(width: 6)]),
            side: wide ? Tile(bg: C.marigold, pattern: .07, padding: EdgeInsets.zero, child: Column(children: [TyreRoad(qty, h: 230), Container(color: C.white, padding: const EdgeInsets.all(20), child: BillRows(b))])) : null,
            bar: !review
                ? null
                : Spring(from: 1, to: 0, builder: (_, v, k) => Transform.translate(offset: Offset(0, v * 110), child: k), child: Row(children: [Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Price(b.total, size: 27), Text(check ? t('nothing to pay yet') : t('all included'), style: ts(14, c: C.mute))])), const SizedBox(width: 10), Expanded(flex: 4, child: Btn(busy ? t('Holding your tyres…') : s.user == null ? t('Log in to go on') : check ? t('Ask the service partner') : t('Hold my tyres'), full: true, onTap: busy ? null : _finish))])),
            children: [
              _Step(
                  key: const ValueKey('service'), on: at == 'service', done: done('service'), c: C.blush, title: t('How do you want it?'), sum: t(look(sv).title), open: () => go('service'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final k in Service.values) if (k != Service.pickup || _canCollect)
                      () {
                        final o = k == sv, l = look(k), p = switch (k) { Service.showroom => s.firstUsed ? t('Fitting {p}', {'p': rupee(fittingFor(s.cart))}) : t('First fitting free'), Service.pickup => t('{p} pickup and drop, plus fitting', {'p': rupee(Config.pickupFee)}), Service.delivery => t('From {p} a tyre, not fitted', {'p': rupee(Config.minPerTyre)}) }, bg = o ? l.bg : C.white;
                        return Padding(
                            padding: const EdgeInsets.only(bottom: gap),
                            child: Spring(
                                to: o ? 196 : 86, spring: Springs.soft,
                                builder: (_, h, _) => Tile(
                                    bg: bg, r: 24, height: h, padding: EdgeInsets.zero, checked: o, radio: true, label: '${t(l.title)}, $p',
                                    onTap: () {
                                      Feel.tick();
                                      _up((d) {
                                        final day = timesFor(k, d.date).isEmpty ? dayKey(days(s)[1]) : d.date, f = timesFor(k, day);
                                        return d.copy(service: k, date: day, slot: f.contains(d.slot) ? d.slot : f.first);
                                      });
                                    },
                                    child: Stack(clipBehavior: Clip.hardEdge, children: [
                                      if (o) Positioned(right: k == Service.showroom ? -22 : 4, bottom: 0, child: Crew(k, h: k == Service.showroom ? 172 : 160)),
                                      Positioned(left: 18, top: 15, right: o ? 120 : 18, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(l.title), style: ts(22, w: 800, c: C.ink(bg), h: 1.05)), const SizedBox(height: 3), ConstrainedBox(constraints: BoxConstraints(maxWidth: o ? 150 : 400), child: Text(p, style: ts(15, w: 600, c: C.ink(bg))))])),
                                      if (o) const Positioned(left: 16, bottom: 14, child: Mark(s: 30)),
                                    ]))));
                      }(),
                    const SizedBox(height: 6),
                    Btn(t('Next'), full: true, onTap: next),
                  ])),
              if (sv != Service.showroom)
                _Step(
                    key: const ValueKey('address'), on: at == 'address', done: done('address') && okA(addr), c: C.cream, title: sv == Service.pickup ? t('Where is the car?') : t('Where do they go?'), sum: addr == null ? '' : '${t(addr.label)}, ${addr.pin}', open: () => go('address'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (final a in s.addresses) Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: d.address == a.id ? C.maroon : C.white, r: 20, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), checked: d.address == a.id, radio: true, label: '${t(a.label)}, ${a.name}, ${a.line}, ${a.pin}', onTap: () { Feel.tick(); _up((d) => d.copy(address: a.id)); }, child: DefaultTextStyle(style: ts(15, c: d.address == a.id ? C.butter : C.maroon), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${t(a.label)}, ${a.name}', style: ts(18, w: 750, c: d.address == a.id ? C.butter : C.maroon)), Text('${a.line}, ${a.pin}'), if (!okA(a)) Text(sv == Service.pickup ? t('Too far for pickup') : t('Outside our delivery area'), style: ts(15, w: 750, c: d.address == a.id ? C.marigold : C.redDeep))])))),
                      Btn(t('Add an address'), icon: 'plus', kind: Kind.soft, full: true, onTap: _addAddress),
                      if (sv == Service.pickup) Padding(padding: const EdgeInsets.fromLTRB(4, 10, 4, 0), child: Text(t('Pickup is only within {n} km of a service partner.', {'n': Config.pickupMaxKm}), style: ts(15, w: 650))),
                      const SizedBox(height: gap),
                      ShareLocation(partnerFor(tyreBySku(s.cart.first.sku).seg, addr?.pin ?? s.pin), note: sv == Service.pickup ? 'Please collect my vehicle from here.' : 'Please deliver here.'),
                      if (sv == Service.pickup) Tap(onTap: _helper, child: Container(constraints: const BoxConstraints(minHeight: 48), alignment: Alignment.center, child: Text(d.helper != null ? t('{n} will hand over the car', {'n': d.helper!.name}) : t('Someone else will hand over the car'), style: ts(16, w: 700).copyWith(decoration: TextDecoration.underline)))),
                      const SizedBox(height: 8),
                      Btn(t('Next'), full: true, onTap: okA(addr) ? next : null),
                    ])),
              _Step(
                  key: const ValueKey('slot'), on: at == 'slot', done: done('slot'), c: C.marigold, title: t('When?'), sum: '${dayName(date, long: true)} ${dayMonth(date)}, ${slotText(d.slot)}', open: () => go('slot'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (check) Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 12), child: Text(t('One tyre needs a stock check, so the first day is later.'), style: ts(15, w: 700))),
                    SlotPick(date: d.date, slot: d.slot, service: sv, from: days(s), on: (a, b) => _up((d) => d.copy(date: a, slot: b))),
                    const SizedBox(height: 14),
                    Btn(d.slot == asap ? t('Today, as soon as possible') : t('{d} at {s}', {'d': dayName(date, long: true), 's': d.slot}), full: true, onTap: next),
                  ])),
              if (sv != Service.delivery)
                _Step(
                    key: const ValueKey('extras'), on: at == 'extras', done: done('extras'), c: C.blush, title: t('Anything else?'), sum: d.extras.isEmpty ? t('No extras') : extras.where((x) => d.extras.contains(x.id)).map((x) => t(x.name)).join(', '), open: () => go('extras'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 12), child: Text(t('All optional. Your tyres are fitted either way.'), style: ts(15))),
                      for (final x in extras) Padding(padding: const EdgeInsets.only(bottom: gap), child: ExtraTile(x, on: d.extras.contains(x.id), onTap: () => _up((d) => d.copy(extras: d.extras.contains(x.id) ? ([...d.extras]..remove(x.id)) : [...d.extras, x.id])))),
                      const SizedBox(height: 6),
                      Btn(d.extras.isEmpty ? t('No extras, go on') : t('Next'), full: true, onTap: next),
                    ])),
              _Step(
                  key: const ValueKey('review'), on: review, done: false, c: C.white, title: t('Check it once'), open: () {},
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final l in s.cart) Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 4), child: Row(children: [TyrePic(tyreBySku(l.sku).img, h: 58), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${l.qty} × ${tyreBySku(l.sku).name}', style: ts(18, w: 750)), Text(tyreBySku(l.sku).size, style: ts(15, c: C.mute))])), Text(rupee(tyreBySku(l.sku).price * l.qty), style: ts(17, w: 700))])),
                    const Padding(padding: EdgeInsets.fromLTRB(4, 8, 4, 4), child: Dash()),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: BillRows(b)),
                    const SizedBox(height: 14),
                    TweenAnimationBuilder(
                        key: ValueKey('$nudge${d.agree}'), tween: Tween(begin: nudge && !d.agree ? 1.0 : 0.0, end: 0.0), duration: const Duration(milliseconds: 380), builder: (_, k, c) => Transform.translate(offset: Offset(math.sin(k * 18) * 9 * k, 0), child: c),
                        child: Tile(bg: nudge && !d.agree ? C.blush : C.butter, r: 18, padding: const EdgeInsets.all(13), checked: d.agree, label: t('I agree to the terms. Free cancellation until the tyres are ready. Free change or return within 7 days; a change of size costs the price difference.'), onTap: () { Feel.tick(); _up((d) => d.copy(agree: !d.agree)); }, child: Row(children: [_Box(d.agree), const SizedBox(width: 12), Expanded(child: Text(t('I agree to the terms. Free cancellation until the tyres are ready. Free change or return within 7 days; a change of size costs the price difference.'), style: ts(15)))]))),
                    if (nudge && !d.agree) Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 0), child: Semantics(container: true, liveRegion: true, child: Text(t('Tick this to go on'), style: ts(15, w: 700, c: C.redDeep)))),
                  ])),
            ]);
      });
}

class _Box extends StatelessWidget {
  final bool on;
  const _Box(this.on);
  @override
  Widget build(BuildContext context) => on ? const Mark(s: 28) : Container(width: 28, height: 28, decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: C.maroon, width: 3)));
}

class ExtraTile extends StatelessWidget {
  final Extra x;
  final bool on;
  final VoidCallback onTap;
  const ExtraTile(this.x, {super.key, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => Tile(
      bg: on ? C.maroon : C.white, r: 20, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), checked: on, label: '${t(x.name)}, ${rupee(x.price)} ${x.perTyre ? t('a tyre') : t('the car')}',
      onTap: () { on ? Feel.tick() : Feel.bolt(); onTap(); },
      child: DefaultTextStyle(style: ts(15, c: on ? C.butter : C.maroon), child: Row(children: [Spring(to: on ? 1 : 0, spring: Springs.pop, builder: (_, v, k) => Transform.rotate(angle: math.sin(v * math.pi * 2) * .3, child: Transform.scale(scale: 1 + v * .08, child: k)), child: SizedBox(width: 46, child: Pic(switch (x.id) { 'balancing' => 'i-service', 'alignment' => 'i-tools', _ => 'i-check' }, h: 46))), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(x.name), style: ts(18, w: 750, c: on ? C.butter : C.maroon)), Text(t(x.why))])), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(rupee(x.price), style: ts(18, w: 750, c: on ? C.butter : C.maroon)), Text(x.perTyre ? t('a tyre') : t('the car'))]), const SizedBox(width: 12), _Box(on)])));
}

class _HelperForm extends StatefulWidget {
  final void Function(Helper?) onSave;
  const _HelperForm(this.onSave);
  @override
  State<_HelperForm> createState() => _HelperFormState();
}

class _HelperFormState extends State<_HelperForm> {
  final n = TextEditingController(text: store.draft?.helper?.name), p = TextEditingController(text: store.draft?.helper?.phone);
  @override
  void dispose() {
    n.dispose();
    p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t('Our driver gives the car back only against the code we send you.'), style: ts(15, c: C.mute)),
        Field(t('Name'), n, max: 40, onChanged: (_) => setState(() {})),
        Field(t('Mobile number'), p, digits: true, max: 10, onChanged: (_) => setState(() {})),
        const SizedBox(height: 18),
        Row(children: [Btn(t('I will be there'), kind: Kind.soft, onTap: () => widget.onSave(null)), const SizedBox(width: gap), Expanded(child: Btn(t('Save'), full: true, onTap: n.text.trim().length > 1 && isPhone(p.text) ? () => widget.onSave((name: n.text.trim(), phone: p.text)) : null))]),
      ]);
}

/// ------------------------------------------------------------------ Pay: roll the tyre along the road
const _methods = [('upi', 'UPI', 'Any UPI app', 'phone'), ('card', 'Card', 'Debit or credit', 'doc'), ('net', 'Net banking', 'All major banks', 'globe')];

class PayPage extends StatefulWidget {
  final String? id;
  const PayPage({super.key, this.id});
  @override
  State<PayPage> createState() => _PayPageState();
}

class _PayPageState extends State<PayPage> {
  String m = 'upi', st = 'pick';
  int k = 0;
  late final Timer tm = Timer.periodic(const Duration(seconds: 1), (_) {
    if (mounted) setState(() {});
  });
  late final int total = online ? _due : widget.id != null ? store.order(widget.id)?.bill.total ?? 0 : store.draft != null && store.cart.isNotEmpty ? draftBill(store).total : 0;
  /// What the server asks for: the held order, or what is still owed on a placed one.
  int get _due {
    final o = widget.id == null ? Remote.held : store.order(widget.id!);
    return o == null ? 0 : o.due > 0 ? o.due : o.bill.total;
  }

  @override
  void initState() {
    super.initState();
    tm.isActive;
  }

  @override
  void dispose() {
    tm.cancel();
    super.dispose();
  }

  Future<void> _pay() async {
    // Paying later than planned: keep the promise of at least 30 minutes from payment.
    final draft = store.draft;
    if (widget.id == null && draft != null && tooSoon(draft.date, draft.slot)) {
      toast(context, t('That time is now too close. Pick a later one.'));
      return Go.back(context);
    }
    final held = widget.id == null ? null : store.order(widget.id!);
    if (!online && held != null && tooSoon(held.date, held.slot)) {
      final k = dayKey(days(store).first), f = timesFor(held.service, k).first;
      patch(held.id, (o) => o.copy(date: k, slot: f));
      toast(context, t('Your time had passed. We moved it to {d}.', {'d': '${dayMonth(fromKey(k))}, ${slotText(f)}'}));
    }
    setState(() => st = 'work');
    Feel.play('roll', .4);
    if (online) {
      try {
        final done = await Remote.pay(widget.id == null ? Remote.held! : store.order(widget.id!)!, m);
        widget.id == null ? Remote.placed(done) : Remote.put(done);
        if (mounted) Go.swap(context, done.pay == Pay.paid && !done.mayPay ? '/done/${done.id}' : '/waiting/${done.id}');
      } on Offline {
        if (mounted) setState(() { st = 'offline'; k++; });
      } on ApiError catch (e) {
        if (!mounted) return;
        toast(context, t(apiSays(e)));
        if (e.code == 'HOLD_EXPIRED') store.set((s) => s.hold = null);
        setState(() { st = 'failed'; k++; });
      }
      return;
    }
    try {
      await server(1900);
      final r = store.bench.pay;
      if (r == Pay.failed) {
        Feel.no();
        if (mounted) setState(() { st = 'failed'; k++; });
        return;
      }
      var id = widget.id;
      if (id != null) {
        r == Pay.paid ? settle(id, true) : patch(id, (o) => o.copy(pay: Pay.pending, method: m));
      } else {
        id = place(r, m).id;
      }
      if (mounted) Go.swap(context, r == Pay.paid ? '/done/$id' : '/waiting/$id');
    } on Offline {
      if (mounted) setState(() { st = 'offline'; k++; });
    }
  }

  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final o = widget.id == null ? null : s.order(widget.id), hold = s.hold;
        if (total == 0 || (widget.id != null && o?.pay != Pay.hold && !(o?.mayPay ?? false) && st == 'pick')) return Page2(header: Top(t('Payment')), children: [const SizedBox(height: 60), Center(child: Shout(t('Nothing to pay'), size: 36)), const SizedBox(height: 18), Center(child: Btn(t('See my orders'), onTap: () => Go.to(context, '/orders')))]);
        final left = widget.id != null ? null : math.max(0, (((hold?.until ?? 0) - DateTime.now().millisecondsSinceEpoch) / 1000).ceil()), work = st == 'work', dead = widget.id == null && !work && (hold == null || left == 0 || hold.key != cartKey(s));
        return PopScope(
            canPop: !work,
            child: Page2(
                bg: C.maroon, pattern: .06, header: Top(t(online ? 'Test payment' : 'Payment')),
                bar: dead ? null : SizedBox(height: 80, child: work ? Semantics(container: true, liveRegion: true, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const ColorFiltered(colorFilter: brighter, child: Rolling(s: 56)), const SizedBox(width: 14), Text(t('Talking to your bank…'), style: ts(18, w: 700))])) : RoadSlide(key: ValueKey(k), label: t('Slide to pay {p}', {'p': rupee(total)}), onDone: _pay)),
                children: [
                  Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 4), child: Price(total, size: 72, c: C.butter)),
                  if (left != null && !dead) Padding(padding: const EdgeInsets.fromLTRB(6, 6, 6, 18), child: Row(children: [SizedBox(width: 44, height: 44, child: CustomPaint(painter: _Ring(left / (Config.holdMinutes * 60)))), const SizedBox(width: 12), Expanded(child: Text(t('Your tyres are held for {m}', {'m': '${left ~/ 60}:${'${left % 60}'.padLeft(2, '0')}'}), style: ts(18, w: 700, tab: true)))])),
                  if (dead)
                    Tile(bg: C.blush, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('The hold ran out'), style: ts(29, w: 800)), const SizedBox(height: 9), Text(t('Nothing was charged. Go back and hold them again.')), const SizedBox(height: 16), Btn(t('Back to checkout'), onTap: () => Go.back(context))]))
                  else ...[
                    if (st == 'failed' || st == 'offline') Semantics(container: true, liveRegion: true, child: Reveal(key: ValueKey(k), child: Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: C.red, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(st == 'failed' ? t('The payment did not go through') : t('No connection'), style: ts(23, w: 800)), const SizedBox(height: 6), Text(st == 'failed' ? t('Your cart is safe and your tyres are still held. If money left your account, the bank sends it back.') : t('Nothing was charged. Check your internet and slide again.'), style: ts(16))]))))),
                    for (var i = 0; i < 3; i++)
                      () {
                        final (id, n, d, ic) = _methods[i];
                        final a = m == id, fg = a ? C.maroon : C.butter;
                        return Padding(padding: const EdgeInsets.only(bottom: gap), child: Reveal(from: const Offset(90, 0), delay: i * 70, child: Tile(bg: a ? C.marigold : const Color(0x1FFFFFFF), r: 24, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17), checked: a, radio: true, label: '${t(n)}, ${t(d)}', onTap: work ? null : () { Feel.tick(); setState(() => m = id); }, child: Row(children: [Ico(ic, c: fg, s: 28), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(n), style: ts(21, w: 800, c: fg)), Text(t(d), style: ts(15, c: fg))])), if (a) const Mark(s: 30)]))));
                      }(),
                    Padding(padding: const EdgeInsets.fromLTRB(6, 12, 6, 0), child: Text(t(online ? 'Test payment: no money moves. Do not type real card or bank details.' : 'Demo payment: no money moves. In the live app this opens the payment gateway. We never see your card or UPI PIN.'), style: ts(15))),
                  ],
                ]));
      });
}

class _Ring extends CustomPainter {
  final double v;
  _Ring(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(4, 4, s.width - 8, s.height - 8), p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    c.drawArc(r, 0, math.pi * 2, false, p..color = const Color(0x33FFFFFF));
    c.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p..color = v < .2 ? C.red : C.marigold);
  }

  @override
  bool shouldRepaint(_Ring o) => o.v != v;
}

class NoOrder extends StatelessWidget {
  const NoOrder({super.key});
  @override
  Widget build(BuildContext context) => Page2(header: Top(t('Order')), children: [const SizedBox(height: 60), Center(child: Shout(t('We cannot find this order'), size: 34, align: TextAlign.center)), const SizedBox(height: 18), Center(child: Btn(t('See my orders'), onTap: () => Go.to(context, '/orders')))]);
}

/// A redirect is not a payment. Until the bank answers, we say so.
class Waiting extends StatefulWidget {
  final String id;
  const Waiting(this.id, {super.key});
  @override
  State<Waiting> createState() => _WaitingState();
}

class _WaitingState extends State<Waiting> {
  bool busy = false, left = false;
  @override
  void initState() {
    super.initState();
    store.addListener(_look);
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  void _look() {
    final p = store.order(widget.id)?.pay;
    if (left || !mounted || p == null || p == Pay.pending) return;
    left = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Go.swap(context, p == Pay.paid ? '/done/${widget.id}' : '/order/${widget.id}');
    });
  }

  @override
  void dispose() {
    store.removeListener(_look);
    super.dispose();
  }

  Future<void> _check() async {
    setState(() => busy = true);
    try {
      if (online) {
        final now = await Remote.refresh(store.order(widget.id)!);
        if (mounted && now.pay != Pay.paid) toast(context, t('Still waiting for the bank'));
        if (mounted) setState(() => busy = false);
        return;
      }
      await server(1200);
      final r = store.bench.pay;
      if (!mounted) return;
      r == Pay.pending ? toast(context, t('Still waiting for the bank')) : settle(widget.id, r == Pay.paid);
    } on Offline {
      if (mounted) toast(context, t('No connection. Try again.'));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => store.order(widget.id) == null
      ? const NoOrder()
      : Page2(bg: C.marigold, pattern: .07, bar: Column(mainAxisSize: MainAxisSize.min, children: [Btn(busy ? t('Checking…') : t('Check again'), full: true, kind: Kind.dark, onTap: busy ? null : _check), const SizedBox(height: gap), Btn(t('I will check later'), full: true, kind: Kind.soft, onTap: () => Go.to(context, '/orders'))]), children: [
          SizedBox(height: MediaQuery.sizeOf(context).height * .1),
          const Center(child: Rolling(s: 170)),
          const SizedBox(height: 30),
          Shout(t('Waiting for your bank'), size: 46, align: TextAlign.center),
          const SizedBox(height: 14),
          Text(t('Please do not pay again. Order {id} is saved and your tyres are held. We will tell you the moment the bank answers.', {'id': widget.id}), textAlign: TextAlign.center, style: ts(18, w: 550)),
        ]);
}

class Done extends StatefulWidget {
  final String id;
  const Done(this.id, {super.key});
  @override
  State<Done> createState() => _DoneState();
}

class _DoneState extends State<Done> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 420), Feel.done);
  }

  @override
  Widget build(BuildContext context) {
    final o = store.order(widget.id);
    if (o == null) return const NoOrder();
    final d = fromKey(o.date), n = o.subs.expand((x) => x.lines).fold(0, (a, l) => a + l.qty), h = MediaQuery.sizeOf(context).height;
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (did, _) {
          if (!did) Go.to(context, '/');
        },
        child: Stack(children: [
          Page2(
              bg: C.red, pattern: .1, header: isWide(context) ? null : const SizedBox(height: 60, child: Center(child: Logo(h: 34, ink: C.butter, tyre: C.rubber))),
              bar: Row(children: [Expanded(child: Btn(t('Follow my order'), kind: Kind.cream, full: true, onTap: () => Go.swap(context, '/order/${o.id}'))), const SizedBox(width: 8), Btn(t('Home'), kind: Kind.dark, onTap: () => Go.to(context, '/'))]),
              children: [
                SizedBox(height: h * .02),
                Shout(t('Sorted. It is booked.'), size: math.min(76, MediaQuery.sizeOf(context).width * .172), c: C.butter),
                const Align(alignment: Alignment.centerLeft, child: Under(w: 200)),
                TyreRoad(n, h: 156, road: C.maroon, dash: C.butter),
                const SizedBox(height: 16),
                Spring(
                    from: 1, to: 0, spring: Springs.drop, delay: const Duration(milliseconds: 500), builder: (_, v, k) => Transform.translate(offset: Offset(0, v * 300), child: Transform.rotate(angle: v * .12, child: k)),
                    child: Tile(
                        bg: C.butter,
                        child: Stack(children: [
                          Positioned(right: 0, top: 0, child: Say(t('yours!'), rot: 10, size: 30, delay: 1200, c: C.redDeep)),
                          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Text(t(look(o.service).title), style: ts(16, w: 700)),
                            const SizedBox(height: 6),
                            Text('${dayName(d, long: true)}, ${dayMonth(d)}', style: ts(34, w: 800, h: 1.05)),
                            Text(slotText(o.slot), style: ts(22, w: 750)),
                            const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Dash(c: C.maroon)),
                            Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Order'), style: ts(15, c: C.mute)), Text(o.id, style: ts(18, w: 750))])), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(t(online ? 'Test payment' : 'Paid'), style: ts(15, c: C.mute)), Text(rupee(o.bill.total), style: ts(18, w: 750))])]),
                          ]),
                        ]))),
              ]),
          if (!calm()) Positioned.fill(child: IgnorePointer(child: Clock(until: 3.4, builder: (_, k) => CustomPaint(painter: _Burst(k))))),
        ]));
  }
}

/// Lug nuts and rubber crumbs, thrown once.
class _Burst extends CustomPainter {
  final double k;
  _Burst(this.k);
  static const cs = [C.marigold, C.butter, C.maroon, C.rubber, C.blush];
  @override
  void paint(Canvas c, Size s) {
    if (k > 3.3) return;
    final o = Offset(s.width / 2, s.height * .36), r = math.Random(7);
    for (var i = 0; i < 44; i++) {
      final a = -math.pi / 2 + (r.nextDouble() - .5) * 2.6, v = 420 + r.nextDouble() * 620, z = 7 + r.nextDouble() * 9, sp = (r.nextDouble() - .5) * 16, t0 = math.max(0.0, k - .25);
      final p = o + Offset(math.cos(a) * v * t0 * .7, math.sin(a) * v * t0 + 640 * t0 * t0);
      if (t0 == 0 || p.dy > s.height + 20) continue;
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(sp * t0);
      final q = Paint()..color = cs[i % 5];
      if (i % 3 == 0) {
        final hex = Path();
        for (var j = 0; j < 6; j++) {
          final e = Offset(math.cos(j * math.pi / 3), math.sin(j * math.pi / 3)) * z;
          j == 0 ? hex.moveTo(e.dx, e.dy) : hex.lineTo(e.dx, e.dy);
        }
        c.drawPath(Path.combine(PathOperation.difference, hex..close(), Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: z * .5))), q);
      } else {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: z * 1.7, height: z * .8), const Radius.circular(3)), q);
      }
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Burst o) => o.k != k;
}
