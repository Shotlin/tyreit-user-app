// Changing an order after it is placed (client change 15), and the free change-or-return promise (client change 13).
import 'package:flutter/material.dart';
import '../core/actions.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/live.dart';
import '../data/api.dart';
import '../core/rules.dart';
import '../core/store.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import '../ui/cards.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import 'buy.dart';

/// Said the same way everywhere.
String changePromise() => t('Change, return or replacement is free. If you change the size, you pay only the price difference.');

/// Opens the change sheet for [o].
void modifyOrder(BuildContext context, Order o) => sheet(context, t('Modify order'), (c) => _Modify(o, onDone: (msg) {
      Navigator.pop(c);
      toast(context, msg);
    }));

class _Modify extends StatefulWidget {
  final Order o;
  final ValueChanged<String> onDone;
  const _Modify(this.o, {required this.onDone});
  @override
  State<_Modify> createState() => _ModifyState();
}

class _ModifyState extends State<_Modify> {
  late var date = widget.o.date, slot = widget.o.slot;
  late var address = widget.o.address;
  late var extrasOn = [...widget.o.extras];
  late var lines = [for (final x in widget.o.subs) [...x.lines]];
  (int, int)? swapping;
  bool busy = false;

  /// Connected build: a change the server has priced differently from the estimate, waiting for a second tap.
  ({String id, int difference, String shape})? offer;
  String get _shape => '$date|$slot|${address?.id}|${extrasOn.join()}|${lines.expand((x) => x).map((l) => '${l.sku}${l.qty}').join()}';
  int get diff => offer != null && offer!.shape == _shape ? offer!.difference : bill.total - widget.o.bill.total;

  Future<void> _send() async {
    final o = widget.o, estimate = diff;
    setState(() => busy = true);
    try {
      if (offer == null || offer!.shape != _shape) {
        final now = [for (final (i, x) in o.subs.indexed) if (x.status == SubStatus.active) ...lines[i]];
        final before = [for (final x in o.subs) if (x.status == SubStatus.active) ...x.lines];
        String tyres(List<Line> l) => l.map((x) => '${x.sku}${x.qty}').join('|');
        final p = await Remote.preview(o,
            lines: tyres(now) == tyres(before) ? null : now, date: date == o.date ? null : date, slot: slot == o.slot && date == o.date ? null : slot,
            addressId: address?.id == o.address?.id || address == null || address!.id.isEmpty ? null : address!.id, extrasOn: extrasOn.join() == o.extras.join() ? null : extrasOn);
        offer = (id: p.id, difference: p.difference, shape: _shape);
        if (p.difference != estimate) {
          if (mounted) setState(() => busy = false);
          return;
        }
      }
      final change = offer!.difference;
      var fresh = await Remote.confirm(o, offer!.id);
      if (fresh.mayPay && fresh.due > 0) {
        fresh = await Remote.pay(fresh, 'upi');
        Remote.put(fresh);
      }
      Feel.bolt();
      widget.onDone(change > 0 ? t('Test payment of {p} recorded. Your order is changed.', {'p': rupee(change)}) : t('Your order is changed.'));
    } on Offline {
      if (mounted) toast(context, t('No connection. Nothing was changed.'));
      if (mounted) setState(() => busy = false);
    } on ApiError catch (e) {
      offer = null;
      if (mounted) toast(context, t(apiSays(e)));
      if (mounted) setState(() => busy = false);
    }
  }

  /// Tyres can be changed once they are paid for; before that, cancel and order again.
  bool get tyresOpen => widget.o.pay == Pay.paid;
  String get pin => address?.pin ?? store.pin;
  List<SubOrder> get subs => [for (final (i, x) in widget.o.subs.indexed) SubOrder(x.seller, lines[i], x.stage, x.status)];
  Bill get bill => orderBill(widget.o, subs, extrasOn, pin);

  Future<void> _save() async {
    if (online) return _send();
    final diff = bill.total - widget.o.bill.total;
    setState(() => busy = true);
    try {
      await server(diff > 0 ? 1600 : 700);
      Feel.bolt();
      patch(widget.o.id, (o) => o.copy(date: date, slot: slot, address: address, subs: subs, extras: extrasOn, bill: bill));
      widget.onDone(diff > 0 ? t('Paid {p} more. Your order is changed.', {'p': rupee(diff)}) : diff < 0 ? t('Changed. {p} goes back to you.', {'p': rupee(-diff)}) : t('Your order is changed.'));
    } on Offline {
      if (mounted) toast(context, t('No connection. Nothing was changed.'));
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.o;
    final times = timesFor(o.service, date), from = [for (final d in nextDays(8, 0)) if (timesFor(o.service, dayKey(d)).isNotEmpty) d].take(7).toList();
    final dayOk = from.any((d) => dayKey(d) == date);
    final badAddress = o.service != Service.showroom && (address == null || (o.service == Service.pickup ? !canPickup(address!.pin) : deliveryRate(address!.pin) == null));
    Widget head(String s) => Padding(padding: const EdgeInsets.fromLTRB(2, 18, 2, 10), child: Text(s, style: ts(21, w: 800)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Tile(bg: C.mint, r: 20, padding: const EdgeInsets.all(14), child: Text(changePromise(), style: ts(16, w: 700))),
      if (tyresOpen) ...[
        head(t('Tyres')),
        for (final (i, x) in o.subs.indexed)
          if (x.status == SubStatus.active)
            for (final (j, l) in lines[i].indexed) Padding(padding: const EdgeInsets.only(bottom: gap), child: _line(i, j, l)),
      ],
      head(t('Day and time')),
      SlotPick(date: dayOk ? date : dayKey(from.first), slot: times.contains(slot) ? slot : (times.firstOrNull ?? slot), service: o.service, from: from, on: (a, b) => setState(() { date = a; slot = b; })),
      if (o.service != Service.showroom) ...[
        head(o.service == Service.pickup ? t('Where is the car?') : t('Where do they go?')),
        for (final a in [...store.addresses, if (address != null && !store.addresses.any((x) => x.id == address!.id)) address!])
          Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(bg: address?.id == a.id ? C.maroon : C.white, r: 20, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), checked: address?.id == a.id, radio: true, label: '${t(a.label)}, ${a.line}, ${a.pin}', onTap: () { Feel.tick(); setState(() => address = a); }, child: Text('${t(a.label)}, ${a.line}, ${a.pin}', style: ts(16, w: 650, c: address?.id == a.id ? C.butter : C.maroon)))),
        Btn(t('Add an address'), icon: 'plus', kind: Kind.soft, full: true, onTap: () => sheet(context, t('New address'), (c) => AddressForm(onSave: (a) {
              store.set((s) => s.addresses = [...s.addresses, a]);
              Navigator.pop(c);
              setState(() => address = a);
            }))),
        if (badAddress) Padding(padding: const EdgeInsets.only(top: 8), child: Text(o.service == Service.pickup ? t('Pickup is only within {n} km of a service partner.', {'n': Config.pickupMaxKm}) : t('Outside our delivery area'), style: ts(15, w: 750, c: C.redDeep))),
      ],
      if (o.service != Service.delivery && tyresOpen) ...[
        head(t('Extras')),
        for (final x in extras) Padding(padding: const EdgeInsets.only(bottom: gap), child: ExtraTile(x, on: extrasOn.contains(x.id), onTap: () => setState(() => extrasOn = extrasOn.contains(x.id) ? ([...extrasOn]..remove(x.id)) : [...extrasOn, x.id]))),
      ],
      const SizedBox(height: 16),
      Kv(t('New total'), rupee(o.bill.total + diff)),
      if (diff != 0) Kv(diff > 0 ? t('To pay now') : t('Back to you'), rupee(diff.abs())),
      const SizedBox(height: 14),
      Btn(busy ? t('Saving…') : diff > 0 ? t('Pay {p} and change', {'p': rupee(diff)}) : t('Save changes'), full: true, onTap: busy || badAddress || !dayOk && date != o.date ? null : _save),
      if (diff > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t(online ? 'Test payment: no money moves. Do not type real card or bank details.' : 'Demo payment: no money moves. In the live app this opens the payment gateway. We never see your card or UPI PIN.'), style: ts(14, c: C.mute))),
    ]);
  }

  Widget _line(int i, int j, Line l) {
    final x = tyreBySku(l.sku), open = swapping == (i, j);
    // Same kind of product, for the same class of vehicle.
    final others = tyres.where((y) => y.seg == x.seg && y.type == x.type && y.condition == x.condition && y.stock == Stock.inStock && y.sku != x.sku).toList()
      ..sort((a, b) => (a.size == x.size ? 0 : 1) != (b.size == x.size ? 0 : 1) ? (a.size == x.size ? -1 : 1) : a.price - b.price);
    void set(Line? v) => setState(() {
          lines[i] = [for (var k = 0; k < lines[i].length; k++) if (k != j) lines[i][k] else if (v != null) v];
          swapping = null;
        });
    return Tile(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            TyrePic(x.img, h: 56),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${x.maker.name} ${t(x.name)}', style: ts(17, w: 750)), Text('${x.size}, ${rupee(l.price)}', style: ts(15, c: C.mute))])),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            IcoBtn('minus', label: t('One less'), s: 44, onTap: l.qty <= 1 ? null : () { Feel.tick(); set(Line(l.sku, l.qty - 1, l.price, l.car)); }),
            Text('${l.qty}', style: ts(20, w: 800)),
            IcoBtn('plus', label: t('One more'), s: 44, onTap: l.qty >= maxOf(l.sku) ? null : () { Feel.tick(); set(Line(l.sku, l.qty + 1, l.price, l.car)); }),
            Btn(open ? t('Close') : t('Change tyre or size'), sm: true, kind: Kind.soft, onTap: () => setState(() => swapping = open ? null : (i, j))),
            if (lines[i].length > 1) IcoBtn('bin', label: t('Remove {x}', {'x': t(x.name)}), s: 44, onTap: () => set(null)),
          ]),
          if (open)
            for (final y in others.take(12)) Padding(padding: const EdgeInsets.only(top: gap), child: Tile(bg: C.butter, r: 18, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), label: '${y.maker.name} ${t(y.name)}, ${y.size}, ${rupee(y.price)}', onTap: () { Feel.bolt(); set(Line(y.sku, l.qty, y.price, l.car)); }, child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${y.maker.name} ${t(y.name)}', style: ts(16, w: 750)), Text(y.size == x.size ? y.size : '${y.size} · ${t('different size')}', style: ts(14, c: y.size == x.size ? C.mute : C.redDeep))])),
              Text(y.price == l.price ? rupee(y.price) : '${y.price > l.price ? '+' : '−'}${rupee((y.price - l.price).abs() * l.qty)}', style: ts(16, w: 800)),
            ]))),
        ]));
  }
}
