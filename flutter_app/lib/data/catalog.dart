// The sample catalogue. Every product, price and code here is a placeholder until the owner and the service
// partners give the real list. Names of fields follow the backend contract (segment, condition, MRP).
import 'config.dart';

enum Stock { inStock, confirm, out }

/// Vehicle classes, named as the backend names them.
enum Segment { twoWheeler, threeWheeler, passengerCar, scv, lcv, hcv, tractor, otr }

enum ProductType { tyre, tube }

enum Condition { brandNew, retread, refurbished }

const segmentNames = {
  Segment.twoWheeler: 'Bike & scooter', Segment.threeWheeler: 'Auto', Segment.passengerCar: 'Car', Segment.scv: 'Small truck',
  Segment.lcv: 'Light truck', Segment.hcv: 'Truck & bus', Segment.tractor: 'Tractor', Segment.otr: 'OTR & loader',
};

/// Our rendered tyre for each class; cars use the photograph of each brand instead.
const _segPic = {
  Segment.twoWheeler: 'bike', Segment.threeWheeler: 'scv', Segment.scv: 'scv', Segment.lcv: 'lcv', Segment.hcv: 'hcv', Segment.tractor: 'farm', Segment.otr: 'otr',
};

class Brand {
  final String id, name, line;
  const Brand(this.id, this.name, this.line);
}

/// MRF is shown first everywhere (client change 10).
final List<Brand> brands = [
  Brand('mrf', 'MRF', 'Built to last'),
  Brand('ceat', 'CEAT', 'Calm in the city'),
  Brand('apollo', 'Apollo', 'Soft on bad roads'),
  Brand('jk', 'JK Tyre', 'Easy on the pocket'),
  Brand('bridgestone', 'Bridgestone', 'Quiet on the highway'),
];
/// Makers the server lists that have no picture of their own here.
final List<Brand> otherBrands = [];
Brand brandById(String id) => [...brands, ...otherBrands].firstWhere((b) => b.id == id, orElse: () => Brand(id, id, ''));
int brandRank(String id) {
  final i = brands.indexWhere((b) => b.id == id);
  return i < 0 ? brands.length : i;
}

/// Car sizes sold in the last fifteen years, newest fitments first.
const carSizeList = [
  '185/65 R15', '165/80 R14', '165/70 R14', '195/55 R16', '205/65 R16', '215/60 R17', '195/60 R16', '215/60 R16',
  '145/80 R12', '155/65 R14', '185/70 R14', '175/65 R15', '185/55 R16', '205/65 R15', '215/55 R17', '235/70 R16', '235/65 R17',
];

class _Model {
  final String id, brand, name, pattern, use;
  final double factor;
  final int years;
  const _Model(this.id, this.brand, this.name, this.pattern, this.use, this.factor, this.years);
}

/// One size in one class: sample price before the model factor, what it carries, how fast, and whether it needs a tube.
class _Size {
  final String size, load, speed;
  final int price, kg;
  final bool tubeless;
  final int tube; // price of a tube for this size; 0 = none sold
  const _Size(this.size, this.price, this.load, this.kg, this.speed, {this.tubeless = true, this.tube = 0});
}

const _kmh = {'J': 100, 'K': 110, 'L': 120, 'M': 130, 'P': 150, 'S': 180, 'T': 190, 'H': 210, 'V': 240};

const _sizes = <Segment, List<_Size>>{
  Segment.passengerCar: [
    _Size('185/65 R15', 4599, '88', 560, 'H'), _Size('165/80 R14', 3899, '85', 515, 'T'), _Size('165/70 R14', 3699, '81', 462, 'T'), _Size('195/55 R16', 5799, '87', 545, 'H'),
    _Size('205/65 R16', 6699, '95', 690, 'H'), _Size('215/60 R17', 8299, '96', 710, 'H'), _Size('195/60 R16', 6199, '89', 580, 'H'), _Size('215/60 R16', 6899, '95', 690, 'H'),
    _Size('145/80 R12', 2799, '74', 375, 'T'), _Size('155/65 R14', 3399, '75', 387, 'T'), _Size('185/70 R14', 4199, '88', 560, 'T'), _Size('175/65 R15', 4699, '84', 500, 'T'),
    _Size('185/55 R16', 5399, '83', 487, 'H'), _Size('205/65 R15', 5999, '94', 670, 'H'), _Size('215/55 R17', 8799, '94', 670, 'V'), _Size('235/70 R16', 8499, '106', 950, 'T'), _Size('235/65 R17', 9499, '104', 900, 'H'),
  ],
  Segment.twoWheeler: [
    _Size('80/100-18', 1599, '47', 175, 'P', tube: 299), _Size('90/90-12', 1499, '54', 212, 'J', tube: 279), _Size('90/100-10', 1399, '53', 206, 'J', tube: 259), _Size('100/90-19', 2399, '57', 230, 'P', tube: 379),
    _Size('120/80-18', 2999, '62', 265, 'P', tube: 429), _Size('2.75-18', 1299, '42', 150, 'P', tubeless: false, tube: 279), _Size('3.00-18', 1499, '52', 200, 'P', tubeless: false, tube: 299),
  ],
  Segment.threeWheeler: [_Size('4.00-8', 1299, '76', 400, 'J', tubeless: false, tube: 249)],
  Segment.scv: [_Size('145 R12', 2999, '86', 530, 'P', tubeless: false, tube: 299)],
  Segment.lcv: [_Size('7.00 R15', 6799, '113', 1150, 'L', tubeless: false, tube: 699)],
  Segment.hcv: [_Size('10.00-20', 19499, '146', 3000, 'K', tubeless: false, tube: 1899), _Size('295/80 R22.5', 23999, '152', 3550, 'L')],
  Segment.tractor: [_Size('6.00-16', 2499, '88', 560, 'J', tubeless: false, tube: 449), _Size('13.6-28', 17999, '128', 1800, 'J', tubeless: false, tube: 1999)],
  Segment.otr: [_Size('12.5/80-18', 10999, '138', 2360, 'J', tube: 1299), _Size('16.9-28', 26999, '152', 3550, 'J', tubeless: false, tube: 2799)],
};

const _models = <Segment, List<_Model>>{
  Segment.passengerCar: [
    _Model('ecotred', 'mrf', 'Ecotred', 'Zig-zag block', 'City', 1.13, 6),
    _Model('milaze', 'ceat', 'Milaze X3', 'Four-rib touring', 'City', 1, 5),
    _Model('amazer', 'apollo', 'Amazer 4G', 'Asymmetric comfort', 'Highway', 1.065, 5),
    _Model('ultima', 'jk', 'Ultima', 'Directional V', 'Rain', .913, 5),
    _Model('sturdo', 'bridgestone', 'Sturdo', 'S-groove highway', 'Highway', 1.24, 5),
  ],
  Segment.twoWheeler: [
    _Model('zapper', 'mrf', 'Nylogrip Zapper', 'Curved grooves', 'City', 1.08, 5),
    _Model('zoom', 'ceat', 'Zoom', 'Arrow tread', 'City', 1, 5),
    _Model('actigrip', 'apollo', 'ActiGrip', 'Sipe lines', 'Rain', .97, 5),
    _Model('blaze', 'jk', 'Blaze', 'Directional V', 'Highway', .92, 5),
  ],
  Segment.threeWheeler: [_Model('autorib', 'mrf', 'Auto Rib', 'Deep rib', 'City', 1.08, 3), _Model('automile', 'ceat', 'Auto Mile', 'Block and rib', 'City', 1, 3)],
  Segment.scv: [_Model('riblug', 'mrf', 'Rib Lug', 'Rib and lug', 'City', 1.1, 3), _Model('amar', 'apollo', 'Amar Gold', 'Rib', 'Highway', 1, 3), _Model('jetway', 'jk', 'Jetway', 'Lug', 'Rough', .95, 3)],
  Segment.lcv: [_Model('superlug', 'mrf', 'Super Lug', 'Cross lug', 'Rough', 1.1, 3), _Model('buland', 'ceat', 'Buland', 'Rib and lug', 'Highway', 1, 3), _Model('loadstar', 'apollo', 'LoadStar', 'Deep rib', 'Highway', 1.02, 3)],
  Segment.hcv: [
    _Model('muscle', 'mrf', 'Steel Muscle', 'Heavy lug', 'Rough', 1.09, 3), _Model('endurace', 'apollo', 'EnduRace', 'Five rib', 'Highway', 1.02, 3),
    _Model('jetsteel', 'jk', 'Jetsteel', 'Rib', 'Highway', .96, 3), _Model('r150', 'bridgestone', 'R150', 'Zig-zag rib', 'Highway', 1.18, 3),
  ],
  Segment.tractor: [_Model('shakti', 'mrf', 'Shakti', 'Chevron lug', 'Rough', 1.1, 4), _Model('krishak', 'apollo', 'Krishak', 'Chevron lug', 'Rough', 1, 4), _Model('aayush', 'ceat', 'Aayushmaan', 'Deep lug', 'Rough', .98, 4)],
  Segment.otr: [_Model('loader', 'mrf', 'Muscle Loader', 'Block lug', 'Rough', 1.1, 3), _Model('digmaster', 'ceat', 'Loader XL', 'Block lug', 'Rough', 1, 3)],
};

const _stock = {'sturdo|185/65 R15': Stock.confirm, 'ecotred|205/65 R16': Stock.out, 'ultima|215/60 R17': Stock.confirm, 'amazer|165/70 R14': Stock.out};

/// Listings whose service partner chose to sell at the printed M.R.P. (client change 3).
const _atMrp = {'sturdo-2156017', 'amazer-2056516', 'r150-29580225'};

/// Charm pricing to x99, same rule for every SKU (PRI-02).
int charm(num n) => ((n + 1) / 100).round() * 100 - 1;

/// The same number for every listing of one size, however it is typed.
String sizeKey(String s) => s.replaceAll(RegExp(r'\D'), '');

class Tyre {
  final String sku, brand, name, pattern, use, size, load, speed;
  final int price, mrp, months, kg;
  final Stock stock;
  final Segment seg;
  final ProductType type;
  final Condition condition;
  final bool tubeless;

  /// Retread and refurbished only: tread left in mm and age of the casing in months.
  final double? tread;
  final int? age;
  const Tyre({required this.sku, required this.brand, required this.name, required this.pattern, required this.use, required this.size, required this.load, required this.speed, required this.price, required this.mrp, required this.stock, required this.months, required this.kg, required this.seg, this.type = ProductType.tyre, this.condition = Condition.brandNew, this.tubeless = true, this.tread, this.age});
  Brand get maker => brandById(brand);
  bool get isTube => type == ProductType.tube;
  bool get isNew => condition == Condition.brandNew;
  String get img => isTube ? 'tube' : 'tyre-$_pic';
  String get _pic => _segPic[seg] ?? (const ['mrf', 'ceat', 'apollo', 'jk', 'bridgestone'].contains(brand) ? brand : 'apollo');

  /// Name of the turning frames in assets/seq; tubes do not turn.
  String? get spin => isTube ? null : _pic;
  int get warranty => months ~/ 12;
  int get kmh => _kmh[speed] ?? 0;
  int get off => mrp > price ? ((mrp - price) * 100 / mrp).round() : 0;
}

/// Width, side height (both mm) and rim (inches) of a size written the metric or the inch way.
({double w, double side, double rim})? measure(String s) {
  var m = RegExp(r'^(\d{2,3})/(\d{2,3})\s*(?:Z?R|-|\s)\s*(\d{2}(?:\.5)?)').firstMatch(s);
  if (m != null) {
    final w = double.parse(m[1]!);
    return (w: w, side: w * double.parse(m[2]!) / 100, rim: double.parse(m[3]!));
  }
  m = RegExp(r'^(\d{3})\s*R\s*(\d{2})').firstMatch(s);
  if (m != null) {
    final w = double.parse(m[1]!);
    return (w: w, side: w * .8, rim: double.parse(m[2]!));
  }
  m = RegExp(r'^(\d{1,2}(?:\.\d+)?)(?:/(\d{2}))?\s*(?:R|-|\s)\s*(\d{1,2}(?:\.5)?)').firstMatch(s);
  if (m == null) return null;
  final w = double.parse(m[1]!) * 25.4;
  return (w: w, side: w * (m[2] == null ? .95 : double.parse(m[2]!) / 100), rim: double.parse(m[3]!));
}

/// A size in three readable pieces (width, side, rim), as written on the sidewall.
({String w, String side, String rim}) sizeParts(String s) {
  final m = RegExp(r'^([\d.]+)(/\d+)?\s*(.*)$').firstMatch(s)!;
  return (w: m[1]!, side: m[2] ?? '', rim: m[3]!);
}

/// Metric car sizes only: width, profile and rim as whole numbers.
({int w, int p, int r})? parseSize(String s) {
  final m = RegExp(r'(\d{3})\D+(\d{2})\D+(\d{2})').firstMatch(s);
  return m == null ? null : (w: int.parse(m[1]!), p: int.parse(m[2]!), r: int.parse(m[3]!));
}

/// Accepts 185/65R15, 1856515, 10.00 20 or 80-100-18 and returns the size as we write it.
String? normaliseSize(String q) {
  final d = sizeKey(q);
  if (d.length < 3) return null;
  for (final s in _allSizes) {
    if (sizeKey(s) == d) return s;
  }
  return d.length < 7 ? null : '${d.substring(0, 3)}/${d.substring(3, 5)} R${d.substring(5, 7)}';
}

/// Finds a tyre size and the DOT week/year inside text read from a photo of the sidewall.
({String? size, String? dot}) readSidewall(String text) {
  final s = text.toUpperCase().replaceAll('O', '0');
  String? size;
  for (final m in RegExp(r'(?<!\d)(\d{3})\s*[/\\|1I ]\s*(\d{2})\s*Z?R\s*F?\s*(\d{2})(?!\d)').allMatches(s)) {
    final w = int.parse(m[1]!), p = int.parse(m[2]!), r = int.parse(m[3]!);
    if (w >= 125 && w <= 355 && w % 5 == 0 && p >= 25 && p <= 85 && p % 5 == 0 && r >= 12 && r <= 23) {
      size = '$w/$p R$r';
      break;
    }
  }
  // Inch sizes on bikes, trucks and tractors, such as 10.00-20 or 2.75-18.
  if (size == null) {
    for (final x in _allSizes) {
      if (x.contains('.') && s.replaceAll(' ', '').contains(x.replaceAll(' ', ''))) {
        size = x;
        break;
      }
    }
  }
  final d = RegExp(r'D[0Q]T[A-Z0-9 ]*?(?<!\d)([0-5]\d[0-4]\d)(?!\d)').firstMatch(s);
  final wk = d == null ? 0 : int.parse(d[1]!.substring(0, 2));
  return (size: size, dot: wk >= 1 && wk <= 53 ? d![1] : null);
}

final _allSizes = {for (final l in _sizes.values) for (final z in l) z.size};

/// Every size we list for one class of vehicle.
List<String> sizesOf(Segment s) => [for (final z in _sizes[s]!) z.size];

Tyre _new(Segment seg, _Model m, _Size z) {
  final price = charm(z.price * m.factor), sku = '${m.id}-${sizeKey(z.size)}';
  return Tyre(sku: sku, brand: m.brand, name: m.name, pattern: m.pattern, use: m.use, size: z.size, load: z.load, speed: z.speed, price: price, mrp: _atMrp.contains(sku) ? price : charm(price * 1.18), stock: _stock['${m.id}|${z.size}'] ?? Stock.inStock, months: m.years * 12, kg: z.kg, seg: seg, tubeless: z.tubeless);
}

/// Tubes are sold under the two brands most asked for.
Tyre _tube(Segment seg, _Size z, String brand) {
  final price = charm(z.tube * (brand == 'mrf' ? 1.08 : 1));
  return Tyre(sku: 'tube-$brand-${sizeKey(z.size)}', brand: brand, name: 'Butyl tube', pattern: 'Inner tube', use: 'City', size: z.size, load: '', speed: '', price: price, mrp: charm(price * 1.25), stock: Stock.inStock, months: 6, kg: 0, seg: seg, type: ProductType.tube, tubeless: false);
}

/// (segment, size, casing brand, share of the new price, tread left in mm, casing age in months)
const _retreads = [
  (Segment.hcv, '10.00-20', 'mrf', .46, 15.0, 26), (Segment.hcv, '10.00-20', 'apollo', .43, 14.0, 30), (Segment.hcv, '295/80 R22.5', 'jk', .44, 15.0, 24),
  (Segment.lcv, '7.00 R15', 'mrf', .48, 10.0, 22), (Segment.tractor, '13.6-28', 'apollo', .45, 24.0, 34), (Segment.otr, '16.9-28', 'mrf', .5, 26.0, 28),
];
const _refurbished = [
  (Segment.passengerCar, '185/65 R15', 'mrf', .55, 6.0, 18), (Segment.passengerCar, '185/65 R15', 'ceat', .5, 5.5, 24), (Segment.passengerCar, '165/80 R14', 'apollo', .52, 6.0, 20),
  (Segment.passengerCar, '205/65 R16', 'mrf', .55, 5.5, 22), (Segment.scv, '145 R12', 'ceat', .5, 5.5, 19), (Segment.hcv, '295/80 R22.5', 'bridgestone', .52, 10.0, 21),
];

Tyre _used(Condition c, (Segment, String, String, double, double, int) r) {
  final (seg, size, brand, share, tread, age) = r;
  final z = _sizes[seg]!.firstWhere((x) => x.size == size), price = charm(z.price * share), re = c == Condition.retread;
  return Tyre(sku: '${re ? 're' : 'rf'}-$brand-${sizeKey(size)}', brand: brand, name: re ? 'Retread' : 'Refurbished', pattern: re ? 'New tread on a checked casing' : 'Repaired and checked', use: seg == Segment.passengerCar ? 'City' : 'Highway', size: size, load: z.load, speed: z.speed, price: price, mrp: price, stock: Stock.inStock, months: re ? 6 : 3, kg: z.kg, seg: seg, condition: c, tubeless: z.tubeless, tread: tread, age: age);
}

/// Everything on sale. A condition the owner has switched off never appears.
final tyres = [
  for (final seg in Segment.values) ...[
    for (final z in _sizes[seg]!) for (final m in _models[seg]!) _new(seg, m, z),
    for (final z in _sizes[seg]!) if (z.tube > 0) for (final b in const ['mrf', 'ceat']) _tube(seg, z, b),
  ],
  if (Config.sellRetread) for (final r in _retreads) _used(Condition.retread, r),
  if (Config.sellRefurbished) for (final r in _refurbished) _used(Condition.refurbished, r),
];
final _bySku = {for (final t in tyres) t.sku: t};
Tyre? tyreOrNull(String? sku) => _bySku[sku];
Tyre tyreBySku(String sku) => _bySku[sku]!;

/// A connected build swaps the sample listings for the server's.
void loadTyres(List<Tyre> all) {
  tyres
    ..clear()
    ..addAll(all);
  _bySku
    ..clear()
    ..addAll({for (final t in all) t.sku: t});
  carTyres
    ..clear()
    ..addAll(all.where((t) => t.seg == Segment.passengerCar && t.isNew && !t.isTube));
}

/// Something once ordered that is no longer on sale: it still has to show in the order.
void keepTyre(Tyre t) => _bySku.putIfAbsent(t.sku, () => t);

/// New car tyres: the brand wheel, the size dials and "help me choose" work on these.
final carTyres = [for (final t in tyres) if (t.seg == Segment.passengerCar && t.isNew && !t.isTube) t];
int lowestPrice(String brand) {
  var at = carTyres.where((t) => t.brand == brand && t.stock != Stock.out);
  if (at.isEmpty) at = carTyres.where((t) => t.brand == brand);
  return at.isEmpty ? 0 : at.map((t) => t.price).reduce((a, b) => a < b ? a : b);
}

int? deliveryDays(Tyre t, String pin) => zones[pin] == null ? null : switch (t.stock) { Stock.inStock => 1, Stock.confirm => 3, Stock.out => null };
int? deliveryFee(int qty, String pin) {
  final r = deliveryRate(pin);
  return r == null ? null : r * qty;
}
