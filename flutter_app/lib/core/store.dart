import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Service { showroom, pickup, delivery }

enum Stage { confirmed, reserved, transit, ready, done, completed }

/// hold = nothing charged, the seller is checking stock.
enum Pay { paid, pending, failed, hold }

enum SubStatus { active, cancelled, refunded }

T _en<T extends Enum>(List<T> v, Object? n, T d) => v.firstWhere((e) => e.name == n, orElse: () => d);
List<T> _list<T>(Object? j, T Function(Map<String, dynamic>) f) => [for (final x in (j as List? ?? [])) f(Map<String, dynamic>.from(x as Map))];

class MyCar {
  final String id, vehicle, plate, km;
  final int variant, year;
  const MyCar({required this.id, required this.vehicle, required this.variant, required this.year, this.plate = '', this.km = ''});
  MyCar copy({String? plate, String? km}) => MyCar(id: id, vehicle: vehicle, variant: variant, year: year, plate: plate ?? this.plate, km: km ?? this.km);
  Map<String, dynamic> toJson() => {'id': id, 'vehicle': vehicle, 'variant': variant, 'year': year, 'plate': plate, 'km': km};
  MyCar.from(Map<String, dynamic> j) : this(id: j['id'], vehicle: j['vehicle'], variant: j['variant'], year: j['year'], plate: j['plate'] ?? '', km: j['km'] ?? '');
}

class Address {
  final String id, label, name, phone, line, pin;

  /// Map link of the shared location, so the driver finds the exact gate.
  final String? map;
  const Address({required this.id, required this.label, required this.name, required this.phone, required this.line, required this.pin, this.map});
  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'name': name, 'phone': phone, 'line': line, 'pin': pin, 'map': ?map};
  Address.from(Map<String, dynamic> j) : this(id: j['id'], label: j['label'], name: j['name'], phone: j['phone'], line: j['line'], pin: j['pin'], map: j['map']);
}

class Line {
  final String sku;
  final int qty, price;

  /// The saved vehicle these were chosen for, when the buyer has more than one.
  final String? car;

  /// The server's id of an ordered line (connected build only).
  final String? lid;
  const Line(this.sku, this.qty, [this.price = 0, this.car, this.lid]);
  Map<String, dynamic> toJson() => {'sku': sku, 'qty': qty, 'price': price, 'car': ?car, 'lid': ?lid};
  Line.from(Map<String, dynamic> j) : this(j['sku'], j['qty'], j['price'] ?? 0, j['car'], j['lid']);
}

class Bill {
  final int tyres, fitting, extras, fee, total;
  final bool fittingFree;
  const Bill({required this.tyres, required this.fitting, required this.fittingFree, required this.extras, required this.fee, required this.total});
  Map<String, dynamic> toJson() => {'tyres': tyres, 'fitting': fitting, 'fittingFree': fittingFree, 'extras': extras, 'fee': fee, 'total': total};
  Bill.from(Map<String, dynamic> j) : this(tyres: j['tyres'], fitting: j['fitting'], fittingFree: j['fittingFree'], extras: j['extras'], fee: j['fee'], total: j['total']);
}

/// Someone else hands over the car (pickup authority, ORD-08).
typedef Helper = ({String name, String phone});
Map<String, dynamic>? _h(Helper? h) => h == null ? null : {'name': h.name, 'phone': h.phone};
Helper? _hf(Object? j) => j == null ? null : (name: (j as Map)['name'] as String, phone: j['phone'] as String);

/// One seller's part of an order: its own invoice, its own progress, its own refund.
class SubOrder {
  final String seller;
  final List<Line> lines;
  final Stage stage;
  final SubStatus status;
  const SubOrder(this.seller, this.lines, this.stage, [this.status = SubStatus.active]);
  SubOrder copy({Stage? stage, SubStatus? status}) => SubOrder(seller, lines, stage ?? this.stage, status ?? this.status);
  int get sum => lines.fold(0, (n, l) => n + l.price * l.qty);
  Map<String, dynamic> toJson() => {'seller': seller, 'lines': [for (final l in lines) l.toJson()], 'stage': stage.name, 'status': status.name};
  SubOrder.from(Map<String, dynamic> j) : this(j['seller'], _list(j['lines'], Line.from), _en(Stage.values, j['stage'], Stage.confirmed), _en(SubStatus.values, j['status'], SubStatus.active));
}

class Order {
  final String id, date, slot, ref, method, otp;
  final int at, reviewed;
  final List<SubOrder> subs;
  final Service service;
  final Address? address;
  final List<String> extras;
  final Bill bill;
  final Pay pay;

  /// The seller's answer to a stock check: null while waiting.
  final bool? ask;
  final Helper? helper;
  final String? carId;

  /// Connected build only: the server's id, what is still to pay, and what it allows now.
  final String? sid;
  final int due;
  final bool mayCancel, mayModify, mayPay;
  const Order({required this.id, required this.at, required this.subs, required this.service, required this.date, required this.slot, this.address, required this.extras, required this.bill, required this.pay, this.ask, this.helper, required this.ref, required this.method, this.carId, required this.otp, this.reviewed = 0, this.sid, this.due = 0, this.mayCancel = true, this.mayModify = true, this.mayPay = false});
  Order copy({String? date, String? slot, List<SubOrder>? subs, Pay? pay, bool? ask, String? ref, int? reviewed, String? method, Address? address, List<String>? extras, Bill? bill}) => Order(id: id, at: at, subs: subs ?? this.subs, service: service, date: date ?? this.date, slot: slot ?? this.slot, address: address ?? this.address, extras: extras ?? this.extras, bill: bill ?? this.bill, pay: pay ?? this.pay, ask: ask ?? this.ask, helper: helper, ref: ref ?? this.ref, method: method ?? this.method, carId: carId, otp: otp, reviewed: reviewed ?? this.reviewed, sid: sid, due: due, mayCancel: mayCancel, mayModify: mayModify, mayPay: mayPay);
  Map<String, dynamic> toJson() => {'id': id, 'at': at, 'subs': [for (final s in subs) s.toJson()], 'service': service.name, 'date': date, 'slot': slot, 'address': address?.toJson(), 'extras': extras, 'bill': bill.toJson(), 'pay': pay.name, 'ask': ask, 'helper': _h(helper), 'ref': ref, 'method': method, 'carId': carId, 'otp': otp, 'reviewed': reviewed, 'sid': ?sid, 'due': due, 'mayCancel': mayCancel, 'mayModify': mayModify, 'mayPay': mayPay};
  Order.from(Map<String, dynamic> j) : this(id: j['id'], at: j['at'], subs: _list(j['subs'], SubOrder.from), service: _en(Service.values, j['service'], Service.showroom), date: j['date'], slot: j['slot'], address: j['address'] == null ? null : Address.from(Map<String, dynamic>.from(j['address'])), extras: List<String>.from(j['extras']), bill: Bill.from(Map<String, dynamic>.from(j['bill'])), pay: _en(Pay.values, j['pay'], Pay.pending), ask: j['ask'], helper: _hf(j['helper']), ref: j['ref'], method: j['method'], carId: j['carId'], otp: j['otp'], reviewed: j['reviewed'] ?? 0, sid: j['sid'], due: j['due'] ?? 0, mayCancel: j['mayCancel'] ?? true, mayModify: j['mayModify'] ?? true, mayPay: j['mayPay'] ?? false);
}

/// The basket as it goes through checkout; survives closing the app.
class Draft {
  final Service service;
  final String date, slot;
  final String? address;
  final List<String> extras;
  final bool agree;
  final Helper? helper;
  const Draft({required this.service, required this.date, required this.slot, this.address, this.extras = const [], this.agree = false, this.helper});
  Draft copy({Service? service, String? date, String? slot, String? address, List<String>? extras, bool? agree, Helper? helper, bool noHelper = false}) => Draft(service: service ?? this.service, date: date ?? this.date, slot: slot ?? this.slot, address: address ?? this.address, extras: extras ?? this.extras, agree: agree ?? this.agree, helper: noHelper ? null : helper ?? this.helper);
  Map<String, dynamic> toJson() => {'service': service.name, 'date': date, 'slot': slot, 'address': address, 'extras': extras, 'agree': agree, 'helper': _h(helper)};
  Draft.from(Map<String, dynamic> j) : this(service: _en(Service.values, j['service'], Service.showroom), date: j['date'], slot: j['slot'], address: j['address'], extras: List<String>.from(j['extras']), agree: j['agree'], helper: _hf(j['helper']));
}

class Ticket {
  final String id, topic, note, status;
  final String? order;
  final int at;
  const Ticket({required this.id, this.order, required this.topic, required this.note, required this.at, this.status = 'Open'});
  Map<String, dynamic> toJson() => {'id': id, 'order': order, 'topic': topic, 'note': note, 'at': at, 'status': status};
  Ticket.from(Map<String, dynamic> j) : this(id: j['id'], order: j['order'], topic: j['topic'], note: j['note'], at: j['at'], status: j['status']);
}

/// A self-check of all four tyres: depth in mm (front left, front right, back left, back right) and the DOT week/year.
class Check {
  final String? carId;
  final int at;
  final List<double> mm;
  final String dot;
  const Check({this.carId, required this.at, required this.mm, this.dot = ''});
  Map<String, dynamic> toJson() => {'carId': carId, 'at': at, 'mm': mm, 'dot': dot};
  Check.from(Map<String, dynamic> j) : this(carId: j['carId'], at: j['at'], mm: [for (final x in j['mm']) (x as num).toDouble()], dot: j['dot'] ?? '');
}

/// A showroom visit for a service only, without buying tyres (VEH-06).
class Visit {
  final String id, date, slot;
  final List<String> services;
  final bool cancelled;
  final String? carId;
  const Visit({required this.id, required this.date, required this.slot, required this.services, this.cancelled = false, this.carId});
  Visit cancel() => Visit(id: id, date: date, slot: slot, services: services, cancelled: true, carId: carId);
  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'slot': slot, 'services': services, 'cancelled': cancelled, 'carId': carId};
  Visit.from(Map<String, dynamic> j) : this(id: j['id'], date: j['date'], slot: j['slot'], services: List<String>.from(j['services']), cancelled: j['cancelled'] ?? false, carId: j['carId']);
}

/// Test switches: every awkward moment can be tried by hand.
class Bench {
  final Pay pay;
  final bool race, offline, slow, calm;
  const Bench({this.pay = Pay.paid, this.race = false, this.offline = false, this.slow = false, this.calm = false});
  Bench copy({Pay? pay, bool? race, bool? offline, bool? slow, bool? calm}) => Bench(pay: pay ?? this.pay, race: race ?? this.race, offline: offline ?? this.offline, slow: slow ?? this.slow, calm: calm ?? this.calm);
}

/// Most of one product that can be bought at once; a truck takes more than a scooter.
int maxOf(String sku) => Config.maxQty[(tyreOrNull(sku)?.seg ?? Segment.passengerCar).index];

final _rnd = Random();
const _abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
String uid([String p = '']) => p + List.generate(6, (_) => _abc[_rnd.nextInt(_abc.length)]).join();
String code4() => '${1000 + _rnd.nextInt(9000)}';

class Store extends ChangeNotifier {
  static const _key = online ? 'tyreit.live.v1' : 'tyreit.v4';
  SharedPreferences? _p;
  String lang = 'en', pin = '284001', refer = '';
  bool seen = false, firstUsed = false, push = false, whatsapp = false, sound = true;
  ({String name, String phone})? user;
  List<MyCar> cars = [];
  String? car;
  List<String> wish = [], compare = [], recent = [], notify = [];
  List<Line> cart = [];
  List<Address> addresses = [];
  List<Order> orders = [];
  List<Ticket> tickets = [];
  List<Check> checks = [];
  List<Visit> visits = [];

  /// Opt-in reminders: id to the day it was switched on or last ticked off (ms).
  Map<String, int> remind = {};
  Draft? draft;
  ({int until, String key})? hold;
  Bench bench = const Bench();

  Future<void> load() async {
    try {
      _p = await SharedPreferences.getInstance();
      final raw = _p!.getString(_key);
      if (raw != null) _read(jsonDecode(raw));
    } catch (e) {
      debugPrint('Starting fresh: $e');
    }
  }

  void _read(Map<String, dynamic> j) {
    lang = j['lang']; pin = j['pin']; seen = j['seen']; firstUsed = j['firstUsed']; push = j['push']; whatsapp = j['whatsapp']; sound = j['sound']; refer = j['refer'] ?? '';
    user = j['user'] == null ? null : (name: j['user']['name'], phone: j['user']['phone']);
    cars = _list(j['cars'], MyCar.from); car = j['car'];
    wish = List<String>.from(j['wish']); compare = List<String>.from(j['compare']); recent = List<String>.from(j['recent']); notify = List<String>.from(j['notify']);
    cart = _list(j['cart'], Line.from); addresses = _list(j['addresses'], Address.from); orders = _list(j['orders'], Order.from); tickets = _list(j['tickets'], Ticket.from); checks = _list(j['checks'], Check.from); visits = _list(j['visits'], Visit.from);
    remind = Map<String, int>.from(j['remind']);
    draft = j['draft'] == null ? null : Draft.from(Map<String, dynamic>.from(j['draft']));
    hold = j['hold'] == null ? null : (until: j['hold']['until'], key: j['hold']['key']);
  }

  Map<String, dynamic> toJson() => {
        'lang': lang, 'pin': pin, 'seen': seen, 'firstUsed': firstUsed, 'push': push, 'whatsapp': whatsapp, 'sound': sound, 'refer': refer,
        'user': user == null ? null : {'name': user!.name, 'phone': user!.phone}, 'cars': cars, 'car': car, 'wish': wish, 'compare': compare, 'recent': recent, 'notify': notify,
        'cart': cart, 'addresses': addresses, 'orders': orders, 'tickets': tickets, 'checks': checks, 'visits': visits, 'remind': remind,
        'draft': draft, 'hold': hold == null ? null : {'until': hold!.until, 'key': hold!.key},
      };
  @visibleForTesting
  void restore(String json) => _read(jsonDecode(json));

  /// The only way state changes: edit, save, tell the screens.
  void set(void Function(Store s) f) {
    f(this);
    _p?.setString(_key, jsonEncode(this));
    notifyListeners();
  }

  /// Back to the first day, for the next demo.
  void reset() => set((s) {
        s._read(jsonDecode(jsonEncode(Store())));
        s.bench = const Bench();
      });
  /// Puts [want] of one product in the cart. [car] tags the line with the vehicle it was chosen for.
  void setQty(String sku, int want, [String? car]) => set((s) {
        final most = maxOf(sku), qty = want > most ? most : want;
        final i = s.cart.indexWhere((l) => l.sku == sku);
        final tag = car ?? (i >= 0 ? s.cart[i].car : s.car);
        final c = [...s.cart];
        if (qty <= 0) {
          if (i >= 0) c.removeAt(i);
        } else if (i >= 0) {
          c[i] = Line(sku, qty, 0, tag);
        } else {
          c.add(Line(sku, qty, 0, tag));
        }
        s.cart = c;
      });
  void toggleWish(String sku) => set((s) => s.wish = s.wish.contains(sku) ? ([...s.wish]..remove(sku)) : [...s.wish, sku]);
  void saw(String sku) => set((s) => s.recent = [sku, ...s.recent.where((x) => x != sku)].take(10).toList());
  int get cartCount => cart.fold(0, (n, l) => n + l.qty);
  MyCar? get activeCar => cars.where((c) => c.id == car).firstOrNull;
  Order? order(String? id) => orders.where((o) => o.id == id).firstOrNull;

  /// Drops what the shelves no longer carry.
  void prune() => set((s) {
        s.cart = s.cart.where((l) => tyreOrNull(l.sku) != null).toList();
        s.wish = s.wish.where((k) => tyreOrNull(k) != null).toList();
        s.compare = s.compare.where((k) => tyreOrNull(k) != null).toList();
        s.recent = s.recent.where((k) => tyreOrNull(k) != null).toList();
      });
}

final store = Store();
