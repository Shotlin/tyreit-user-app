import 'config.dart';

enum Stock { inStock, confirm, out }

class Brand {
  final String id, name, seller, line;
  const Brand(this.id, this.name, this.seller, this.line);
}

const brands = [
  Brand('ceat', 'CEAT', 'Authorised CEAT partner, Jhansi', 'Calm in the city'),
  Brand('apollo', 'Apollo', 'Authorised Apollo partner, Jhansi', 'Soft on bad roads'),
  Brand('mrf', 'MRF', 'MRF showroom, Jhansi', 'Built to last'),
  Brand('jk', 'JK Tyre', 'Authorised JK Tyre partner, Jhansi', 'Easy on the pocket'),
  Brand('bridgestone', 'Bridgestone', 'Authorised Bridgestone partner, Jhansi', 'Quiet on the highway'),
];
Brand brandById(String id) => brands.firstWhere((b) => b.id == id);

const allSizes = ['185/65 R15', '165/80 R14', '165/70 R14', '195/55 R16', '205/65 R16', '215/60 R17', '195/60 R16', '215/60 R16'];

class _Model {
  final String id, brand, name, pattern, use;
  final double factor;
  final int warranty;
  const _Model(this.id, this.brand, this.name, this.pattern, this.use, this.factor, this.warranty);
}

const _models = [
  _Model('milaze', 'ceat', 'Milaze X3', 'Four-rib touring', 'City', 1, 5),
  _Model('amazer', 'apollo', 'Amazer 4G', 'Asymmetric comfort', 'Highway', 1.065, 5),
  _Model('ultima', 'jk', 'Ultima', 'Directional V', 'Rain', .913, 5),
  _Model('ecotred', 'mrf', 'Ecotred', 'Zig-zag block', 'City', 1.13, 6),
  _Model('sturdo', 'bridgestone', 'Sturdo', 'S-groove highway', 'Highway', 1.24, 5),
];
const _base = {
  '185/65 R15': (4599, '88', 'H'), '165/80 R14': (3899, '85', 'T'), '165/70 R14': (3699, '81', 'T'), '195/55 R16': (5799, '87', 'H'),
  '205/65 R16': (6699, '95', 'H'), '215/60 R17': (8299, '96', 'H'), '195/60 R16': (6199, '89', 'H'), '215/60 R16': (6899, '95', 'H'),
};
const _stock = {'sturdo|185/65 R15': Stock.confirm, 'ecotred|205/65 R16': Stock.out, 'ultima|215/60 R17': Stock.confirm, 'amazer|165/70 R14': Stock.out};

/// Charm pricing to x99, same rule for every SKU (PRI-02).
int charm(num n) => ((n + 1) / 100).round() * 100 - 1;

class Tyre {
  final String sku, brand, name, pattern, use, size, load, speed;
  final int w, p, r, price, warranty;
  final Stock stock;
  const Tyre({required this.sku, required this.brand, required this.name, required this.pattern, required this.use, required this.size, required this.w, required this.p, required this.r, required this.load, required this.speed, required this.price, required this.stock, required this.warranty});
  Brand get maker => brandById(brand);
  String get img => 'tyre-$brand';
}

({int w, int p, int r})? parseSize(String s) {
  final m = RegExp(r'(\d{3})\D+(\d{2})\D+(\d{2})').firstMatch(s);
  return m == null ? null : (w: int.parse(m[1]!), p: int.parse(m[2]!), r: int.parse(m[3]!));
}

/// Accepts 185/65R15, 185 65 15, 1856515, 185-65-r15 and returns "185/65 R15".
String? normaliseSize(String q) {
  final d = q.replaceAll(RegExp(r'\D'), '');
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
  final d = RegExp(r'D[0Q]T[A-Z0-9 ]*?(?<!\d)([0-5]\d[0-4]\d)(?!\d)').firstMatch(s);
  final wk = d == null ? 0 : int.parse(d[1]!.substring(0, 2));
  return (size: size, dot: wk >= 1 && wk <= 53 ? d![1] : null);
}

final tyres = [
  for (final m in _models)
    for (final size in allSizes)
      () {
        final b = _base[size]!, z = parseSize(size)!;
        return Tyre(sku: '${m.id}-${z.w}${z.p}${z.r}', brand: m.brand, name: m.name, pattern: m.pattern, use: m.use, size: size, w: z.w, p: z.p, r: z.r, load: b.$2, speed: b.$3, price: charm(b.$1 * m.factor), stock: _stock['${m.id}|$size'] ?? Stock.inStock, warranty: m.warranty);
      }(),
];
final _bySku = {for (final t in tyres) t.sku: t};
Tyre? tyreOrNull(String? sku) => _bySku[sku];
Tyre tyreBySku(String sku) => _bySku[sku]!;

const loadKg = {'81': 462, '85': 515, '87': 545, '88': 560, '89': 580, '95': 690, '96': 710};
const speedKmh = {'T': 190, 'H': 210, 'V': 240};
int? deliveryDays(Tyre t, String pin) => zones[pin] == null ? null : switch (t.stock) { Stock.inStock => 1, Stock.confirm => 3, Stock.out => null };
int? deliveryFee(int qty, String pin) {
  final r = deliveryRate(pin);
  return r == null ? null : r * qty;
}
