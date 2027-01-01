import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../ui/contact.dart';
import 'modify.dart';
import '../data/partners.dart';
import '../core/actions.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/live.dart';
import '../data/api.dart';
import '../core/invoice.dart';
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
import '../ui/side.dart';
import '../ui/theme.dart';
import 'buy.dart';
import 'scenes.dart';

const label = {
  Service.showroom: ['Order placed', 'Tyres set aside', 'On the way to the service partner', 'Ready for you', 'Fitted', 'All done'],
  Service.pickup: ['Order placed', 'Tyres set aside', 'Driver has your car', 'Being fitted', 'Car is back with you', 'All done'],
  Service.delivery: ['Order placed', 'Tyres set aside', 'Out for delivery', 'Near you', 'Delivered', 'All done'],
};
String status(Order o) => switch (o.pay) {
      Pay.pending => t('Waiting for your bank'),
      Pay.failed => t('Payment failed'),
      Pay.hold => o.ask == null ? t('Checking stock') : o.ask! ? t('In stock. Pay to confirm') : t('Could not get the tyres'),
      Pay.paid => stageOf(o) == null ? t('Cancelled') : t(label[o.service]![stageOf(o)!.index]),
    };
int qtyOf(Order o) => o.subs.expand((x) => x.lines).fold(0, (n, l) => n + l.qty);
bool onRoad(Order o) => o.pay == Pay.paid && o.service != Service.showroom && (stageOf(o) == Stage.transit || stageOf(o) == Stage.ready && o.service == Service.delivery);

/// Today, tomorrow, or how many days are left.
String inDays(DateTime d) {
  final now = DateTime.now(), n = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  return n == 0 ? t('Today') : n == 1 ? t('Tomorrow') : n > 1 && n < 8 ? t('In {n} days', {'n': n}) : dayMonth(d);
}

class Orders extends StatelessWidget {
  const Orders({super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final act = s.orders.where(isActive).toList(), old = s.orders.where((o) => !isActive(o)).toList(), visits = s.visits.where((v) => !v.cancelled).toList(), wide = isWide(context);
        Widget big(Order o, int i) {
          final l = look(o.service), d = fromKey(o.date), at = stageOf(o)?.index ?? 0, ink = C.ink(l.bg), v = vehicleById(s.cars.where((c) => c.id == o.carId).firstOrNull?.vehicle ?? s.activeCar?.vehicle ?? 'swift');
          return Reveal(
              key: ValueKey(o.id), delay: i * 70,
              child: Tile(
                  bg: l.bg, height: 384, padding: EdgeInsets.zero, pattern: .07, onTap: () => Go.to(context, '/order/${o.id}'), label: '${t(l.title)}, ${status(o)}, ${dayName(d, long: true)} ${dayMonth(d)}, ${slotText(o.slot)}',
                  child: Stack(clipBehavior: Clip.hardEdge, children: [
                    Positioned(left: 0, right: 0, top: 104, bottom: 66, child: RepaintBoundary(child: OrderFilm(service: o.service, stage: at, moving: onRoad(o), v: v))),
                    Positioned(left: 20, top: 16, right: 16, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(l.title), style: ts(16, w: 700, c: ink)), const SizedBox(height: 3), Text(status(o), maxLines: 2, style: ts(31, w: 800, c: ink, h: 1.03))])),
                      const SizedBox(width: 10),
                      Container(padding: const EdgeInsets.fromLTRB(13, 8, 13, 9), decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(18)), child: Column(children: [Text(inDays(d), style: ts(19, w: 800, c: C.butter, h: 1.05)), Text(o.slot == asap ? t('Soonest') : o.slot, style: ts(13.5, w: 650, c: C.butter))])),
                    ])),
                    Positioned(
                        left: 0, right: 0, bottom: 0, height: 74,
                        child: ColoredBox(
                            color: C.butter,
                            child: Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 6), child: Column(children: [StageLine(at), const SizedBox(height: 3), Row(children: [Text(o.pay == Pay.paid ? t('Step {n} of 6', {'n': at + 1}) : t('Not booked yet'), style: ts(15, w: 700, c: C.maroon)), const Spacer(), Text('${nTyres(qtyOf(o))}, ${rupee(o.bill.total)}', style: ts(15, w: 700, c: C.maroon)), const SizedBox(width: 6), const Ico('next', s: 16, c: C.maroon)])])))),
                  ])));
        }

        Widget small(Order o) => Padding(padding: const EdgeInsets.only(bottom: gap), child: Tile(padding: const EdgeInsets.fromLTRB(18, 14, 14, 14), onTap: () => Go.to(context, '/order/${o.id}'), label: '${status(o)}, ${o.id}', child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(status(o), style: ts(21, w: 800)), Text('${dayMonth(fromKey(o.date))}, ${nTyres(qtyOf(o))}, ${rupee(o.bill.total)}', style: ts(15, c: C.mute))])), TyrePic(tyreBySku(o.subs.first.lines.first.sku).img, h: 62)])));
        return Page2(maxWidth: wide ? 1080 : 640, header: wide ? null : SizedBox(height: 68, child: Padding(padding: const EdgeInsets.fromLTRB(6, 0, 18, 0), child: Row(children: [const MenuBtn(), const SizedBox(width: 6), Expanded(child: Text(t('Orders'), style: ts(38, w: 800))), IcoBtn('help', label: t('Get help'), onTap: () => Go.to(context, '/help'))]))), children: [
          if (wide) H2(t('Orders'), size: 56),
          if (s.orders.isEmpty && visits.isEmpty)
            Tile(
                bg: C.mint, height: 500, padding: EdgeInsets.zero, pattern: .06,
                child: Stack(children: [
                  Positioned(left: 0, right: 0, bottom: 0, height: 270, child: OrderFilm(service: Service.delivery, stage: 2, moving: true, v: vehicleById('swift'))),
                  Positioned(left: 22, right: 22, top: 26, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Shout(t('No orders yet'), size: 44), const SizedBox(height: 8), Text(t('Your bookings, invoices and warranty will live here.'), style: ts(18, w: 550)), const SizedBox(height: 16), Btn(t('Go to the shop'), onTap: () => Go.to(context, '/shop'))])),
                ])),
          Cols(wide ? 2 : 1, [for (var i = 0; i < act.length; i++) big(act[i], i)]),
          for (final v in visits) Padding(padding: const EdgeInsets.only(top: gap), child: VisitTile(v)),
          if (old.isNotEmpty) ...[H2(t('Earlier'), size: 24, padding: const EdgeInsets.fromLTRB(4, 26, 4, 11)), for (final o in old) small(o)],
        ]);
      });
}

class VisitTile extends StatelessWidget {
  final Visit v;
  const VisitTile(this.v, {super.key});
  @override
  Widget build(BuildContext context) {
    final d = fromKey(v.date);
    return Tile(
        bg: C.cream, padding: const EdgeInsets.fromLTRB(20, 17, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t('Service visit'), style: ts(16, w: 700)), Text('${dayName(d)} ${dayMonth(d)}, ${slotText(v.slot)}', style: ts(25, w: 800)), Text(extras.where((x) => v.services.contains(x.id)).map((x) => t(x.name)).join(', '), style: ts(16))])), const Pic('p-cross', h: 62)]),
          Tap(
              onTap: () async {
                if (online) {
                  try {
                    await Remote.cancelVisit(v.id);
                    if (context.mounted) toast(context, t('Visit cancelled'));
                  } catch (_) {
                    if (context.mounted) toast(context, t('No connection. Try again.'));
                  }
                  return;
                }
                store.set((s) => s.visits = [for (final x in s.visits) x.id == v.id ? x.cancel() : x]);
                toast(context, t('Visit cancelled'), t('Undo'), () => store.set((s) => s.visits = [for (final x in s.visits) x.id == v.id ? v : x]));
              },
              child: SizedBox(height: 46, child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: Text(t('Cancel the visit'), style: ts(16, w: 700, c: C.redDeep))))),
        ]));
  }
}

/// The order as a road. The car drives to where things stand.
class _Road extends StatelessWidget {
  final Order o;
  const _Road(this.o);
  @override
  Widget build(BuildContext context) {
    final at = stageOf(o)?.index ?? 0, l = label[o.service]!;
    const h = 80.0;
    return SizedBox(
        height: h * 6,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 0, top: -30, bottom: -30, width: 84, child: Container(decoration: BoxDecoration(color: C.rubber, borderRadius: BorderRadius.circular(18)), child: CustomPaint(painter: _Lane()))),
          // The part already driven
          Positioned(left: 38, top: 4, width: 8, child: Spring(from: 0, to: at * h + 20, spring: Springs.slow, delay: const Duration(milliseconds: 400), builder: (_, y, _) => Container(height: math.max(0, y), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(4))))),
          Positioned(left: 16, top: -10, child: Spring(from: -140, to: at * h, spring: Springs.slow, delay: const Duration(milliseconds: 400), builder: (_, y, k) => Transform.translate(offset: Offset(0, y), child: k), child: const RotatedBox(quarterTurns: 2, child: Pic('car-top', w: 52, cache: 200)))),
          for (var i = 0; i < 6; i++) Positioned(left: 104, right: 0, top: i * h + 4, height: h - 8, child: Semantics(selected: i == at, child: Row(children: [Flexible(child: Opacity(opacity: i <= at ? 1 : .74, child: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300), style: ts(i == at ? 25 : 18, w: 750, h: 1.08, c: C.maroon), child: Text(t(l[i]))))), if (i < at) const Padding(padding: EdgeInsets.only(left: 10), child: Mark(s: 23))]))),
        ]));
  }
}

class _Lane extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    for (var y = 10.0; y < s.height - 10; y += 34) {
      c.drawRect(Rect.fromLTWH(s.width / 2 - 2, y, 4, 18), Paint()..color = const Color(0xCCFFF0D2));
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class OrderPage extends StatelessWidget {
  final String id;
  const OrderPage(this.id, {super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final o = s.order(id);
        if (o == null) return const NoOrder();
        final d = fromKey(o.date), stage = stageOf(o), i = stage?.index ?? -1, change = canChange(o) && stage != null, paid = o.pay == Pay.paid, car = s.cars.where((c) => c.id == o.carId).firstOrNull, l = look(o.service), wide = isWide(context);
        final headBg = o.pay == Pay.pending || o.pay == Pay.hold ? C.marigold : stage == null ? C.blush : l.bg, ink = C.ink(headBg);
        void again() {
          final lines = o.subs.expand((x) => x.lines).toList(), good = lines.where((l) => tyreOrNull(l.sku) != null && tyreBySku(l.sku).stock != Stock.out).toList(), bad = good.any((l) => fit(tyreBySku(l.sku), s.activeCar) == Fit.no);
          s.set((s) => s.cart = [for (final l in good) Line(l.sku, l.qty)]);
          toast(context, bad ? t('Added, but check the size for your current car') : good.length < lines.length ? t('Some tyres are not available now') : t('Back in your cart'));
          Go.to(context, '/cart');
        }

        void kill(int k) => sheet(context, live(o).length > 1 ? t('Cancel these tyres?') : t('Cancel the order?'), (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(online && paid ? t('This was a test payment, so no real money moves either way.') : paid ? t('{p} goes back to the way you paid, in 5 to 7 working days.', {'p': rupee(refundOf(o, k))}) : t('Nothing was charged, so nothing to refund.')), const SizedBox(height: 18), Row(children: [Btn(t('Yes, cancel'), kind: Kind.soft, onTap: () async {
          Navigator.pop(c);
          if (online) {
            try {
              await Remote.cancel(o, k);
            } on Offline {
              if (context.mounted) toast(context, t('No connection. Try again.'));
              return;
            } on ApiError catch (e) {
              if (context.mounted) toast(context, t(apiSays(e)));
              return;
            }
          } else {
            cancelSub(o.id, k);
          }
          if (context.mounted) toast(context, t('Cancelled'));
        }), const SizedBox(width: gap), Expanded(child: Btn(t('Keep it'), full: true, onTap: () => Navigator.pop(c)))])]));
        Future<void> bill(int k) async {
          Feel.bolt();
          try {
            final b = await invoicePdf(o, k), name = '${o.id}-${k < 0 ? 'service' : 'tyres-${k + 1}'}.pdf';
            await SharePlus.instance.share(ShareParams(files: [XFile.fromData(b, mimeType: 'application/pdf', name: name)], fileNameOverrides: [name]));
          } catch (_) {
            if (context.mounted) toast(context, t('The invoice could not be opened. Try again.'));
          }
        }

        final vv = vehicleById(car?.vehicle ?? 'swift');
        final head = Tile(
            bg: headBg, height: wide ? 470 : 372, padding: EdgeInsets.zero, pattern: .08,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              if (stage != null) Positioned(left: 0, right: 0, bottom: 0, height: wide ? 270 : 214, child: RepaintBoundary(child: OrderFilm(service: o.service, stage: i, moving: onRoad(o), v: vv))),
              Positioned(left: 20, top: 18, right: 20, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t(l.title), style: ts(16, w: 700, c: ink)), const SizedBox(height: 5), Shout(status(o), key: ValueKey(status(o)), size: wide ? 50 : 38, c: ink), const SizedBox(height: 8), Text('${dayName(d, long: true)} ${dayMonth(d)}, ${slotText(o.slot)}', style: ts(18, w: 750, c: ink)), Text(o.service == Service.showroom ? t('Service partner') : '${o.address?.line}, ${o.address?.pin}', maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(15, w: 550, c: ink))])),
            ]));
        final parts = <Widget>[
          if (o.pay == Pay.pending) Tile(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(t('Please do not pay twice. We check with the bank for you.')), const SizedBox(height: 12), Btn(t('Check the payment'), full: true, onTap: () => Go.to(context, '/waiting/${o.id}'))])),
          if (o.pay == Pay.failed) Tile(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(t('The payment did not go through'), style: ts(22, w: 800)), const SizedBox(height: 6), Text(t('If money left your account, the bank sends it back.')), const SizedBox(height: 12), Btn(t('Buy again'), full: true, onTap: again)])),
          if (o.pay == Pay.hold)
            Tile(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: o.ask == null
                    ? [Row(children: [const Rolling(s: 50), const SizedBox(width: 14), Expanded(child: Text(t('You have paid nothing yet'), style: ts(22, w: 800)))]), const SizedBox(height: 8), Text(t('We ask the service partner now. You pay only when they say yes.'))]
                    : o.ask!
                        ? [Text(t('The service partner has your tyres'), style: ts(22, w: 800)), const SizedBox(height: 6), Text(t('Pay now to book your slot.')), const SizedBox(height: 12), Btn(t('Pay {p}', {'p': rupee(o.bill.total)}), full: true, onTap: () => Go.to(context, '/pay/${o.id}'))]
                        : [Text(t('Sorry, they are gone'), style: ts(22, w: 800)), const SizedBox(height: 6), Text(t('You paid nothing. Here are other tyres in your size.')), const SizedBox(height: 12), Btn(t('See other tyres'), full: true, onTap: () => Go.to(context, '/shop'))])),
          // The server does not send the driver's position, so a connected build shows no map.
          if (!online && onRoad(o)) Tile(bg: C.night, padding: EdgeInsets.zero, height: 170, onTap: () => Go.to(context, '/track/${o.id}'), label: t('Watch it on the map'), child: Stack(children: [Positioned.fill(child: LiveMap(o, still: true)), Positioned(left: 16, bottom: 14, child: IgnorePointer(child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11), decoration: BoxDecoration(color: C.butter, borderRadius: BorderRadius.circular(16)), child: Row(children: [Text(t('Watch it on the map'), style: ts(17, w: 750, c: C.maroon)), const SizedBox(width: 8), const Ico('next', s: 18, c: C.maroon)]))))])),
          if (stage != null && (paid || o.pay == Pay.pending)) Tile(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30), child: _Road(o)),
          // Money still owed on a placed order, such as a job added at the workshop.
          if (online && paid && o.mayPay && o.due > 0) Tile(bg: C.marigold, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(t('More to pay'), style: ts(22, w: 800)), const SizedBox(height: 12), Btn(t('Pay {p}', {'p': rupee(o.due)}), full: true, onTap: () => Go.to(context, '/pay/${o.id}'))])),
          if (paid && stage != null && i < 4 && o.otp.isNotEmpty)
            Tile(bg: C.maroon, pattern: .07, child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(o.service == Service.delivery ? t('Delivery code') : o.service == Service.pickup ? t('Car handover code') : t('Check-in code'), style: ts(21, w: 800)), const SizedBox(height: 4), Text(o.service == Service.delivery ? t('Tell it only when the tyres are in your hands.') : o.service == Service.pickup ? t('The driver needs it to take your car, and to give it back.') : t('Show it to the service partner.'), style: ts(15))])), const SizedBox(width: 14), Text(o.otp, style: ts(46, w: 800, tab: true, ls: .03))])),
          if (o.service == Service.pickup && paid && stage != null)
            Tile(
                bg: C.cream,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(t('Your car, on record'), style: ts(21, w: 800)),
                  const SizedBox(height: 5),
                  Text(i < 2 ? t('Before driving off, our driver photographs the car, the kilometres and the fuel. You will see it all here.') : t('Taken at pickup. Tell us at once if something looks wrong.'), style: ts(16)),
                  const SizedBox(height: 12),
                  Row(children: [for (final (n, k) in ['Front', 'Left', 'Back', 'Right'].indexed) ...[if (n > 0) const SizedBox(width: gap), Expanded(child: Reveal(delay: n * 80, child: Container(height: 78, decoration: BoxDecoration(color: i < 2 ? const Color(0x144B0D16) : C.white, borderRadius: BorderRadius.circular(16)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Ico(i < 2 ? 'cam' : 'tick', s: 22), const SizedBox(height: 4), Text(t(k), style: ts(14, w: 700))]))))]]),
                  if (i >= 2) ...[const SizedBox(height: 8), Kv(t('Kilometres'), inr(int.tryParse(car?.km ?? '') ?? 42180)), Kv(t('Fuel'), t('Half')), Text(t('Sample record for this demo.'), style: ts(14, c: C.mute))],
                  if (o.helper != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('{n} will hand over the car', {'n': o.helper!.name}), style: ts(16, w: 700))),
                ])),
          if (o.service != Service.showroom && stage != null && i < 4) ShareLocation(partnerById(o.subs.first.seller), note: o.service == Service.pickup ? 'Please collect my vehicle from here.' : 'Please deliver here.'),
          for (final (k, x) in o.subs.indexed)
            Tile(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text('${t('Service partner')} · ${t(partnerById(x.seller).area)}', style: ts(16, w: 750))), if (x.status != SubStatus.active) Text(x.status == SubStatus.refunded ? t('Refund started') : t('Cancelled'), style: ts(15, w: 750, c: C.redDeep))]),
              if (x.status == SubStatus.active) Padding(padding: const EdgeInsets.only(top: 6), child: ContactRow(partnerById(x.seller), message: 'Hello, I am writing about my Tyre It order.')),
              for (final l in x.lines) Opacity(opacity: x.status == SubStatus.active ? 1 : .5, child: Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [TyrePic(tyreBySku(l.sku).img, h: 62), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${l.qty} × ${tyreBySku(l.sku).name}', style: ts(18, w: 750)), Text(tyreBySku(l.sku).size, style: ts(15, c: C.mute))])), Text(rupee(l.price * l.qty), style: ts(17, w: 700))]))),
              if (x.status == SubStatus.active && change && (!online || o.mayCancel)) Tap(onTap: () => kill(k), child: SizedBox(height: 48, child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: Text(o.subs.length > 1 ? t('Cancel these tyres') : t('Cancel order'), style: ts(16, w: 700, c: C.redDeep))))),
            ])),
          if (car != null) Tile(bg: C.blush, height: 142, padding: EdgeInsets.zero, child: Stack(children: [Positioned(right: -10, bottom: 8, child: CarIn(vehicleById(car.vehicle), w: 226, from: 280, delay: 400)), Positioned(left: 20, top: 17, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(vehicleById(car.vehicle).model, style: ts(23, w: 800)), Text(car.plate.isEmpty ? carSizeText(car) : car.plate, style: ts(15))]))])),
          Tile(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [BillRows(o.bill), if (o.extras.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(extras.where((x) => o.extras.contains(x.id)).map((x) => t(x.name)).join(', '), style: ts(15, c: C.mute))), if (o.ref.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t('Payment number {r}', {'r': o.ref}), style: ts(14, c: C.mute)))])),
          if (paid && (!online || i >= 4))
            Tile(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (!online) ...[
              Text(t('Invoices'), style: ts(21, w: 800)),
              const SizedBox(height: 5),
              Text(t('The tyre invoice comes with your order. Fitting or delivery is billed by Tyre It.'), style: ts(16)),
              const SizedBox(height: 12),
              for (var k = 0; k < o.subs.length; k++) Padding(padding: const EdgeInsets.only(bottom: gap), child: Btn(o.subs.length > 1 ? t('Tyre invoice {n}', {'n': k + 1}) : t('Tyre invoice'), icon: 'doc', sm: true, kind: Kind.soft, full: true, onTap: () => bill(k))),
              if (o.bill.total > o.bill.tyres) Btn(t('Service invoice'), icon: 'doc', sm: true, kind: Kind.soft, full: true, onTap: () => bill(-1)),
              ],
              if (i >= 4) Padding(padding: const EdgeInsets.only(top: gap), child: Btn(t('Open the warranty card'), icon: 'shield', sm: true, kind: Kind.marigold, full: true, onTap: () => Go.to(context, '/care'))),
            ])),
          if (stage == Stage.completed)
            Tile(
                bg: C.mint,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.reviewed > 0 ? t('Thank you for the review') : t('How do they roll?'), style: ts(25, w: 800)),
              const SizedBox(height: 10),
              Row(children: [for (var n = 1; n <= 5; n++) Expanded(child: Tap(onTap: () { Feel.bolt(); if (online) Remote.review(o, n).catchError((_) {}); patch(o.id, (o) => o.copy(reviewed: n)); }, label: t('{n} of 5', {'n': n}), checked: o.reviewed == n, radio: true, child: Spring(to: o.reviewed >= n ? 1 : 0, delay: Duration(milliseconds: n * 60), spring: Springs.soft, builder: (_, v, k) => Opacity(opacity: .28 + .72 * v.clamp(0, 1), child: Transform.rotate(angle: v * math.pi * 2, child: k)), child: const Padding(padding: EdgeInsets.all(3), child: Pic('tyre-side', h: 56, cache: 180)))))]),
            ])),
          if (change && o.pay != Pay.pending && (!online || o.mayModify)) Btn(t('Modify order'), icon: 'spanner', full: true, onTap: () => modifyOrder(context, o)),
          if (stage != null && paid && i >= 3)
            Tile(
                bg: C.mint,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t('Change or return'), style: ts(21, w: 800)),
              const SizedBox(height: 6),
              Text(changePromise(), style: ts(16)),
              const SizedBox(height: 12),
              Btn(t('Ask for it'), kind: Kind.dark, sm: true, full: true, onTap: () => Go.to(context, '/help?order=${o.id}&topic=Change')),
            ])),
          Row(children: [Expanded(child: Btn(t('Get help'), kind: Kind.soft, full: true, onTap: () => Go.to(context, '/help?order=${o.id}'))), const SizedBox(width: gap), Expanded(child: Btn(t('Buy again'), kind: Kind.soft, full: true, onTap: again))]),
        ];
        return Page2(header: Top(o.id, actions: [IcoBtn('help', label: t('Get help'), onTap: () => Go.to(context, '/help?order=${o.id}'))]), side: head, children: [for (final (n, p) in parts.indexed) Padding(padding: EdgeInsets.only(top: n == 0 && wide ? 0 : gap), child: p)]);
      });
}

/// ------------------------------------------------------------------ The journey on a drawn map of Jhansi. Simulated and labelled.
class LiveMap extends StatelessWidget {
  final Order o;
  final bool still;
  const LiveMap(this.o, {super.key, this.still = false});
  static double now(Order o) {
    // One trip takes 90 seconds in the demo; it waits at the door at the end.
    final s = (DateTime.now().millisecondsSinceEpoch / 1000) % 104;
    return stageOf(o) == Stage.ready ? 1 : math.min(1, s / 90);
  }

  @override
  Widget build(BuildContext context) => WithArt(const ['car-top'], builder: (_, im) => Clock(builder: (_, k) => CustomPaint(painter: _MapP(im[0], now(o), k, o.service == Service.pickup, still), size: Size.infinite)));
}

class _MapP extends CustomPainter {
  final dynamic car;
  final double p, k;
  final bool pickup, still;
  _MapP(this.car, this.p, this.k, this.pickup, this.still);
  static Path route(Size s) => Path()
    ..moveTo(s.width * .14, s.height * .84)
    ..lineTo(s.width * .14, s.height * .62)
    ..quadraticBezierTo(s.width * .14, s.height * .55, s.width * .24, s.height * .55)
    ..lineTo(s.width * .44, s.height * .55)
    ..quadraticBezierTo(s.width * .52, s.height * .55, s.width * .52, s.height * .47)
    ..lineTo(s.width * .52, s.height * .36)
    ..quadraticBezierTo(s.width * .52, s.height * .28, s.width * .61, s.height * .28)
    ..lineTo(s.width * .84, s.height * .28);
  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFFFE3AE));
    final r = math.Random(5), cell = math.max(56.0, s.shortestSide / 6), cols = [const Color(0xFFFFD58C), const Color(0xFFF9C7B8), const Color(0xFFCFE8DC), const Color(0xFFFFEBC6)];
    for (var y = -10.0; y < s.height; y += cell) {
      for (var x = -10.0; x < s.width; x += cell * 1.25) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 6, y + 6, cell * 1.25 - 12, cell - 12), const Radius.circular(12)), Paint()..color = cols[r.nextInt(4)]);
      }
    }
    // The lake
    c.drawOval(Rect.fromLTWH(s.width * .64, s.height * .5, s.width * .3, s.height * .2), Paint()..color = const Color(0xFF9FCBD0));
    final path = route(s);
    Paint line(Color col, double w) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = still ? 20.0 : 30.0;
    c.drawPath(path, line(C.butter, w + 9));
    c.drawPath(path, line(C.rubber, w));
    final m = path.computeMetrics().first, at = m.length * p;
    c.drawPath(m.extractPath(0, at), line(C.red, 6));
    for (var d = at + 14; d < m.length; d += 22) {
      c.drawPath(m.extractPath(d, d + 10), line(C.butter, 3));
    }
    void pin(double d, Color col, double beat) {
      final o = m.getTangentForOffset(d)!.position;
      if (beat > 0) c.drawCircle(o, 16 + beat * 34, Paint()..color = col.withValues(alpha: (1 - beat) * .4));
      c.drawCircle(o, 15, Paint()..color = C.butter);
      c.drawCircle(o, 10, Paint()..color = col);
    }

    pin(0, C.maroon, 0);
    pin(m.length, C.leaf, (k * .7) % 1);
    final tan = m.getTangentForOffset(at)!, h = still ? 44.0 : 74.0, cw = h * car.width / car.height;
    c.save();
    c.translate(tan.position.dx, tan.position.dy);
    c.rotate(-tan.angle + math.pi / 2);
    c.drawOval(Rect.fromCenter(center: const Offset(3, 4), width: cw, height: h), Paint()..color = const Color(0x55000000));
    c.drawImageRect(car, Rect.fromLTWH(0, 0, car.width.toDouble(), car.height.toDouble()), Rect.fromCenter(center: Offset.zero, width: cw, height: h), Paint()..filterQuality = FilterQuality.medium);
    c.restore();
  }

  @override
  bool shouldRepaint(_MapP o) => true;
}

class Track extends StatelessWidget {
  final String id;
  const Track(this.id, {super.key});
  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final o = s.order(id);
        if (o == null) return const NoOrder();
        final go = onRoad(o), pick = o.service == Service.pickup;
        return Scaffold(
            backgroundColor: C.maroon,
            body: Stack(fit: StackFit.expand, children: [
              Positioned.fill(bottom: 230, child: LiveMap(o)),
              Positioned(left: 0, top: 0, child: SafeArea(child: Padding(padding: const EdgeInsets.all(pad), child: IcoBtn('back', label: t('Go back'), bg: C.butter, fg: C.maroon, onTap: () => Go.back(context))))),
              Positioned(
                  left: 0, right: 0, bottom: 0,
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: Container(
                              padding: EdgeInsets.fromLTRB(20, 22, 20, 20 + MediaQuery.paddingOf(context).bottom), decoration: const BoxDecoration(color: C.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
                              child: DefaultTextStyle(
                                  style: ts(17, c: C.butter),
                                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                    Row(children: [
                                      Expanded(child: Clock(builder: (_, _) { final p = LiveMap.now(o), min = ((1 - p) * 18).ceil(); return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(!go ? status(o) : p >= 1 ? t('At the gate') : pick ? t('Your car is on its way') : t('Your tyres are on their way'), style: ts(18, w: 650)), if (go) Text(p >= 1 ? t('Now') : t('{n} min', {'n': min}), style: ts(58, w: 800, h: 1.05, tab: true))]); })),
                                      SizedBox(height: 128, child: Crew(o.service, h: 128)),
                                    ]),
                                    const SizedBox(height: 12),
                                    if (o.otp.isNotEmpty) Tile(bg: C.marigold, r: 22, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), child: Row(children: [Expanded(child: Text(pick ? t('Car handover code') : t('Delivery code'), style: ts(18, w: 750))), Text(o.otp, style: ts(32, w: 800, tab: true, ls: .03))])),
                                    const SizedBox(height: 10),
                                    Text(t('Sample journey for this demo. In the live app the map follows the driver’s phone.'), style: ts(14)),
                                  ])))))),
            ]));
      });
}
