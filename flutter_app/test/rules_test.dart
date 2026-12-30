// Business rules, straight from the client PDF.
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tyreit/core/actions.dart';
import 'package:tyreit/core/feel.dart';
import 'package:tyreit/core/invoice.dart';
import 'package:tyreit/core/rules.dart';
import 'package:tyreit/core/store.dart';
import 'package:tyreit/data/catalog.dart';
import 'package:tyreit/data/config.dart';
import 'package:tyreit/data/hi.dart';
import 'package:tyreit/data/hi_client.dart';
import 'package:tyreit/data/hi_more.dart';
import 'package:tyreit/data/partners.dart';
import 'package:tyreit/data/vehicles.dart';

const swift = MyCar(id: 'c', vehicle: 'swift', variant: 0, year: 2022), four = [Line('milaze-1856515', 4)];
void start([List<Line> cart = four]) {
  store.reset();
  store.set((s) {
    s.user = (name: 'A', phone: '9876543210');
    s.cars = [swift];
    s.car = 'c';
    s.cart = cart;
    s.draft = makeDraft(s);
  });
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    Feel.mute = true;
    // A morning with the whole day still ahead.
    clock = () => DateTime(2027, 3, 10, 9);
  });
  for (final q in ['185/65R15', '185 65 15', '1856515', '185-65-r15', '185/65 R15 88H']) {
    test('size typed as $q', () => expect(normaliseSize(q), '185/65 R15'));
  }
  test('a short number is not a size', () => expect(normaliseSize('18565'), null));
  test('fit needs the exact size, never the rim alone', () {
    for (final x in tyres) {
      expect(fit(x, swift), x.size == '185/65 R15' && x.seg == Segment.passengerCar ? Fit.fits : Fit.no, reason: x.sku);
    }
    expect(fit(tyres.first, null), Fit.unknown);
  });
  test('prices end in 99, skus are unique', () {
    for (final x in tyres) {
      expect(x.price > 200 && x.price % 100 == 99 && x.mrp % 100 == 99 && x.mrp >= x.price, true, reason: x.sku);
    }
    expect(tyres.map((x) => x.sku).toSet().length, tyres.length);
  });
  test('first service partner fitting is free, extras are not', () {
    final b = makeBill(four, Service.showroom, '284001', ['alignment', 'balancing'], false);
    expect((b.fitting, b.fittingFree, b.extras, b.total), (0, true, 709, b.tyres + 709));
  });
  test('the second fitting is charged', () => expect(makeBill(four, Service.showroom, '284001', [], true).fitting, 300));
  test('pickup is never free and adds its fee', () {
    final b = makeBill(four, Service.pickup, '284001', [], false);
    expect((b.fitting, b.fee), (300, 129));
  });
  for (final (pin, r) in [('284001', 50), ('284127', 70), ('284201', 100), ('284401', null)]) {
    test('delivery slab $pin', () => expect(deliveryFee(4, pin), r == null ? null : r * 4));
  }
  test('pickup only within 15 km of a service partner', () {
    for (final l in localities) {
      expect(canPickup(l.pin), zones[l.pin]!.km <= 15, reason: l.name);
    }
    expect((canPickup('284001'), canPickup('284201'), canPickup('284401')), (true, false, false));
  });
  test('delivery is at least 50 a tyre', () => expect(zones.keys.every((p) => deliveryRate(p) == null || deliveryRate(p)! >= 50), true));
  test('unknown PIN: no delivery, no pickup', () => expect((deliveryFee(1, '110001'), canPickup('110001')), (null, false)));
  test('delivery never bills fitting or extras', () {
    final b = makeBill(four, Service.delivery, '284001', ['alignment'], false);
    expect(b.fitting + b.extras, 0);
  });
  test('warnings: mixed size, mixed model, stock', () {
    List<String> w(List<String> k) {
      start([for (final x in k) Line(x, 2)]);
      return [for (final x in cartWarnings(store)) x.id];
    }

    expect(w(['milaze-1856515']), isEmpty);
    expect(w(['milaze-1856515', 'amazer-1658014']), contains('size'));
    expect(w(['milaze-1856515', 'amazer-1856515']), contains('mix'));
    expect(w(['sturdo-1856515']), contains('stock'));
  });
  test('one part of the order for each service partner', () {
    expect(bySeller(const [Line('milaze-1856515', 2), Line('ecotred-1856515', 2)]).length, 1);
    expect(bySeller(const [Line('milaze-1856515', 2), Line('muscle-100020', 2)]).length, 2);
  });
  test('paid: tyres reserved, cart emptied, offer used once', () {
    start();
    final o = place(Pay.paid, 'upi');
    expect((stageOf(o), store.cart.length, store.firstUsed), (Stage.reserved, 0, true));
  });
  test('pending keeps the free fitting until the bank pays, and is never shown as paid', () {
    start();
    final o = place(Pay.pending, 'upi');
    expect((store.firstUsed, stageOf(o), o.pay), (false, Stage.confirmed, Pay.pending));
    settle(o.id, true);
    expect((store.firstUsed, store.order(o.id)!.pay), (true, Pay.paid));
  });
  test('a failed bank answer never becomes an order', () {
    start();
    final o = place(Pay.pending, 'upi');
    settle(o.id, false);
    expect((store.order(o.id)!.pay, isActive(store.order(o.id)!), store.firstUsed), (Pay.failed, false, false));
  });
  test('cancelling one partner refunds only its tyres, the last one the rest', () {
    start(const [Line('milaze-1856515', 2), Line('muscle-100020', 2)]);
    store.set((s) => s.draft = s.draft!.copy(extras: ['alignment']));
    final o = place(Pay.paid, 'upi'), a = refundOf(o, 0);
    expect(a, o.subs[0].sum);
    cancelSub(o.id, 0);
    expect(a + refundOf(store.order(o.id)!, 1), o.bill.total);
    cancelSub(o.id, 1);
    expect(stageOf(store.order(o.id)!), null);
  });
  test('no change once the tyres are ready', () {
    start();
    final o = place(Pay.paid, 'upi');
    Order at(Stage s) => o.copy(subs: [o.subs[0].copy(stage: s)]);
    expect([for (final s in [Stage.transit, Stage.ready, Stage.completed]) canChange(at(s))], [true, false, false]);
  });
  test('stock-check orders start on day three', () {
    start(const [Line('sturdo-1856515', 4)]);
    expect(needsCheck(store), true);
    expect(dayKey(days(store).first), dayKey(nextDays(1, 3).first));
  });
  test('every day has a free slot and a free one is offered', () {
    start();
    for (final d in days(store)) {
      expect(freeSlots(dayKey(d)), isNotEmpty);
    }
    expect(freeSlots(store.draft!.date), contains(store.draft!.slot));
  });
  test('hold: race and offline book nothing', () async {
    start();
    store.set((s) => s.bench = s.bench.copy(race: true));
    await expectLater(reserve(), throwsA(isA<Taken>()));
    expect(store.hold, null);
    store.set((s) => s.bench = const Bench(offline: true));
    await expectLater(reserve(), throwsA(isA<Offline>()));
    expect(store.hold, null);
    store.set((s) => s.bench = const Bench());
    await reserve();
    expect(store.hold!.key, cartKey(store));
  });
  test('quantity stops at what the vehicle takes', () {
    start();
    store.setQty('milaze-1856515', 99);
    expect(store.cart.first.qty, 5);
    store.setQty('muscle-100020', 99);
    expect(store.cart.last.qty, 11);
  });
  test('search: size, car, brand, model; junk finds nothing', () {
    expect((searchAll('1856515').tyres.length, searchAll('swift').cars.length, searchAll('mrf').brands.length), (5, 1, 1));
    expect(searchAll('milaze').tyres, isNotEmpty);
    final z = searchAll('qqqq');
    expect(z.tyres.length + z.cars.length + z.brands.length, 0);
  });
  test('sidewall: size and age are read out of messy text', () {
    expect(readSidewall('TUBELESS CEAT 185/65 R15 88H DOT XY12 AB3 2323').size, '185/65 R15');
    expect(readSidewall('TUBELESS CEAT 185/65 R15 88H DOT XY12 AB3 2323').dot, '2323');
    expect(readSidewall('hello world').size, null);
  });
  test('help me choose: only the asked size, never sold out, never a dead end', () {
    for (final road in ['City', 'Highway', 'Rain']) {
      final l = choose((road: road, care: 'price', kmDay: 30), '185/65 R15');
      expect(l, isNotEmpty);
      expect(l.every((p) => p.t.size == '185/65 R15' && p.t.stock != Stock.out), true);
      expect(l.first.why, isNotEmpty);
      expect(l.first.t.use, road);
    }
  });
  test('tyre age and depth', () {
    final now = DateTime(2026, 6, 10);
    expect(tyreAge('2323', now)!, closeTo(3, .1));
    expect([tyreAge('5499', now), tyreAge('0023', now), tyreAge('12', now), tyreAge('4026', now)], everyElement(null));
    expect([depthHealth(1.5), depthHealth(1.6), depthHealth(3)], [Health.now, Health.soon, Health.good]);
    expect([ageHealth(4), ageHealth(6), ageHealth(11)], [Health.good, Health.soon, Health.now]);
  });
  test('size arithmetic', () {
    expect(sizeMath('185/65 R15').dia, closeTo(621.5, .1));
    expect(trueSpeed(100, '185/65 R15', '185/65 R15'), 100);
    expect(trueSpeed(100, '165/80 R14', '185/65 R15'), closeTo(100.3, .3));
  });
  test('everything survives closing the app', () {
    start();
    place(Pay.paid, 'upi');
    store.set((s) {
      s.checks = [const Check(at: 1, mm: [1, 2, 3, 4], dot: '2323')];
      s.visits = [const Visit(id: 'v', date: '2027-01-02', slot: '9 AM', services: ['balancing'])];
      s.remind = {'pressure': 5};
      s.refer = 'TYABC';
    });
    final a = jsonEncode(store);
    store.reset();
    expect(store.orders, isEmpty);
    store.restore(a);
    expect(jsonEncode(store), a);
  });
  test('invoices: each partner and Tyre It add up to what was paid', () async {
    start(const [Line('milaze-1856515', 2), Line('muscle-100020', 2)]);
    store.set((s) => s.draft = s.draft!.copy(extras: ['alignment', 'balancing']));
    final o = place(Pay.paid, 'upi');
    var sum = 0;
    for (final i in [0, 1, -1]) {
      sum += invoiceRows(o, i).fold(0, (n, r) => n + r.$2);
      final pdf = await invoicePdf(o, i);
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    }
    expect(sum, o.bill.total);
  });
  test('Hindi keeps every placeholder', () {
    for (final e in {...hiBase, ...hiMore, ...hiClient}.entries) {
      List<String?> k(String s) => [for (final m in RegExp(r'\{\w+\}').allMatches(s)) m[0]]..sort();
      expect(k(e.value), k(e.key), reason: e.key);
    }
  });

  // ---- The client's change list, December 2026
  test('MRF is shown first', () {
    expect(brands.first.id, 'mrf');
    expect(runFilter(const Filter(), swift).first.brand, 'mrf');
    expect(searchAll('1856515').tyres.first.brand, 'mrf');
    expect(choose((road: 'City', care: 'price', kmDay: 30), '185/65 R15'), isNotEmpty);
  });
  test('every class of vehicle has tyres, and each vehicle finds its own', () {
    for (final seg in Segment.values) {
      expect(tyres.where((t) => t.seg == seg && !t.isTube), isNotEmpty, reason: seg.name);
    }
    expect(tyres.where((t) => t.isTube), isNotEmpty);
    for (final v in vehicles) {
      for (var i = 0; i < v.variants.length; i++) {
        final car = MyCar(id: 'x', vehicle: v.id, variant: i, year: v.variants[i].to);
        for (final size in mySizes(car)) {
          expect(tyres.where((t) => t.isNew && !t.isTube && t.seg == v.seg && t.size == size), isNotEmpty, reason: '${v.name} $size');
        }
        expect(tyresFor(car), isNotEmpty, reason: v.name);
      }
    }
  });
  test('vehicle years go back fifteen years, never further', () {
    final oldest = DateTime.now().year - 15;
    for (final v in vehicles) {
      expect(v.from, greaterThanOrEqualTo(oldest), reason: v.name);
      for (var y = v.from; y <= v.to; y++) {
        expect(v.versionsIn(y), isNotEmpty, reason: '${v.name} $y');
      }
    }
  });
  test('retread and refurbished stay in their own section', () {
    expect(tyres.where((t) => !t.isNew), isNotEmpty);
    expect(runFilter(const Filter(mine: false), null).every((t) => t.isNew && !t.isTube), true);
    expect(runFilter(const Filter(mine: false, renewed: true), null).every((t) => !t.isNew && t.tread != null), true);
  });
  test('today is offered, at least 30 minutes after paying', () {
    start();
    expect(dayKey(days(store).first), '2027-03-10');
    clock = () => DateTime(2027, 3, 10, 9, 40);
    expect(tooSoon('2027-03-10', '10 AM'), true);
    expect(tooSoon('2027-03-10', '11 AM'), false);
    expect(freeSlots('2027-03-10').first, asap);
    expect(freeSlots('2027-03-10'), isNot(contains('10 AM')));
    expect(tooSoon('2027-03-10', '12 – 3 PM'), false);
    clock = () => DateTime(2027, 3, 10, 18, 45);
    expect(freeSlots('2027-03-10'), isEmpty);
    expect(dayKey(days(store).first), '2027-03-11');
  });
  test('tyres for a second vehicle are not a mistake', () {
    start(const [Line('milaze-1856515', 4)]);
    store.set((s) => s.cars = [...s.cars, const MyCar(id: 'b', vehicle: 'activa', variant: 1, year: 2016)]);
    store.setQty('zapper-9010010', 2, 'b');
    expect(cartWarnings(store), isEmpty);
    store.setQty('zapper-9010010', 2, otherVehicle);
    expect(cartWarnings(store), isEmpty);
  });
  test('modify order: a dearer size is paid for, the bill still adds up', () {
    start();
    final o = place(Pay.paid, 'upi'), was = o.bill.total, dear = tyreBySku('ecotred-2156017');
    final changed = [SubOrder(o.subs[0].seller, [Line(dear.sku, 4, dear.price)], o.subs[0].stage)];
    final b = orderBill(o, changed, o.extras, '284001');
    expect(b.tyres, dear.price * 4);
    expect(b.total, was + (dear.price - o.subs[0].lines.first.price) * 4);
  });
  test('no one is ever shown a shop name or an owner', () {
    for (final p in partners) {
      expect('${p.area} ${p.address}'.toLowerCase(), isNot(anyOf(contains('mrf'), contains('showroom'))));
    }
  });
}
