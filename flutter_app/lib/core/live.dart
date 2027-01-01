// The connected build: the server's catalogue, orders and money are poured into the same lists and store the
// screens already read, so nothing looks different. Used only when [online].
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import '../data/api.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import '../data/partners.dart';
import '../data/vehicles.dart';
import 'rules.dart';
import 'store.dart';

typedef Json = Map<String, dynamic>;

Json _m(Object? x) => (x as Map).cast<String, dynamic>();
List<Json> _l(Object? x) => [for (final e in x as List? ?? const []) _m(e)];
int _rs(Object? paise) => (((paise as num?) ?? 0) / 100).round();
bool _synced(String? id) => id != null && id.length == 36;

const _segments = {'two_wheeler': Segment.twoWheeler, 'three_wheeler': Segment.threeWheeler, 'passenger_car': Segment.passengerCar, 'scv': Segment.scv, 'lcv': Segment.lcv, 'hcv': Segment.hcv, 'tractor': Segment.tractor, 'otr': Segment.otr};
const _conditions = {'new': Condition.brandNew, 'retread': Condition.retread, 'refurbished': Condition.refurbished};

/// Carrying capacity of the load indexes we list.
const _loadKg = {'42': 150, '47': 175, '52': 200, '53': 206, '54': 212, '57': 230, '62': 265, '74': 375, '75': 387, '76': 400, '81': 462, '83': 487, '84': 500, '85': 515, '86': 530, '87': 545, '88': 560, '89': 580, '94': 670, '95': 690, '96': 710, '104': 900, '106': 950, '113': 1150, '128': 1800, '138': 2360, '146': 3000, '152': 3550};

/// The app writes '11 AM' and '12 – 3 PM'; the server writes '11:00' and '12:00-15:00'.
const _windows = ['09:00-12:00', '12:00-15:00', '15:00-18:00'];
String slotOut(String s) {
  if (s == asap) return asap;
  final w = Config.windows.indexOf(s);
  if (w >= 0) return _windows[w];
  return '${'${slotHours(s).from}'.padLeft(2, '0')}:00';
}

String slotIn(String s) {
  if (s == asap) return asap;
  final w = _windows.indexOf(s);
  if (w >= 0) return Config.windows[w];
  final h = int.tryParse(s.split(':').first);
  return h == null ? s : '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}';
}

String _serviceOut(Service s) => switch (s) { Service.showroom => 'partner', Service.pickup => 'pickup', Service.delivery => 'delivery' };
Service _serviceIn(Object? s) => s == 'pickup' ? Service.pickup : s == 'delivery' ? Service.delivery : Service.showroom;

class Remote {
  static bool ready = false;
  static String support = '';

  /// Product ids of the server by the app's stock codes, and back.
  static final ids = <String, String>{}, skus = <String, String>{};

  /// Server ids of each vehicle's versions, in the order the app numbers them.
  static final variants = <String, List<String>>{};

  // ------------------------------------------------------------------ catalogue
  static Future<void> catalogue() async {
    final c = await Api.send('GET', '/v1/config');
    final res = await Future.wait<Object>([
      Api.send('GET', '/v1/brands'), Api.all('/v1/products', const {'type': 'tyre'}), Api.all('/v1/products', const {'type': 'tube'}),
      Api.send('GET', '/v1/vehicles'), Api.send('GET', '/v1/localities'), Api.send('GET', '/v1/service-partners'),
    ]);
    _settings(c);
    otherBrands
      ..clear()
      ..addAll([for (final b in _l((res[0] as Map)['items'])) if (!brands.any((x) => x.id == b['id'])) Brand(b['id'], b['name'], b['tagline'] ?? '')]);
    ids.clear();
    skus.clear();
    final listed = <Tyre>[];
    for (final p in [...res[1] as List<Json>, ...res[2] as List<Json>]) {
      final t = _tyre(p);
      if (t == null) continue;
      listed.add(t);
      ids[t.sku] = p['id'];
      skus[p['id']] = t.sku;
    }
    // MRF first, as the client asked, whatever order the server answers in.
    listed.sort((a, b) => brandRank(a.brand).compareTo(brandRank(b.brand)));
    loadTyres(listed);
    _vehicles(_l((res[3] as Map)['items']));
    final places = [for (final l in _l((res[4] as Map)['items'])) Locality(l['name'], l['pin'], (l['lat'] as num).toDouble(), (l['lng'] as num).toDouble())];
    final shops = [for (final p in _l((res[5] as Map)['items'])) _partner(p)];
    if (places.isNotEmpty && shops.isNotEmpty) loadPlaces(shops, places);
    ready = true;
  }

  static void _settings(Json c) {
    support = c['supportPhone'] as String? ?? '';
    Config.pickupFee = _rs(c['pickupFeePaise']);
    Config.pickupMaxKm = (c['pickupRadiusKm'] as num).round();
    Config.holdMinutes = c['holdMinutes'] as int;
    Config.sameDayBufferMinutes = c['sameDayBufferMinutes'] as int;
    Config.slabs = [for (final s in _l(c['deliverySlabs'])) (km: (s['uptoKm'] as num).round(), perTyre: _rs(s['perTyrePaise']))];
    final most = _m(c['maxQtyBySegment']);
    Config.maxQty = [for (final k in _segments.keys) (most[k] as num?)?.toInt() ?? 4];
    final ex = _l(c['extras']);
    if (ex.isNotEmpty) {
      extras
        ..clear()
        ..addAll([for (final e in ex) Extra(e['code'], e['name'], e['description'] ?? '', e['perTyre'] == true, _rs(e['pricePaise']), _rs(e['wasPaise'] ?? e['pricePaise']))]);
    }
  }

  static Tyre? _tyre(Json p) {
    final price = p['price'] as Map?, seg = _segments[p['segment']], cond = _conditions[p['condition']];
    if (price == null || seg == null || cond == null) return null;
    final re = p['retread'] as Map?, load = p['loadIndex'] as String? ?? '';
    final made = int.tryParse(re?['manufactured'] as String? ?? '');
    return Tyre(
      sku: p['sku'], brand: p['brandId'], name: p['name'], pattern: p['pattern'] ?? '', use: p['use'] ?? 'City', size: p['size'], load: load, speed: p['speedRating'] ?? '',
      price: _rs(price['pricePaise']), mrp: _rs(price['mrpPaise']),
      stock: switch (p['availability']) { 'out_of_stock' => Stock.out, 'needs_confirmation' => Stock.confirm, _ => Stock.inStock },
      months: (p['warrantyMonths'] as num?)?.toInt() ?? 0, kg: _loadKg[load] ?? 0, seg: seg, type: p['type'] == 'tube' ? ProductType.tube : ProductType.tyre, condition: cond,
      tubeless: p['tubeType'] == 'tubeless', tread: (re?['treadDepthMm'] as num?)?.toDouble(), age: made == null || made < 2000 ? null : (DateTime.now().year - made) * 12,
    );
  }

  /// The server has the fitment; the pictures are ours. A model we have not drawn borrows one of its own class.
  static final _art = List<Vehicle>.of(vehicles);
  static void _vehicles(List<Json> list) {
    if (list.isEmpty) return;
    variants.clear();
    final out = <Vehicle>[];
    for (final v in list) {
      final seg = _segments[v['segment']] ?? Segment.passengerCar, model = '${v['model']}'.toLowerCase();
      final art = _art.where((a) => a.seg == seg && model.contains(a.model.toLowerCase().split(' ').first)).firstOrNull ?? _art.where((a) => a.seg == seg).firstOrNull ?? _art.first;
      final vs = _l(v['variants']), from = (v['yearFrom'] as num).toInt(), to = (v['yearTo'] as num).toInt();
      if (vs.isEmpty) continue;
      variants[v['id']] = [for (final x in vs) x['id'] as String];
      out.add(Vehicle(v['id'], v['make'], v['model'], art.type, art.img, seg, [for (final x in vs) Variant(x['name'], x['frontSize'], rear: x['rearSize'] == x['frontSize'] ? null : x['rearSize'], from: from, to: to)], art.ar, art.wheels));
    }
    // The ones the home page opens with come first.
    out.sort((a, b) => (a.img == 'car-swift' ? 0 : 1).compareTo(b.img == 'car-swift' ? 0 : 1));
    vehicles
      ..clear()
      ..addAll(out);
  }

  static Partner _partner(Json p) => Partner(p['id'], p['locality'] ?? '', p['address'] ?? '', p['phone'] ?? '', '${p['whatsapp'] ?? p['phone'] ?? ''}'.replaceAll(RegExp(r'\D'), ''), p['openHours'] ?? '', (p['lat'] as num?)?.toDouble() ?? 0, (p['lng'] as num?)?.toDouble() ?? 0, Segment.values.toSet());

  // ------------------------------------------------------------------ sign-in
  static Future<({String id, String code})> requestCode(String phone) async {
    final j = await Api.send('POST', '/v1/auth/otp/request', body: {'phone': '+91$phone', 'audience': 'customer'});
    return (id: j['requestId'] as String, code: j['devCode'] as String? ?? '');
  }

  static Future<void> verify(String requestId, String code, String phone, String name) async {
    final j = await Api.send('POST', '/v1/auth/otp/verify', body: {'requestId': requestId, 'code': code, 'name': ?(name.isEmpty ? null : name), 'acceptPrivacy': true, 'lang': store.lang, 'device': 'Tyre It'});
    await Api.keep(j);
    final u = _m(j['user']);
    store.set((s) {
      // Another person's phone: nothing of the last one stays.
      if (s.user != null && s.user!.phone != phone) {
        s.orders = [];
        s.addresses = [];
        s.cars = [];
        s.car = null;
        s.tickets = [];
        s.visits = [];
      }
      s.user = (name: u['name'] as String? ?? name, phone: phone);
    });
    unawaited(sync().catchError((_) {}));
  }

  static Future<void> signOut() async {
    await Api.logout();
    clear();
  }

  static void clear() => store.set((s) {
        s.user = null;
        s.orders = [];
        s.addresses = [];
        s.tickets = [];
        s.visits = [];
        s.cars = [];
        s.car = null;
        s.refer = '';
        s.draft = null;
        s.hold = null;
      });

  // ------------------------------------------------------------------ what the server knows about this customer
  static Future<void>? _syncing;
  static Future<void> sync() => _syncing ??= _sync().whenComplete(() => _syncing = null);

  static Future<void> _sync() async {
    if (!Api.signedIn) return;
    final res = await Future.wait([
      Api.send('GET', '/v1/me'), Api.send('GET', '/v1/me/vehicles'), Api.send('GET', '/v1/me/addresses'), Api.send('GET', '/v1/orders', query: {'limit': '20'}),
      Api.send('GET', '/v1/visits'), Api.send('GET', '/v1/tickets'),
    ]);
    final cars = [for (final v in _l(res[1]['items'])) ?_car(v)], addresses = [for (final a in _l(res[2]['items'])) _address(a)];
    final orders = <Order>[];
    for (final o in await Future.wait([for (final o in _l(res[3]['items'])) if (o['status'] != 'expired') Api.send('GET', '/v1/orders/${o['id']}')])) {
      if (_shown(o)) orders.add(orderFrom(o));
    }
    final visits = [for (final v in _l(res[4]['items'])) Visit(id: v['id'], date: v['date'], slot: slotIn(v['slot']), services: List<String>.from(v['services']), cancelled: v['status'] == 'cancelled', carId: v['vehicleId'])];
    final tickets = <Ticket>[for (final k in _l(res[5]['items'])) _ticket(k)];
    final firstFree = res[0]['firstFittingFree'] != false;
    final code = '${(await Api.send('GET', '/v1/me/referral'))['code'] ?? ''}';
    store.set((s) {
      // Vehicles and addresses typed before signing in stay until they are first used.
      s.cars = [...cars, ...s.cars.where((c) => !_synced(c.id))];
      if (!s.cars.any((c) => c.id == s.car)) s.car = s.cars.firstOrNull?.id;
      s.addresses = [...addresses, ...s.addresses.where((a) => !_synced(a.id))];
      s.orders = orders;
      s.visits = visits;
      s.tickets = tickets;
      s.firstUsed = !firstFree;
      if (code.isNotEmpty) s.refer = code;
    });
  }

  static Ticket _ticket(Json k) => Ticket(id: '${k['number']}', order: k['orderId'], topic: '${k['topic']}', note: _l(k['messages']).isEmpty ? '' : '${_l(k['messages']).last['body']}', at: DateTime.parse(k['createdAt']).millisecondsSinceEpoch, status: k['status'] == 'open' ? 'Open' : '${k['status']}');

  static MyCar? _car(Json v) {
    for (final e in variants.entries) {
      final i = e.value.indexOf(v['variantId'] ?? '');
      if (i >= 0) return MyCar(id: v['id'], vehicle: e.key, variant: i, year: (v['year'] as num).toInt(), plate: v['plate'] ?? '', km: '${v['odometerKm'] ?? ''}');
    }
    return null;
  }

  static Address _address(Json a) => Address(id: a['id'], label: a['label'] ?? '', name: a['name'] ?? '', phone: '${a['phone'] ?? ''}'.replaceFirst('+91', ''), line: a['line'] ?? '', pin: a['pin'] ?? '', map: a['lat'] == null ? null : 'https://maps.google.com/?q=${a['lat']},${a['lng']}');

  /// An order nobody paid for and that ended is not worth keeping on screen.
  static bool _shown(Json o) {
    if (o['status'] == 'expired') return false;
    return !(o['status'] == 'cancelled' && o['paymentStatus'] == 'none');
  }

  static Order orderFrom(Json o) {
    final status = o['status'] as String, ps = o['paymentStatus'] as String;
    final paid = ps == 'paid' || ps.contains('refund');
    final unpaid = status == 'awaiting_payment' || status == 'awaiting_confirmation';
    final pay = paid ? Pay.paid : unpaid ? Pay.hold : Pay.failed;
    final subs = <SubOrder>[];
    for (final p in _l(o['parts'])) {
      final st = p['status'] as String, partner = _m(p['partner']);
      if (!partners.any((x) => x.id == partner['id'])) partners.add(_partner(partner));
      final gone = st == 'cancelled';
      subs.add(SubOrder(
        partner['id'],
        [
          for (final l in _l(p['lines']))
            Line(skus[l['productId']] ?? _old(l), (l['qty'] as num).toInt(), _rs(l['unitPricePaise']), o['vehicleId'], l['id']),
        ],
        switch (st) { 'accepted' => Stage.reserved, 'ready' => Stage.ready, 'in_transit' => Stage.transit, 'fulfilled' => Stage.done, 'completed' => Stage.completed, _ => Stage.confirmed },
        gone ? (paid ? SubStatus.refunded : SubStatus.cancelled) : SubStatus.active,
      ));
    }
    final b = _m(o['bill']);
    return Order(
      id: '${o['number']}', sid: o['id'], at: DateTime.parse(o['createdAt']).millisecondsSinceEpoch, subs: subs, service: _serviceIn(o['service']), date: o['date'], slot: slotIn(o['slot']),
      address: o['address'] == null ? null : _address({'id': '', ..._m(o['address'])}), extras: List<String>.from(o['extras'] ?? const []),
      bill: Bill(tyres: _rs(b['itemsPaise']), fitting: _rs(b['fittingPaise']), fittingFree: b['fittingFree'] == true, extras: _rs(b['extrasPaise']), fee: _rs(b['serviceFeePaise']), total: _rs(b['totalPaise'])),
      pay: pay, ask: status == 'awaiting_payment' ? true : null, ref: '', method: '', carId: o['vehicleId'], otp: o['handoverOtp'] as String? ?? '',
      due: _rs(o['duePaise']), mayCancel: o['canCancel'] == true, mayModify: o['canModify'] == true, mayPay: o['canPay'] == true,
    );
  }

  /// A listing that has since gone from the shelves, rebuilt from the order line so it still shows.
  static String _old(Json l) {
    final sku = 'old-${l['productId']}';
    final brand = brands.where((b) => b.name == l['brandName']).firstOrNull?.id ?? '${l['brandName']}'.toLowerCase();
    keepTyre(Tyre(sku: sku, brand: brand, name: l['name'], pattern: '', use: 'City', size: l['size'], load: '', speed: '', price: _rs(l['unitPricePaise']), mrp: _rs(l['mrpPaise']), stock: Stock.out, months: (l['warrantyMonths'] as num?)?.toInt() ?? 0, kg: 0, seg: Segment.passengerCar, type: ProductType.tyre, condition: Condition.brandNew, tubeless: true));
    ids[sku] = l['productId'];
    return sku;
  }

  /// Reads one order again and puts it in place.
  static Future<Order> refresh(Order o) async {
    final fresh = orderFrom(await Api.send('GET', '/v1/orders/${o.sid}'));
    store.set((s) => s.orders = [for (final x in s.orders) x.id == fresh.id ? fresh : x]);
    return fresh;
  }

  static bool _polling = false;

  /// Looks again at every order that can still move, and redraws only if one did.
  static Future<void> poll() async {
    if (!Api.signedIn || _polling) return;
    _polling = true;
    try {
      for (final o in store.orders.where((o) => o.pay == Pay.pending || o.pay == Pay.hold || (o.pay == Pay.paid && o.subs.any((x) => x.status == SubStatus.active && x.stage != Stage.completed))).toList()) {
        final fresh = orderFrom(await Api.send('GET', '/v1/orders/${o.sid}'));
        if (jsonEncode(fresh.toJson()) != jsonEncode(store.order(o.id)?.toJson())) put(fresh, keepPlace: true);
      }
    } catch (_) {/* the next round tries again */} finally {
      _polling = false;
    }
  }

  static void put(Order o, {bool keepPlace = false}) => keepPlace && store.order(o.id) != null ? store.set((s) => s.orders = [for (final x in s.orders) x.id == o.id ? o : x]) : _add(o);

  static void _add(Order o) => store.set((s) => s.orders = [o, ...s.orders.where((x) => x.id != o.id)]);

  // ------------------------------------------------------------------ checkout
  /// The server takes an address or a vehicle by its own id, so one typed on the phone is saved there first.
  static Future<String?> saveCar(String? id) async {
    final c = store.cars.where((x) => x.id == id).firstOrNull;
    if (c == null || _synced(c.id)) return c?.id;
    final v = variants[c.vehicle];
    if (v == null) return null;
    final j = await Api.send('POST', '/v1/me/vehicles', body: {'variantId': v[c.variant], 'year': c.year, 'plate': ?(c.plate.isEmpty ? null : c.plate), 'odometerKm': ?int.tryParse(c.km)});
    final sid = j['id'] as String;
    store.set((s) {
      s.cars = [for (final x in s.cars) x.id == c.id ? MyCar(id: sid, vehicle: c.vehicle, variant: c.variant, year: c.year, plate: c.plate, km: c.km) : x];
      if (s.car == c.id) s.car = sid;
      s.cart = [for (final l in s.cart) l.car == c.id ? Line(l.sku, l.qty, l.price, sid) : l];
    });
    return sid;
  }

  static final _saving = <String, Future<String?>>{};

  /// Once, even if the price and the order ask at the same moment.
  static Future<String?> saveAddress(String? id) => _saving[id ?? ''] ??= _saveAddress(id).whenComplete(() {
        _saving.remove(id ?? ''); // returns this same future, which must not be waited on
      });

  static Future<String?> _saveAddress(String? id) async {
    final a = store.addresses.where((x) => x.id == id).firstOrNull;
    if (a == null || _synced(a.id)) return a?.id;
    final at = RegExp(r'(-?\d+\.\d+),\s*(-?\d+\.\d+)').firstMatch(a.map ?? '');
    final j = await Api.send('POST', '/v1/me/addresses', body: {'label': a.label, 'name': a.name, 'phone': '+91${a.phone}', 'line': a.line, 'pin': a.pin, 'lat': ?(at == null ? null : double.parse(at[1]!)), 'lng': ?(at == null ? null : double.parse(at[2]!))});
    final sid = j['id'] as String;
    store.set((s) {
      s.addresses = [for (final x in s.addresses) x.id == a.id ? Address(id: sid, label: a.label, name: a.name, phone: a.phone, line: a.line, pin: a.pin, map: a.map) : x];
      if (s.draft?.address == a.id) s.draft = s.draft!.copy(address: sid);
    });
    return sid;
  }

  static String _key(Store s) {
    final d = s.draft!;
    return '${s.cart.map((l) => '${l.sku}${l.qty}').join('|')};${d.service.name};${d.date};${d.slot};${d.address};${d.extras.join()};${s.car}';
  }

  static Map<String, Object?> _basket(Store s) {
    final d = s.draft!, here = s.addresses.where((a) => a.id == d.address).firstOrNull;
    final place = localityOf(d.service == Service.showroom ? s.pin : here?.pin ?? s.pin) ?? localities.first;
    return {
      'items': [for (final l in s.cart) {'productId': ids[l.sku], 'qty': l.qty}],
      'service': _serviceOut(d.service), 'date': d.date, 'slot': slotOut(d.slot), 'extras': d.service == Service.delivery ? const <String>[] : d.extras,
      if (d.service != Service.showroom && _synced(d.address)) 'addressId': d.address else ...{'lat': place.lat, 'lng': place.lng},
      'vehicleId': ?(_synced(s.car) ? s.car : null),
    };
  }

  static Bill _bill(Json b) => Bill(tyres: _rs(b['itemsPaise']), fitting: _rs(b['fittingPaise']), fittingFree: b['fittingFree'] == true, extras: _rs(b['extrasPaise']), fee: _rs(b['serviceFeePaise']), total: _rs(b['totalPaise']));

  static String _quoted = '';
  static ({String key, DateTime at}) _failed = (key: '', at: DateTime(0));
  static Bill? _quoteBill;

  /// The server's bill for what is in checkout. Until it answers, the app's own estimate shows.
  static Bill? billFor(Store s) {
    if (!Api.signedIn || s.draft == null || s.cart.isEmpty) return null;
    final k = _key(s);
    if (k == _quoted) return _quoteBill;
    // A price that just failed is not asked for again at every redraw.
    if (k == _failed.key && DateTime.now().difference(_failed.at).inSeconds < 5) return null;
    _quoted = k;
    _quoteBill = null;
    () async {
      try {
        // Pickup and delivery are priced from a saved address. Saving it changes the key, so this asks again.
        if (s.draft!.service != Service.showroom && !_synced(s.draft!.address)) {
          await saveAddress(s.draft!.address);
          return;
        }
        final q = await Api.send('POST', '/v1/quotes', body: _basket(s));
        if (_quoted == k) {
          _quoteBill = _bill(_m(q['bill']));
          store.set((_) {});
        }
      } catch (e) {
        // Asked again at the next redraw; checkout says why if it still fails.
        debugPrint('No quote: $e');
        _failed = (key: k, at: DateTime.now());
        if (_quoted == k) _quoted = '';
      }
    }();
    return null;
  }

  static final _times = <String, List<String>?>{};
  static void forgetTimes() => _times.clear();

  /// The times the server has free on a day. Null until it answers.
  static List<String>? times(Service service, String day) {
    final a = store.draft?.address, address = _synced(a) ? a : null, k = '${service.name}|$day|${address ?? ''}';
    if (_times.containsKey(k)) return _times[k];
    _times[k] = null;
    Api.send('GET', '/v1/slots', query: {'service': _serviceOut(service), 'date': day, 'addressId': ?address}).then((j) {
      final free = _times[k] = [for (final x in _l(j['items'])) if (x['available'] != false) slotIn(x['time'])];
      store.set((s) => _fitDraft(s, service, day, free));
    }).catchError((_) {
      _times.remove(k);
    });
    return null;
  }

  /// Moves what is picked in checkout onto a time the server really has.
  static void _fitDraft(Store s, Service service, String day, List<String> free) {
    final d = s.draft;
    if (d == null || d.service != service || d.date != day || free.contains(d.slot)) return;
    if (free.isNotEmpty) {
      s.draft = d.copy(slot: free.first);
    } else if (fromKey(day).difference(DateTime.now()).inDays < 6) {
      s.draft = d.copy(date: dayKey(fromKey(day).add(const Duration(days: 1))));
    }
  }

  static ({String key, String quote, String action})? _pending;
  static ({String key, Order order})? _held;

  /// Places the order, which holds the tyres. No money moves yet.
  static Future<Order> hold() async {
    await saveCar(store.car);
    await saveAddress(store.draft!.address);
    final k = _key(store), held = _held;
    if (held != null && held.key == k && (store.hold?.until ?? 0) > DateTime.now().millisecondsSinceEpoch) return held.order;
    // What was held before a change of mind goes back on the shelf.
    if (held != null) unawaited(Api.send('POST', '/v1/orders/${held.order.sid}/cancel', body: const {'reason': 'Changed before payment'}, key: newKey()).then((_) {}).catchError((_) {}));
    _held = null;
    if (_pending?.key != k) {
      final q = await Api.send('POST', '/v1/quotes', body: _basket(store));
      _quoted = k;
      _quoteBill = _bill(_m(q['bill']));
      _pending = (key: k, quote: q['id'] as String, action: newKey());
    }
    final p = _pending!, helper = store.draft!.helper;
    final Json j;
    try {
      j = await Api.send('POST', '/v1/orders', body: {'quoteId': p.quote, 'acceptPolicies': true, 'helper': ?(helper == null ? null : {'name': helper.name, 'phone': '+91${helper.phone}'})}, key: p.action);
    } on ApiError {
      _pending = null;
      rethrow;
    }
    _pending = null;
    final o = orderFrom(j), until = j['holdExpiresAt'] == null ? DateTime.now().add(Duration(minutes: Config.holdMinutes)) : DateTime.parse(j['holdExpiresAt']);
    _held = (key: k, order: o);
    store.set((s) => s.hold = (until: until.millisecondsSinceEpoch, key: s.cart.map((l) => '${l.sku}${l.qty}').join('|')));
    return o;
  }

  /// The order now belongs to the list, and the basket is empty.
  static void placed(Order o) {
    _held = null;
    put(o);
    _times.clear();
    store.set((s) {
      s.cart = [];
      s.draft = null;
      s.hold = null;
    });
  }

  static final _payKeys = <String, String>{};

  /// The test payment. The server decides what happened; the app only reads it back.
  static Future<Order> pay(Order o, String method) async {
    final k = _payKeys.putIfAbsent('${o.sid}$method', newKey);
    final p = await Api.send('POST', '/v1/orders/${o.sid}/payment', body: {'method': method}, key: k);
    try {
      await Api.send('POST', '/v1/dev/payments/${p['providerOrderId']}/complete', body: const {'outcome': 'success'});
    } on ApiError catch (e) {
      // Already recorded on an earlier try whose answer never reached us: the order says what happened.
      if (e.code != 'INVALID_STATE' && e.code != 'CONFLICT') rethrow;
    }
    _payKeys.remove('${o.sid}$method');
    var fresh = orderFrom(await Api.send('GET', '/v1/orders/${o.sid}'));
    for (var i = 0; i < 5 && (fresh.pay != Pay.paid || fresh.mayPay); i++) {
      await Future.delayed(const Duration(seconds: 1));
      fresh = orderFrom(await Api.send('GET', '/v1/orders/${o.sid}'));
    }
    return fresh;
  }

  /// The order being paid for right now, before it is on the orders list.
  static Order? get held => _held?.order;

  // ------------------------------------------------------------------ after the order
  static Future<void> cancel(Order o, [int? part]) async {
    final j = await Api.send('GET', '/v1/orders/${o.sid}');
    final parts = _l(j['parts']);
    await Api.send('POST', '/v1/orders/${o.sid}/cancel', body: {'reason': 'Cancelled in the app', 'subOrderId': ?(part == null || parts.where((p) => p['status'] != 'cancelled').length < 2 ? null : parts[part]['id'])}, key: newKey());
    await refresh(o);
  }

  static Future<({String id, int difference, bool sizeChanged})> preview(Order o, {List<Line>? lines, String? date, String? slot, String? addressId, List<String>? extrasOn}) async {
    final sid = addressId == null ? null : await saveAddress(addressId);
    final j = await Api.send('POST', '/v1/orders/${o.sid}/modifications', body: {
      if (lines != null) 'items': [for (final l in lines) {'productId': ids[l.sku], 'qty': l.qty}],
      'date': ?date, 'slot': ?(slot == null ? null : slotOut(slot)), 'addressId': ?sid, 'extras': ?extrasOn,
    });
    return (id: j['modificationId'] as String, difference: _rs(j['differencePaise']), sizeChanged: j['sizeChanged'] == true);
  }

  static Future<Order> confirm(Order o, String modification) async {
    await Api.send('POST', '/v1/orders/${o.sid}/modifications/$modification/confirm', body: const {}, key: newKey());
    return refresh(o);
  }

  static Future<void> changeRequest(Order o, {required String type, required String lineId, required String reason, String? newSku}) async {
    await Api.send('POST', '/v1/orders/${o.sid}/change-requests', body: {'type': type, 'lineId': lineId, 'reason': reason, 'newProductId': ?(newSku == null ? null : ids[newSku])}, key: newKey());
  }

  /// The app's help topics in the server's words.
  static String topicOf(String s) {
    final k = s.toLowerCase();
    return k.contains('pay') || k.contains('refund') ? 'payment' : k.contains('wrong') ? 'wrong_tyre' : k.contains('damage') ? 'damaged' : k.contains('fit') ? 'fitting' : k.contains('warrant') ? 'warranty' : k.contains('order') ? 'order' : 'other';
  }

  static Future<String> ticket({required String topic, String? orderSid, required String message}) async {
    final j = await Api.send('POST', '/v1/tickets', body: {'topic': topic, 'orderId': ?orderSid, 'message': message});
    final t = _ticket(j);
    store.set((s) => s.tickets = [t, ...s.tickets]);
    return t.id;
  }

  static Future<void> visit({required List<String> services, required String date, required String slot}) async {
    final car = await saveCar(store.car), place = localityOf(store.pin) ?? localities.first;
    await Api.send('POST', '/v1/visits', body: {'services': services, 'date': date, 'slot': slotOut(slot), 'vehicleId': ?car, 'lat': place.lat, 'lng': place.lng}, key: newKey());
    await sync();
  }

  static Future<void> cancelVisit(String id) async {
    await Api.send('POST', '/v1/visits/$id/cancel', body: const {});
    await sync();
  }

  /// Tidying up on the server. A failure shows again at the next refresh, so it is not a lie for long.
  static void drop(String kind, String id) {
    if (_synced(id)) unawaited(Api.send('DELETE', '/v1/me/$kind/$id').then((_) {}).catchError((_) {}));
  }

  static Future<void> editAddress(Address a) async {
    if (!_synced(a.id)) return;
    await Api.send('PUT', '/v1/me/addresses/${a.id}', body: {'label': a.label, 'name': a.name, 'phone': '+91${a.phone}', 'line': a.line, 'pin': a.pin});
  }

  static void stockAlert(String sku) {
    if (Api.signedIn && ids[sku] != null) unawaited(Api.send('PUT', '/v1/me/stock-alerts/${ids[sku]}', body: const {}).then((_) {}).catchError((_) {}));
  }

  static Future<void> erase() async {
    await Api.send('DELETE', '/v1/me');
    await Api.forget();
  }

  static Future<void> review(Order o, int rating, [String comment = '']) async {
    await Api.send('POST', '/v1/orders/${o.sid}/review', body: {'rating': rating, 'comment': ?(comment.isEmpty ? null : comment)});
  }
}

/// What to tell the customer when the server says no.
String apiSays(ApiError e) => switch (e.code) {
      'OUT_OF_STOCK' || 'STOCK_CHANGED' => 'Someone just took these tyres. Check your cart.',
      'SLOT_UNAVAILABLE' => 'That time is full. Pick another one.',
      'SLOT_TOO_SOON' => 'That time is now too close. Pick a later one.',
      'PICKUP_OUT_OF_RANGE' => 'Pickup is not offered at this address.',
      'NOT_SERVICEABLE' => 'We do not serve this address yet.',
      'QUOTE_EXPIRED' || 'HOLD_EXPIRED' => 'The hold ran out. Please try again.',
      'MAX_QUANTITY' => 'That is more than one order can take.',
      'INVALID_STATE' => 'This order has moved on and can no longer be changed that way.',
      'RATE_LIMITED' => 'Too many tries. Wait a minute and try again.',
      'OTP_INVALID' => 'That code is not right. Check it and try again.',
      'OTP_LOCKED' => 'Too many wrong codes. Wait a while and try again.',
      'NOT_INVITED' || 'ACCOUNT_DISABLED' || 'FORBIDDEN' => 'This number cannot sign in here.',
      'UNAVAILABLE' => 'No connection. Try again.',
      _ => 'Something went wrong. Please try again.',
    };
