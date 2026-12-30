import '../data/catalog.dart';
import '../data/config.dart';
import '../data/partners.dart';
import 'i18n.dart';
import '../data/vehicles.dart';
import 'store.dart';

enum Fit { fits, no, unknown }

Variant versionOf(MyCar c) {
  final v = vehicleById(c.vehicle).variants;
  return v[c.variant.clamp(0, v.length - 1)];
}

/// Front size of the saved vehicle; null without one.
String? carSize(MyCar? c) => c == null ? null : versionOf(c).size;

/// Every size the vehicle takes: front, and rear where the maker lists another one.
Set<String> mySizes(MyCar? c) => c == null ? const {} : {versionOf(c).size, ?versionOf(c).rear};
String carSizeText(MyCar c) => mySizes(c).join(' · ');
String carName(MyCar c) => vehicleById(c.vehicle).name;
Segment? carSegment(MyCar? c) => c == null ? null : vehicleById(c.vehicle).seg;

/// The service partner that will look after this buyer's vehicle from their area.
Partner myPartner(Store s) => partnerFor(carSegment(s.activeCar) ?? Segment.passengerCar, s.pin);

/// 'fits' only on an exact size match with the vehicle's own spec. Never on rim alone (PDF page 8, safety rule).
Fit fit(Tyre t, MyCar? c) => c == null ? Fit.unknown : t.seg == carSegment(c) && mySizes(c).contains(t.size) ? Fit.fits : Fit.no;

/// Tag for tyres bought for a vehicle that is not saved.
const otherVehicle = 'other';

/// The vehicle a cart line was chosen for: its own tag, else the vehicle in use.
MyCar? lineCar(Store s, Line l) => l.car == otherVehicle ? null : s.cars.where((c) => c.id == l.car).firstOrNull ?? s.activeCar;

/// Segments that get wheel balancing, alignment and so on.
bool takesExtra(String id, Segment s) => const {Segment.passengerCar, Segment.scv, Segment.lcv}.contains(s) || (id == 'nitrogen' && s == Segment.twoWheeler);
int extraQty(List<Line> cart, String id) => cart.fold(0, (n, l) {
      final t = tyreBySku(l.sku);
      return t.isTube || !takesExtra(id, t.seg) ? n : n + l.qty;
    });
int fittingFor(List<Line> cart) => cart.fold(0, (n, l) {
      final t = tyreBySku(l.sku);
      return t.isTube ? n : n + l.qty * Config.fitting[t.seg.index];
    });

Bill makeBill(List<Line> cart, Service service, String pin, List<String> ex, bool firstUsed) {
  final qty = cart.fold(0, (n, l) => n + l.qty), tyresSum = cart.fold(0, (n, l) => n + l.qty * tyreBySku(l.sku).price);
  final fits = service != Service.delivery, free = service == Service.showroom && !firstUsed;
  final fitting = !fits || free ? 0 : fittingFor(cart);
  final e = !fits
      ? 0
      : extras.where((x) => ex.contains(x.id)).fold(0, (n, x) {
          final q = extraQty(cart, x.id);
          return q == 0 ? n : n + x.price * (x.perTyre ? q : 1);
        });
  final fee = switch (service) { Service.delivery => deliveryFee(qty, pin) ?? 0, Service.pickup => Config.pickupFee, _ => 0 };
  return Bill(tyres: tyresSum, fitting: fitting, fittingFree: free, extras: e, fee: fee, total: tyresSum + fitting + e + fee);
}

/// What the buyer saved against the printed M.R.P.
int saved(List<Line> cart) => cart.fold(0, (n, l) {
      final t = tyreBySku(l.sku);
      return n + (t.mrp - t.price) * l.qty;
    });

typedef Warn = ({String id, String text, Map<String, Object> vars});

/// Everything that should make a customer stop and look before paying (CUS-06). Judged vehicle by vehicle, so
/// buying for a second vehicle in the same cart is never treated as a mistake.
List<Warn> cartWarnings(Store s) {
  final w = <Warn>[], groups = <MyCar?, List<Tyre>>{};
  for (final l in s.cart) {
    final t = tyreBySku(l.sku);
    // Bought for a vehicle we know nothing about: nothing to compare with.
    if (!t.isTube && l.car != otherVehicle) groups.putIfAbsent(lineCar(s, l), () => []).add(t);
  }
  var size = false, mix = false;
  MyCar? wrong;
  for (final e in groups.entries) {
    final car = e.key, ts = e.value, ok = ts.every((t) => fit(t, car) == Fit.fits);
    if (!ok && ts.map((t) => t.size).toSet().length > 1) size = true;
    if (car != null && ts.any((t) => fit(t, car) == Fit.no)) wrong = car;
    for (final z in ts.map((t) => t.size).toSet()) {
      if (ts.where((t) => t.size == z).map((t) => t.sku).toSet().length > 1) mix = true;
    }
  }
  if (size) w.add((id: 'size', text: 'These tyres are different sizes. They cannot go on the same vehicle together.', vars: {}));
  if (mix) w.add((id: 'mix', text: 'You are mixing different tyres. Keep the same tyre on both wheels of an axle.', vars: {}));
  if (wrong != null) w.add((id: 'fit', text: 'Some tyres are not the listed size for your {car}.', vars: {'car': vehicleById(wrong.vehicle).model}));
  if (s.cart.any((l) => tyreBySku(l.sku).stock == Stock.confirm)) w.add((id: 'stock', text: 'One tyre needs a stock check. You pay only after the service partner confirms.', vars: {}));
  return w;
}

/// The cart split between the service partners who will supply it, nearest first.
List<({String seller, List<Line> lines})> bySeller(List<Line> cart, [String pin = '284001']) {
  final m = <String, List<Line>>{};
  for (final l in cart) {
    m.putIfAbsent(partnerFor(tyreBySku(l.sku).seg, pin).id, () => []).add(l);
  }
  return [for (final e in m.entries) (seller: e.key, lines: e.value)];
}

/// How many are usually bought together: a car takes four, a scooter one of a kind, a truck six.
int usualQty(Tyre t) => const [1, 3, 4, 4, 4, 6, 2, 2][t.seg.index];

/// Vehicle classes that pickup and drop can carry away.
bool pickupFor(Segment s) => s != Segment.hcv && s != Segment.otr;

/// What we can sell today for one saved vehicle: new tyres in its listed sizes, cheapest first.
List<Tyre> tyresFor(MyCar? car) => car == null ? const [] : (tyres.where((t) => t.isNew && !t.isTube && t.stock != Stock.out && fit(t, car) == Fit.fits).toList()..sort((a, b) => a.price - b.price));

/// New tyres of one exact size; never tubes, retreads or refurbished.
List<Tyre> newIn(String size) => tyres.where((t) => t.isNew && !t.isTube && t.size == size).toList();

/// Indian grouping: 1,23,456.
String inr(int n) {
  final neg = n < 0, s = n.abs().toString();
  if (s.length <= 3) return (neg ? '-' : '') + s;
  var head = s.substring(0, s.length - 3);
  final out = <String>[];
  while (head.length > 2) {
    out.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) out.insert(0, head);
  return '${neg ? '-' : ''}${out.join(',')},${s.substring(s.length - 3)}';
}

String rupee(int n) => '₹${inr(n)}';

List<DateTime> nextDays(int n, [int from = 1]) {
  final d = clock();
  return [for (var i = 0; i < n; i++) DateTime(d.year, d.month, d.day + from + i)];
}

String dayKey(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
DateTime fromKey(String k) => DateTime.parse(k);

/// ---- Times. The same day is allowed, at least 30 minutes after payment (client change 2).
/// Tests set this to fix the clock.
DateTime Function() clock = DateTime.now;

/// The backend's word for "as soon as possible".
const asap = 'asap';
String slotText(String slot) => slot == asap ? t('As soon as possible') : slot;

/// Start and end hour of '9 AM', '2 PM' or a delivery window such as '12 – 3 PM'.
({int from, int to}) slotHours(String slot) {
  final n = [for (final m in RegExp(r'\d+').allMatches(slot)) int.parse(m[0]!)], marks = [for (final m in RegExp('AM|PM').allMatches(slot)) m[0]!];
  int h24(int h, String mark) => h % 12 + (mark == 'PM' ? 12 : 0);
  final end = h24(n.last, marks.last);
  var start = h24(n.first, marks.first);
  if (start > end) start -= 12;
  return (from: start, to: n.length > 1 ? end : start + 1);
}

/// True when [slot] on [day] no longer leaves 30 minutes after paying now.
bool tooSoon(String day, String slot) {
  final now = clock(), d = fromKey(day), ready = now.add(const Duration(minutes: Config.sameDayBufferMinutes));
  if (d.year != now.year || d.month != now.month || d.day != now.day) return d.isBefore(DateTime(now.year, now.month, now.day));
  final at = slot == asap ? Config.lastHour : slotHours(slot).from;
  return ready.isAfter(DateTime(now.year, now.month, now.day, at));
}

bool isToday(String day) => day == dayKey(clock());

/// ---- Shop filter and search
class Filter {
  final Set<String> brands, uses;
  final String? size;
  final Segment? seg;
  final bool mine, stock, tubes, renewed;
  final String sort;
  const Filter({this.brands = const {}, this.uses = const {}, this.size, this.seg, this.mine = true, this.stock = false, this.tubes = false, this.renewed = false, this.sort = 'fit'});
  Filter copy({Set<String>? brands, Set<String>? uses, String? size, bool noSize = false, Segment? seg, bool noSeg = false, bool? mine, bool? stock, bool? tubes, bool? renewed, String? sort}) => Filter(brands: brands ?? this.brands, uses: uses ?? this.uses, size: noSize ? null : size ?? this.size, seg: noSeg ? null : seg ?? this.seg, mine: mine ?? this.mine, stock: stock ?? this.stock, tubes: tubes ?? this.tubes, renewed: renewed ?? this.renewed, sort: sort ?? this.sort);
  int get count => brands.length + uses.length + (size != null ? 1 : 0) + (stock ? 1 : 0);

  /// True when the list is being cut down to the saved vehicle.
  bool byCar(MyCar? car) => mine && car != null && size == null && seg == null;
}

List<Tyre> runFilter(Filter x, MyCar? car) {
  final own = x.byCar(car), sizes = x.size != null ? {x.size!} : own ? mySizes(car) : null, seg = x.seg ?? (own ? carSegment(car) : null);
  int rank(Tyre t) => (fit(t, car) == Fit.fits ? 0 : 2) + switch (t.stock) { Stock.inStock => 0, Stock.confirm => 1, Stock.out => 4 };
  // Retread and refurbished live in their own section and are never mixed in with new tyres.
  return tyres.where((t) => t.isTube == x.tubes && t.isNew == !x.renewed && (x.brands.isEmpty || x.brands.contains(t.brand)) && (x.uses.isEmpty || x.uses.contains(t.use)) && (seg == null || t.seg == seg) && (sizes == null || sizes.contains(t.size)) && (!x.stock || t.stock == Stock.inStock)).toList()
    ..sort((a, b) => switch (x.sort) {
          'low' => a.price - b.price,
          'high' => b.price - a.price,
          _ => rank(a) != rank(b) ? rank(a) - rank(b) : brandRank(a.brand) != brandRank(b.brand) ? brandRank(a.brand) - brandRank(b.brand) : a.price - b.price,
        });
}

/// One box that understands a size typed any way, a brand, a model or a vehicle.
({String? size, List<Brand> brands, List<Vehicle> cars, List<Tyre> tyres}) searchAll(String q) {
  final s = q.trim().toLowerCase();
  if (s.isEmpty) return (size: null, brands: [], cars: [], tyres: []);
  final size = normaliseSize(s), words = s.split(RegExp(r'\s+'));
  bool has(String h) => words.every((w) => h.toLowerCase().contains(w));
  final list = size != null
      ? tyres.where((t) => t.isNew && t.size == size).toList()
      : tyres.where((t) => t.isNew && has('${t.maker.name} ${t.name} ${t.pattern} ${t.use} ${t.size} ${t.isTube ? 'tube' : 'tyre'} ${segmentNames[t.seg]}')).toList();
  list.sort((a, b) => brandRank(a.brand) - brandRank(b.brand));
  return (size: size, brands: size != null ? [] : brands.where((b) => has(b.name)).toList(), cars: size != null ? [] : vehicles.where((v) => has(v.name)).toList(), tyres: list);
}

/// ---- Help me choose
typedef Answers = ({String road, String care, int kmDay});
typedef Pick = ({Tyre t, int score, List<String> why});

/// Scores only facts we hold about each tyre: what it is made for, its price and its warranty.
List<Pick> choose(Answers a, String size) {
  final list = newIn(size).where((t) => t.stock != Stock.out).toList();
  if (list.isEmpty) return [];
  final lo = list.map((t) => t.price).reduce((x, y) => x < y ? x : y), hi = list.map((t) => t.price).reduce((x, y) => x > y ? x : y);
  return [
    for (final t in list)
      () {
        var s = 0;
        final why = <String>[];
        if (t.use == a.road) {
          s += 50;
          why.add(switch (a.road) { 'City' => 'Made for city roads', 'Highway' => 'Made for highways', _ => 'Made for wet roads' });
        }
        final cheap = hi == lo ? 1.0 : 1 - (t.price - lo) / (hi - lo);
        if (a.care == 'price') {
          s += (cheap * 35).round();
          if (t.price == lo) why.add('Lowest price in your size');
        }
        if (a.care == 'life') {
          s += (t.warranty - 4) * 16;
          if (t.warranty > 5) why.add('Longest warranty here');
        }
        if (a.care == 'quiet' && t.use == 'Highway') {
          s += 28;
          why.add('Pattern meant for long, steady drives');
        }
        if (a.kmDay >= 60) {
          if (t.use == 'Highway') s += 10;
          s += (t.warranty - 5) * 10;
        }
        if (t.stock == Stock.inStock) {
          s += 8;
          why.add('In stock now');
        }
        return (t: t, score: s, why: why);
      }(),
  ]..sort((x, y) => y.score != x.score ? y.score - x.score : brandRank(x.t.brand) != brandRank(y.t.brand) ? brandRank(x.t.brand) - brandRank(y.t.brand) : x.t.price - y.t.price);
}

/// ---- Tyre health. Prompts an inspection, never a diagnosis (VEH-03, VEH-05).
enum Health { good, soon, now }

/// 1.6 mm is the legal limit; wet grip falls quickly below 3 mm.
Health depthHealth(double mm) => mm < 1.6 ? Health.now : mm < 3 ? Health.soon : Health.good;

/// "4426" = week 44 of 2026. Returns full years of age, or null when the code makes no sense.
double? tyreAge(String dot, DateTime now) {
  if (!RegExp(r'^\d{4}$').hasMatch(dot)) return null;
  final w = int.parse(dot.substring(0, 2)), y = 2000 + int.parse(dot.substring(2));
  if (w < 1 || w > 53) return null;
  final made = DateTime(y, 1, 1).add(Duration(days: (w - 1) * 7));
  final days = now.difference(made).inDays;
  return days < 0 ? null : days / 365.25;
}

Health ageHealth(double years) => years >= 10 ? Health.now : years >= 5 ? Health.soon : Health.good;

/// ---- Size maths, all in mm
({double dia, double side, double round}) sizeMath(String size) {
  final z = measure(size)!, dia = z.rim * 25.4 + z.side * 2;
  return (dia: dia, side: z.side, round: dia * 3.14159265);
}

/// True speed when the dial shows [shown], after changing from [from] to [to].
double trueSpeed(double shown, String from, String to) => shown * sizeMath(to).dia / sizeMath(from).dia;
