import 'catalog.dart';
import 'config.dart';

/// One version of a vehicle. [rear] is set only where the back wheels take another size.
class Variant {
  final String name, size;
  final String? rear;
  final int from, to;
  const Variant(this.name, this.size, {this.rear, this.from = 2011, this.to = 2026});
}

class Vehicle {
  final String id, make, model, type, img;
  final Segment seg;
  final List<Variant> variants;

  /// Picture proportions and both wheels (centre x, centre y, radius) as fractions, measured by tools/wheels.py
  /// and tools/vehicle_art.py.
  final double ar;
  final List<(double, double, double)> wheels;
  const Vehicle(this.id, this.make, this.model, this.type, this.img, this.seg, this.variants, this.ar, this.wheels);
  String get name => '$make $model';

  /// Model years we offer: never before the model existed, never more than fifteen years back (client change 11).
  int get from {
    final first = variants.map((v) => v.from).reduce((a, b) => a < b ? a : b), oldest = DateTime.now().year - Config.carYearsBack;
    return first > oldest ? first : oldest;
  }

  int get to => variants.map((v) => v.to).reduce((a, b) => a > b ? a : b);

  /// The versions that were on sale in [year], with their position in [variants].
  List<(int, Variant)> versionsIn(int year) => [for (var i = 0; i < variants.length; i++) if (year >= variants[i].from && year <= variants[i].to) (i, variants[i])];
}

/// Sample fitment table. Must be replaced by maker-approved data before launch (CAT-05).
final List<Vehicle> vehicles = [
  Vehicle('swift', 'Maruti', 'Swift', 'Hatchback', 'car-swift', Segment.passengerCar, [Variant('ZXi', '185/65 R15'), Variant('LXi / VXi', '165/80 R14')], 2.1352, [(.1542, .8075, .0885), (.8188, .811, .0877)]),
  Vehicle('baleno', 'Maruti', 'Baleno', 'Hatchback', 'car-baleno', Segment.passengerCar, [Variant('Sigma / Delta', '185/65 R15', from: 2015), Variant('Zeta / Alpha', '195/55 R16', from: 2015)], 2.2, [(.155, .8048, .0878), (.82, .7968, .0905)]),
  Vehicle('wagonr', 'Maruti', 'WagonR', 'Hatchback', 'car-wagonr', Segment.passengerCar, [Variant('LXi / VXi', '165/70 R14', from: 2019), Variant('LXi / VXi', '155/65 R14', to: 2018)], 1.8122, [(.1436, .8277, .0942), (.8432, .8277, .0942)]),
  Vehicle('alto', 'Maruti', 'Alto 800', 'Hatchback', 'v-alto', Segment.passengerCar, [Variant('Std / LXi / VXi', '145/80 R12', from: 2012, to: 2023)], 2.1318, [(.1332, .811, .088), (.8359, .8091, .089)]),
  Vehicle('i20', 'Hyundai', 'i20', 'Hatchback', 'v-i20', Segment.passengerCar, [Variant('Magna', '185/70 R14'), Variant('Sportz', '185/65 R15', from: 2020), Variant('Asta', '195/55 R16')], 2.4229, [(.1586, .7632, .0955), (.8223, .7632, .0958)]),
  Vehicle('city', 'Honda', 'City', 'Sedan', 'v-city', Segment.passengerCar, [Variant('SV / V', '175/65 R15', to: 2019), Variant('VX / ZX', '185/55 R16')], 2.7094, [(.2141, .7648, .0863), (.8123, .7672, .0853)]),
  Vehicle('creta', 'Hyundai', 'Creta', 'SUV', 'car-creta', Segment.passengerCar, [Variant('E / EX / S', '205/65 R16', from: 2015), Variant('SX', '215/60 R17', from: 2015)], 2.3355, [(.1841, .78, .0915), (.8182, .7843, .0905)]),
  Vehicle('nexon', 'Tata', 'Nexon', 'SUV', 'car-nexon', Segment.passengerCar, [Variant('Smart / Pure', '195/60 R16', from: 2017), Variant('Creative / Fearless', '215/60 R16', from: 2017)], 2.1526, [(.1709, .7953, .0942), (.8255, .7933, .0951)]),
  Vehicle('innova', 'Toyota', 'Innova', 'MPV', 'v-innova', Segment.passengerCar, [Variant('G / E', '205/65 R15', to: 2015), Variant('Crysta GX', '205/65 R16', from: 2016), Variant('Crysta ZX', '215/55 R17', from: 2016)], 2.3965, [(.2105, .8028, .0811), (.8068, .7985, .0825)]),
  Vehicle('scorpio', 'Mahindra', 'Scorpio', 'SUV', 'v-scorpio', Segment.passengerCar, [Variant('SLE / LX', '235/70 R16', to: 2017), Variant('Classic S / S11', '235/65 R17', from: 2015)], 2.0599, [(.2141, .8062, .0943), (.8405, .8043, .0948)]),
  Vehicle('splendor', 'Hero', 'Splendor Plus', 'Motorcycle', 'v-splendor', Segment.twoWheeler, [Variant('Alloy, self start', '80/100-18', from: 2014), Variant('Spoke wheel', '2.75-18', rear: '3.00-18')], 1.5471, [(.1923, .7489, .1615), (.8414, .7574, .1558)]),
  Vehicle('activa', 'Honda', 'Activa', 'Scooter', 'v-activa', Segment.twoWheeler, [Variant('6G / 125', '90/90-12', rear: '90/100-10', from: 2018), Variant('3G / 4G', '90/100-10', to: 2017)], 1.4765, [(.1568, .8181, .1199), (.875, .8154, .1243)]),
  Vehicle('classic', 'Royal Enfield', 'Classic 350', 'Motorcycle', 'v-classic', Segment.twoWheeler, [Variant('All versions', '100/90-19', rear: '120/80-18')], 1.5647, [(.1877, .7475, .1605), (.8359, .7489, .1632)]),
  Vehicle('auto', 'Bajaj', 'RE Auto', 'Three wheeler', 'v-auto', Segment.threeWheeler, [Variant('Petrol / CNG / LPG', '4.00-8')], 1.4745, [(.1532, .8639, .0905), (.9068, .8572, .0903)]),
  Vehicle('ace', 'Tata', 'Ace', 'Small commercial', 'v-ace', Segment.scv, [Variant('Gold', '145 R12')], 1.9608, [(.2014, .8298, .086), (.7723, .8226, .0893)]),
  Vehicle('bolero', 'Mahindra', 'Bolero Pik-Up', 'Light commercial', 'v-bolero', Segment.lcv, [Variant('1.3 T / 1.7 T', '7.00 R15')], 2.2495, [(.2332, .8006, .0885), (.8577, .7924, .0915)]),
  Vehicle('truck', 'Tata', 'LPT Truck', 'Heavy commercial', 'v-truck', Segment.hcv, [Variant('Tube type', '10.00-20'), Variant('Tubeless', '295/80 R22.5', from: 2018)], 2.0833, [(.2186, .8248, .0839), (.805, .8153, .0874)]),
  Vehicle('bus', 'Ashok Leyland', 'Bus', 'Passenger bus', 'v-bus', Segment.hcv, [Variant('Tube type', '10.00-20'), Variant('Tubeless', '295/80 R22.5', from: 2016)], 2.619, [(.2232, .8417, .0602), (.7823, .8369, .0626)]),
  Vehicle('tractor', 'Mahindra', '575 Tractor', 'Tractor', 'v-tractor', Segment.tractor, [Variant('DI', '6.00-16', rear: '13.6-28')], 1.5515, [(.2523, .6439, .2045), (.8159, .83, .1096)]),
  Vehicle('jcb', 'JCB', '3DX', 'Backhoe loader', 'v-jcb', Segment.otr, [Variant('All versions', '12.5/80-18', rear: '16.9-28')], 1.9164, [(.315, .7796, .1175), (.655, .8354, .0852)]),
];
Vehicle vehicleById(String id) => vehicles.firstWhere((v) => v.id == id, orElse: () => vehicles.first);
