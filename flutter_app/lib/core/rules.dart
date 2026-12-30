import '../data/catalog.dart';
import '../data/config.dart';
import '../data/vehicles.dart';
import 'store.dart';

enum Fit { fits, no, unknown }

String? carSize(MyCar? c) => c == null ? null : vehicleById(c.vehicle).variants[c.variant].size;
String carName(MyCar c) => vehicleById(c.vehicle).name;

/// 'fits' only on an exact size match with the car's own spec. Never on rim alone (PDF page 8, safety rule).
Fit fit(Tyre t, MyCar? c) => c == null ? Fit.unknown : carSize(c) == t.size ? Fit.fits : Fit.no;

Bill makeBill(List<Line> cart, Service service, String pin, List<String> ex, bool firstUsed) {
  final qty = cart.fold(0, (n, l) => n + l.qty), tyresSum = cart.fold(0, (n, l) => n + l.qty * tyreBySku(l.sku).price);
  final fits = service != Service.delivery, free = service == Service.showroom && !firstUsed;
  final fitting = !fits || free ? 0 : qty * Config.fittingPerTyre;
  final e = fits ? extras.where((x) => ex.contains(x.id)).fold(0, (n, x) => n + x.price * (x.perTyre ? qty : 1)) : 0;
  final fee = switch (service) { Service.delivery => deliveryFee(qty, pin) ?? 0, Service.pickup => Config.pickupFee, _ => 0 };
  return Bill(tyres: tyresSum, fitting: fitting, fittingFree: free, extras: e, fee: fee, total: tyresSum + fitting + e + fee);
}

typedef Warn = ({String id, String text, Map<String, Object> vars});

/// Everything that should make a customer stop and look before paying (CUS-06).
List<Warn> cartWarnings(Store s) {
  final ts = [for (final l in s.cart) tyreBySku(l.sku)], car = s.activeCar, w = <Warn>[];
  if (ts.length > 1) {
    if (ts.map((t) => t.size).toSet().length > 1) {
      w.add((id: 'size', text: 'These tyres are different sizes. They cannot go on the same car together.', vars: {}));
    } else {
      w.add((id: 'mix', text: 'You are mixing different tyres. Keep the same tyre on both wheels of an axle.', vars: {}));
    }
  }
  if (car != null && ts.any((t) => fit(t, car) == Fit.no)) w.add((id: 'fit', text: 'Some tyres are not the listed size for your {car}.', vars: {'car': vehicleById(car.vehicle).model}));
  if (ts.any((t) => t.stock == Stock.confirm)) w.add((id: 'stock', text: 'One tyre needs a stock check. You pay only after the seller confirms.', vars: {}));
  return w;
}

List<({String seller, List<Line> lines})> bySeller(List<Line> cart) {
  final m = <String, List<Line>>{};
  for (final l in cart) {
    m.putIfAbsent(tyreBySku(l.sku).maker.seller, () => []).add(l);
  }
  return [for (final e in m.entries) (seller: e.key, lines: e.value)];
}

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
  final d = DateTime.now();
  return [for (var i = 0; i < n; i++) DateTime(d.year, d.month, d.day + from + i)];
}

String dayKey(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
DateTime fromKey(String k) => DateTime.parse(k);

/// ---- Shop filter and search
class Filter {
  final Set<String> brands, uses;
  final String? size;
  final bool mine, stock;
  final String sort;
  const Filter({this.brands = const {}, this.uses = const {}, this.size, this.mine = true, this.stock = false, this.sort = 'fit'});
  Filter copy({Set<String>? brands, Set<String>? uses, String? size, bool noSize = false, bool? mine, bool? stock, String? sort}) => Filter(brands: brands ?? this.brands, uses: uses ?? this.uses, size: noSize ? null : size ?? this.size, mine: mine ?? this.mine, stock: stock ?? this.stock, sort: sort ?? this.sort);
  int get count => brands.length + uses.length + (size != null ? 1 : 0) + (stock ? 1 : 0);
}

List<Tyre> runFilter(Filter x, MyCar? car) {
  final size = x.size ?? (x.mine && car != null ? carSize(car) : null);
  int rank(Tyre t) => (fit(t, car) == Fit.fits ? 0 : 2) + switch (t.stock) { Stock.inStock => 0, Stock.confirm => 1, Stock.out => 4 };
  return tyres.where((t) => (x.brands.isEmpty || x.brands.contains(t.brand)) && (x.uses.isEmpty || x.uses.contains(t.use)) && (size == null || t.size == size) && (!x.stock || t.stock == Stock.inStock)).toList()
    ..sort((a, b) => switch (x.sort) { 'low' => a.price - b.price, 'high' => b.price - a.price, _ => rank(a) != rank(b) ? rank(a) - rank(b) : a.price - b.price });
}

/// One box that understands a size typed any way, a brand, a model or a car.
({String? size, List<Brand> brands, List<Vehicle> cars, List<Tyre> tyres}) searchAll(String q) {
  final s = q.trim().toLowerCase();
  if (s.isEmpty) return (size: null, brands: [], cars: [], tyres: []);
  final size = normaliseSize(s), words = s.split(RegExp(r'\s+'));
  bool has(String h) => words.every((w) => h.toLowerCase().contains(w));
  return (
    size: size,
    brands: size != null ? [] : brands.where((b) => has(b.name)).toList(),
    cars: size != null ? [] : vehicles.where((v) => has(v.name)).toList(),
    tyres: size != null ? tyres.where((t) => t.size == size).toList() : tyres.where((t) => has('${t.maker.name} ${t.name} ${t.pattern} ${t.use} ${t.size} r${t.r}')).toList(),
  );
}

/// ---- Help me choose
typedef Answers = ({String road, String care, int kmDay});
typedef Pick = ({Tyre t, int score, List<String> why});

/// Scores only facts we hold about each tyre: what it is made for, its price and its warranty.
List<Pick> choose(Answers a, String size) {
  final list = tyres.where((t) => t.size == size && t.stock != Stock.out).toList();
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
  ]..sort((x, y) => y.score != x.score ? y.score - x.score : x.t.price - y.t.price);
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
  final z = parseSize(size)!, side = z.w * z.p / 100, dia = z.r * 25.4 + side * 2;
  return (dia: dia, side: side, round: dia * 3.14159265);
}

/// True speed when the dial shows [shown], after changing from [from] to [to].
double trueSpeed(double shown, String from, String to) => shown * sizeMath(to).dia / sizeMath(from).dia;
