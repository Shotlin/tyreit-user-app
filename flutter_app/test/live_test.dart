// The connected build against a running test backend: the calls the screens make, with a test dealer doing
// the shop's part. Skipped unless run as:
//   flutter test test/live_test.dart --dart-define=API_URL=http://localhost:4400
// The backend must return sign-in codes (local development), and it keeps the orders this places.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tyreit/core/actions.dart';
import 'package:tyreit/core/live.dart';
import 'package:tyreit/core/rules.dart';
import 'package:tyreit/core/store.dart';
import 'package:tyreit/data/api.dart';
import 'package:tyreit/data/catalog.dart';
import 'package:tyreit/data/config.dart';
import 'package:tyreit/data/partners.dart';
import 'package:tyreit/data/vehicles.dart';

/// Each brand's test dealer in the backend's seed. A number may ask for only a few codes a day, so the run
/// takes the first that still may.
const dealers = {'mrf': '+919000000101', 'ceat': '+919000000102', 'apollo': '+919000000103', 'jk': '+919000000104', 'bridgestone': '+919000000105'};

Future<({String brand, String token})> shopSignIn() async {
  for (final e in dealers.entries) {
    final r = await http.post(Uri.parse('$apiUrl/v1/auth/otp/request'), headers: {'content-type': 'application/json'}, body: jsonEncode({'phone': e.value, 'audience': 'partner'}));
    if (r.statusCode == 429) continue;
    final asked = jsonDecode(r.body) as Map;
    final j = await call('POST', '/v1/auth/otp/verify', {'requestId': asked['requestId'], 'code': asked['devCode'], 'acceptPrivacy': true});
    return (brand: e.key, token: j['accessToken'] as String);
  }
  fail('every test dealer is rate limited');
}

Future<Map<String, dynamic>> call(String method, String path, [Map<String, Object?>? body, String? token]) async {
  final q = http.Request(method, Uri.parse('$apiUrl$path'));
  if (token != null) q.headers['authorization'] = 'Bearer $token';
  if (method == 'POST') q.headers['idempotency-key'] = newKey();
  if (method != 'GET') {
    q.headers['content-type'] = 'application/json';
    q.body = jsonEncode(body ?? const {});
  }
  final r = await http.Response.fromStream(await q.send());
  expect(r.statusCode, lessThan(300), reason: '$method $path -> ${r.body}');
  return (jsonDecode(r.body) as Map).cast<String, dynamic>();
}

Future<T> answered<T>(T? Function() ask) async {
  for (var i = 0; i < 100; i++) {
    final v = ask();
    if (v != null) return v;
    await Future.delayed(const Duration(milliseconds: 100));
  }
  fail('the server did not answer');
}

void main() {
  test('sign in, order, pay, change, deliver, return, cancel', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // the test binding would otherwise answer every request with 400
    SharedPreferences.setMockInitialValues({});
    await store.load();

    await Remote.catalogue();
    expect(tyres.length, greaterThan(20));
    expect(vehicles, isNotEmpty);
    expect(partners, isNotEmpty);
    expect(localities, isNotEmpty);

    final phone = '98${DateTime.now().millisecondsSinceEpoch % 100000000}'.padRight(10, '0');
    final asked = await Remote.requestCode(phone);
    await Remote.verify(asked.id, asked.code, phone, 'Live test');
    expect(Api.signedIn, true);
    await Remote.sync();

    final car = vehicles.first;
    final near = localities.firstWhere((l) => canPickup(l.pin) && deliveryRate(l.pin) != null);
    store.set((s) {
      s.cars = [MyCar(id: 'C1', vehicle: car.id, variant: 0, year: DateTime.now().year - 2, plate: '', km: '')];
      s.car = 'C1';
      s.pin = near.pin;
    });
    final signedInShop = await shopSignIn();
    final dealer = signedInShop.token;
    // A different tyre each order, starting somewhere else each run, so repeats do not sell one out.
    final shelf = tyres.where((t) => t.brand == signedInShop.brand && t.seg == Segment.passengerCar && t.isNew && !t.isTube && t.stock == Stock.inStock).toList();
    var next = DateTime.now().millisecondsSinceEpoch % shelf.length;

    /// Fills the cart and picks the first day and time the server has free.
    Future<void> basket(Service service, {String? address}) async {
      store.setQty(shelf[next++ % shelf.length].sku, 2);
      Remote.forgetTimes();
      store.set((s) => s.draft = makeDraft(s).copy(service: service, address: address, agree: true));
      for (final day in days(store).skip(1)) {
        final free = await answered(() => Remote.times(service, dayKey(day)));
        if (free.isEmpty) continue;
        store.set((s) => s.draft = s.draft!.copy(date: dayKey(day), slot: free.first));
        return;
      }
      fail('no free time for $service');
    }

    Future<Order> order() async {
      final estimate = await answered(() => Remote.billFor(store));
      final held = await Remote.hold();
      expect(held.bill.total, estimate.total);
      expect((held.pay, held.ask), (Pay.hold, true));
      final paid = await Remote.pay(held, 'upi');
      Remote.placed(paid);
      expect((paid.pay, paid.mayPay, paid.due), (Pay.paid, false, 0));
      expect(paid.otp, isNotEmpty);
      expect(store.cart, isEmpty);
      return paid;
    }

    /// The shop's next step, then what the customer's app reads back.
    Future<Order> shop(Order o, String step, [Map<String, Object?>? body]) async {
      final parts = (await call('GET', '/v1/partner/orders?limit=50', null, dealer))['items'] as List;
      final part = parts.firstWhere((p) => p['orderNumber'] == o.id);
      if (step == (o.service == Service.delivery ? 'dispatch' : 'handover')) {
        // Tyres may not leave without the seller's invoice: a made-up one for the test order.
        final up = await http.post(Uri.parse('$apiUrl/v1/files?purpose=invoice'), headers: {'authorization': 'Bearer $dealer', 'content-type': 'application/pdf'}, body: utf8.encode('%PDF-1.4\n% test invoice\n%%EOF'));
        final price = o.subs.expand((x) => x.lines).fold(0, (n, l) => n + l.price * l.qty) * 100;
        await call('POST', '/v1/partner/orders/${part['id']}/invoice', {'fileId': jsonDecode(up.body)['fileId'], 'invoiceNumber': 'TEST-${o.id}', 'amountPaise': price}, dealer);
      }
      await call('POST', '/v1/partner/orders/${part['id']}/$step', body, dealer);
      return Remote.refresh(o);
    }

    // Fitted at the service partner.
    await basket(Service.showroom);
    var o = await order();
    expect(stageOf(o), Stage.confirmed);
    expect(store.cars.single.id.length, 36, reason: 'the vehicle was saved on the server');

    // A new time, priced and confirmed by the server.
    Remote.forgetTimes();
    final free = await answered(() => Remote.times(o.service, o.date));
    // The list of times does not know which shop supplies the order, so a listed one can still be refused.
    for (final slot in free.reversed.where((f) => f != o.slot)) {
      try {
        final preview = await Remote.preview(o, slot: slot);
        expect(preview.difference, 0);
        o = await Remote.confirm(o, preview.id);
        expect(o.slot, slot);
        break;
      } on ApiError catch (e) {
        expect(e.code, 'SLOT_UNAVAILABLE');
      }
    }

    o = await shop(o, 'accept');
    expect(stageOf(o), Stage.reserved);
    o = await shop(o, 'ready');
    expect(stageOf(o), Stage.ready);
    o = await shop(o, 'handover', {'otp': o.otp});
    expect(stageOf(o), Stage.done);
    await Remote.changeRequest(o, type: 'replacement', lineId: o.subs.first.lines.first.lid!, reason: 'Live test');
    await Remote.ticket(topic: Remote.topicOf('Warranty'), orderSid: o.sid, message: 'Live test');
    expect(store.tickets, isNotEmpty);

    // Delivered to the door.
    store.set((s) => s.addresses = [Address(id: 'A1', label: 'Home', name: 'Live test', phone: phone, line: '1 Test Road', pin: near.pin)]);
    await basket(Service.delivery, address: 'A1');
    var d = await order();
    d = await shop(d, 'accept');
    d = await shop(d, 'ready');
    d = await shop(d, 'dispatch');
    expect(stageOf(d), Stage.transit);
    d = await shop(d, 'handover', {'otp': d.otp});
    expect(stageOf(d), Stage.done);

    // Changed their mind.
    await basket(Service.showroom);
    var x = await order();
    await Remote.cancel(x);
    x = store.order(x.id)!;
    expect(x.subs.single.status, SubStatus.refunded);
    expect(stageOf(x), null);

    // A fresh phone would see the same things.
    final ids = {o.id, d.id, x.id};
    store.set((s) {
      s.orders = [];
      s.cars = [];
      s.addresses = [];
      s.visits = [];
    });
    await Remote.sync();
    expect({for (final y in store.orders) y.id}, ids);
    expect(store.cars, hasLength(1));
    expect(store.addresses, hasLength(1));

    await Remote.visit(services: ['alignment'], date: dayKey(days(store)[2]), slot: '11 AM');
    expect(store.visits.where((v) => !v.cancelled), hasLength(1));
    await Remote.cancelVisit(store.visits.first.id);
    expect(store.visits.where((v) => !v.cancelled), isEmpty);
    await Remote.signOut();
    expect((Api.signedIn, store.orders.length), (false, 0));
  }, skip: online ? false : 'needs --dart-define=API_URL=', timeout: const Timeout(Duration(minutes: 2)));
}
