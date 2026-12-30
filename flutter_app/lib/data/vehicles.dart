class Vehicle {
  final String id, make, model, type, img;
  final int from, to;
  final List<({String name, String size})> variants;

  /// Picture proportions and both wheels (centre x, centre y, radius) as fractions, measured by tools/wheels.py.
  final double ar;
  final List<(double, double, double)> wheels;
  const Vehicle(this.id, this.make, this.model, this.type, this.img, this.from, this.to, this.variants, this.ar, this.wheels);
  String get name => '$make $model';
}

/// Sample fitment table. Must be replaced by maker-approved data before launch (CAT-05).
const vehicles = [
  Vehicle('swift', 'Maruti', 'Swift', 'Hatchback', 'car-swift', 2018, 2026, [(name: 'ZXi', size: '185/65 R15'), (name: 'LXi / VXi', size: '165/80 R14')], 2.1352, [(.1542, .8075, .0885), (.8188, .811, .0877)]),
  Vehicle('baleno', 'Maruti', 'Baleno', 'Hatchback', 'car-baleno', 2019, 2026, [(name: 'Sigma / Delta', size: '185/65 R15'), (name: 'Zeta / Alpha', size: '195/55 R16')], 2.2, [(.155, .8048, .0878), (.82, .7968, .0905)]),
  Vehicle('wagonr', 'Maruti', 'WagonR', 'Hatchback', 'car-wagonr', 2019, 2026, [(name: 'LXi / VXi', size: '165/70 R14')], 1.8122, [(.1436, .8277, .0942), (.8432, .8277, .0942)]),
  Vehicle('creta', 'Hyundai', 'Creta', 'SUV', 'car-creta', 2020, 2026, [(name: 'E / EX / S', size: '205/65 R16'), (name: 'SX', size: '215/60 R17')], 2.3355, [(.1841, .78, .0915), (.8182, .7843, .0905)]),
  Vehicle('nexon', 'Tata', 'Nexon', 'SUV', 'car-nexon', 2020, 2026, [(name: 'Smart / Pure', size: '195/60 R16'), (name: 'Creative / Fearless', size: '215/60 R16')], 2.1526, [(.1709, .7953, .0942), (.8255, .7933, .0951)]),
];
Vehicle vehicleById(String id) => vehicles.firstWhere((v) => v.id == id, orElse: () => vehicles.first);
