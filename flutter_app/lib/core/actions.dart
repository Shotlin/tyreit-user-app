import 'dart:async';
import 'dart:math';
import '../data/api.dart' show Offline;
import '../data/catalog.dart';
import '../data/config.dart';
import 'live.dart';
import 'rules.dart';
import 'store.dart';

export '../data/api.dart' show Offline;

class Taken implements Exception {}

/// Tests set this to 0 so nothing waits.
double serverPace = 1;

/// Every simulated server call goes through here so slow and offline states can be tried.
Future<void> server([int ms = 700]) async {
  await Future.delayed(Duration(milliseconds: (ms * serverPace * (store.bench.slow ? 4 : 1)).round()));
  if (store.bench.offline) throw Offline();
}

bool needsCheck(Store s) => s.cart.any((l) => tyreBySku(l.sku).stock == Stock.confirm);
bool soldOut(Store s) => s.cart.any((l) => tyreBySku(l.sku).stock == Stock.out);
String cartKey(Store s) => s.cart.map((l) => '${l.sku}${l.qty}').join('|');

/// Today if in stock and there is still time, three days if the service partner must confirm first.
List<DateTime> days(Store s) => nextDays(7, needsCheck(s) ? 3 : freeSlots(dayKey(clock())).isNotEmpty ? 0 : 1);

/// The same slot is full for everyone: a stable pattern from the date, so it never flickers between visits.
bool slotFull(String day, int i) {
  final d = fromKey(day);
  return (d.day * 7 + i * 5) % 9 == 0 || (d.weekday == DateTime.sunday && i > 4);
}

List<String> freeSlots(String day) => [
      // A connected build offers 'soonest' only when the server lists it.
      if (!online && isToday(day) && !tooSoon(day, asap)) asap,
      for (var i = 0; i < Config.slots.length; i++) if ((online || !slotFull(day, i)) && !tooSoon(day, Config.slots[i])) Config.slots[i],
    ];

/// Delivery windows for one day.
List<String> freeWindows(String day) => [if (!online && isToday(day) && !tooSoon(day, asap)) asap, for (final w in Config.windows) if (!tooSoon(day, w)) w];

List<String> timesFor(Service s, String day) {
  if (online) {
    final f = Remote.times(s, day);
    if (f != null) return f;
  }
  return s == Service.delivery ? freeWindows(day) : freeSlots(day);
}

Draft makeDraft(Store s) {
  final k = dayKey(days(s).first);
  return Draft(service: Service.showroom, date: k, slot: freeSlots(k).firstOrNull ?? Config.slots.first, address: s.addresses.firstOrNull?.id);
}

Bill draftBill(Store s) {
  if (online) {
    final b = Remote.billFor(s);
    if (b != null) return b;
  }
  final d = s.draft!, a = s.addresses.where((x) => x.id == d.address).firstOrNull;
  return makeBill(s.cart, d.service, d.service == Service.showroom ? s.pin : a?.pin ?? s.pin, d.extras, s.firstUsed);
}

/// Hold the exact tyres before any money moves. Fails when someone else took the last one.
Future<void> reserve() async {
  if (online) {
    await Remote.hold();
    return;
  }
  await server(900);
  if (store.bench.race) {
    store.set((s) => s.bench = s.bench.copy(race: false));
    throw Taken();
  }
  store.set((s) => s.hold = (until: DateTime.now().millisecondsSinceEpoch + Config.holdMinutes * 60000, key: cartKey(s)));
}

/// The bill again after an order was changed. Tyres keep the price they were bought at.
Bill orderBill(Order o, List<SubOrder> subs, List<String> ex, String pin) {
  final lines = [for (final x in subs) ...x.lines];
  final b = makeBill(lines, o.service, pin, ex, !o.bill.fittingFree), sum = subs.fold(0, (n, x) => n + x.sum);
  return Bill(tyres: sum, fitting: b.fitting, fittingFree: o.bill.fittingFree, extras: b.extras, fee: b.fee, total: sum + b.fitting + b.extras + b.fee);
}

Order place(Pay pay, String method) {
  final s = store, d = s.draft!, b = draftBill(s), ok = pay == Pay.paid;
  final o0pin = s.addresses.where((a) => a.id == d.address).firstOrNull?.pin ?? s.pin;
  final o = Order(
    id: uid('TI'), at: DateTime.now().millisecondsSinceEpoch, service: d.service, date: d.date, slot: d.slot,
    address: d.service == Service.showroom ? null : s.addresses.where((a) => a.id == d.address).firstOrNull,
    extras: d.service == Service.delivery ? const [] : d.extras, bill: b, pay: pay, ref: pay == Pay.hold ? '' : uid('PAY'), method: method, carId: s.car, otp: code4(), helper: d.helper,
    subs: [for (final g in bySeller(s.cart, o0pin)) SubOrder(g.seller, [for (final l in g.lines) Line(l.sku, l.qty, tyreBySku(l.sku).price, l.car)], ok ? Stage.reserved : Stage.confirmed)],
  );
  s.set((s) {
    s.orders = [o, ...s.orders];
    s.cart = [];
    s.draft = null;
    s.hold = null;
    if (ok && b.fittingFree) s.firstUsed = true;
  });
  return o;
}

void patch(String id, Order Function(Order) f) => store.set((s) => s.orders = [for (final o in s.orders) o.id == id ? f(o) : o]);

void settle(String id, bool ok) {
  patch(id, (o) => o.copy(pay: ok ? Pay.paid : Pay.failed, ref: o.ref.isEmpty ? uid('PAY') : null, subs: [for (final x in o.subs) ok && x.stage == Stage.confirmed ? x.copy(stage: Stage.reserved) : x]));
  if (ok && (store.order(id)?.bill.fittingFree ?? false)) store.set((s) => s.firstUsed = true);
}

void advance(String id) => patch(id, (o) => o.copy(subs: [for (final x in o.subs) x.status != SubStatus.active ? x : x.copy(stage: Stage.values[min(5, x.stage.index + 1)])]));

List<SubOrder> live(Order o) => o.subs.where((x) => x.status == SubStatus.active).toList();
Stage? stageOf(Order o) {
  final l = live(o);
  return l.isEmpty ? null : Stage.values[l.map((x) => x.stage.index).reduce(min)];
}

bool canChange(Order o) => online ? o.mayModify || o.mayCancel : (stageOf(o)?.index ?? 9) < 3 && o.pay != Pay.failed;

/// Refund = the tyres of that seller; fees come back only when the whole order is cancelled.
int refundOf(Order o, int i) {
  if (live(o).length > 1) return o.subs[i].sum;
  var gone = 0;
  for (var k = 0; k < o.subs.length; k++) {
    if (k != i && o.subs[k].status != SubStatus.active) gone += o.subs[k].sum;
  }
  return o.bill.total - gone;
}

void cancelSub(String id, int i) => patch(id, (o) => o.copy(subs: [for (var k = 0; k < o.subs.length; k++) k == i ? o.subs[k].copy(status: o.pay == Pay.paid ? SubStatus.refunded : SubStatus.cancelled) : o.subs[k]]));
bool isActive(Order o) => stageOf(o) != null && stageOf(o) != Stage.completed && o.pay != Pay.failed && o.ask != false;
