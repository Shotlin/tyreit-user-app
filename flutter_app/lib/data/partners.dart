// Service partners and the localities we serve. ALL SAMPLE DATA: the phone numbers cannot ring anyone and the
// map positions are approximate. Real partners come from the backend (GET /v1/service-partners, /v1/localities).
import 'dart:math' as math;
import 'catalog.dart';
import 'config.dart';

/// A shop that hands over, fits or collects. Customers only ever see "Service partner", the area and the number
/// (client changes 8 and 12): never a business name, never who owns it.
class Partner {
  final String id, area, address, phone, whatsapp, hours;
  final double lat, lng;
  final Set<Segment> serves;
  const Partner(this.id, this.area, this.address, this.phone, this.whatsapp, this.hours, this.lat, this.lng, this.serves);
}

const _road = {Segment.twoWheeler, Segment.threeWheeler, Segment.passengerCar, Segment.scv};
const _heavy = {Segment.lcv, Segment.hcv, Segment.tractor, Segment.otr};

final List<Partner> partners = [
  Partner('sp1', 'Civil Lines', 'Near Elite Crossing, Civil Lines, Jhansi 284001', '+91 00000 00001', '910000000001', '9 AM to 7 PM', 25.4486, 78.5696, _road),
  Partner('sp2', 'Sipri Bazar', 'Main Road, Sipri Bazar, Jhansi 284003', '+91 00000 00002', '910000000002', '9 AM to 8 PM', 25.4615, 78.5433, _road),
  Partner('sp3', 'Kanpur Road', 'Transport Nagar, Kanpur Road, Jhansi 284128', '+91 00000 00003', '910000000003', '8 AM to 8 PM', 25.4572, 78.6030, _heavy),
];
Partner partnerById(String id) => partners.firstWhere((p) => p.id == id, orElse: () => partners.first);

class Locality {
  final String name, pin;
  final double lat, lng;
  const Locality(this.name, this.pin, this.lat, this.lng);
}

/// The first locality of a PIN gives that PIN its name.
final List<Locality> localities = [
  Locality('Civil Lines', '284001', 25.4520, 78.5640), Locality('Sadar Bazar', '284001', 25.4375, 78.5705), Locality('Cantonment', '284001', 25.4295, 78.5760), Locality('Khati Baba', '284001', 25.4190, 78.5640),
  Locality('Jhansi City', '284002', 25.4570, 78.5810), Locality('Bara Bazar', '284002', 25.4555, 78.5835), Locality('Manik Chowk', '284002', 25.4590, 78.5795), Locality('Talpura', '284002', 25.4475, 78.5790), Locality('Sainyar Gate', '284002', 25.4620, 78.5840),
  Locality('Sipri Bazar', '284003', 25.4615, 78.5440), Locality('Nagra', '284003', 25.4490, 78.5300), Locality('Prem Nagar', '284003', 25.4680, 78.5520), Locality('Nandanpura', '284003', 25.4700, 78.5380), Locality('Hansari', '284003', 25.4120, 78.5320),
  Locality('Gwalior Road', '284003', 25.4880, 78.5450), Locality('Shivpuri Road', '284003', 25.4520, 78.5150),
  Locality('Medical College', '284128', 25.4545, 78.6130), Locality('Kanpur Road', '284128', 25.4600, 78.6080), Locality('Unnao Gate', '284128', 25.4600, 78.5900),
  Locality('Raksa', '284127', 25.4940, 78.4560), Locality('BHEL Township', '284129', 25.5000, 78.5080), Locality('Baragaon', '284121', 25.4830, 78.7050),
  Locality('Barua Sagar', '284201', 25.3750, 78.7380), Locality('Babina', '284401', 25.2440, 78.4700),
];

/// Straight-line distance in km.
double kmBetween(double aLat, double aLng, double bLat, double bLng) {
  const rad = math.pi / 180;
  final dLat = (bLat - aLat) * rad, dLng = (bLng - aLng) * rad;
  final h = math.pow(math.sin(dLat / 2), 2) + math.cos(aLat * rad) * math.cos(bLat * rad) * math.pow(math.sin(dLng / 2), 2);
  return 6371 * 2 * math.asin(math.sqrt(h));
}

/// The closest service partner that looks after this class of vehicle.
Partner nearestPartner(double lat, double lng, [Segment seg = Segment.passengerCar]) {
  final list = partners.where((p) => p.serves.contains(seg)).toList()..sort((a, b) => kmBetween(lat, lng, a.lat, a.lng).compareTo(kmBetween(lat, lng, b.lat, b.lng)));
  return list.first;
}

double kmToPartner(double lat, double lng, [Segment seg = Segment.passengerCar]) {
  final p = nearestPartner(lat, lng, seg);
  return kmBetween(lat, lng, p.lat, p.lng);
}

Locality? localityOf(String pin) => localities.where((l) => l.pin == pin).firstOrNull;
Locality nearestLocality(double lat, double lng) => localities.reduce((a, b) => kmBetween(lat, lng, a.lat, a.lng) <= kmBetween(lat, lng, b.lat, b.lng) ? a : b);
Partner partnerFor(Segment seg, String pin) {
  final l = localityOf(pin) ?? localities.first;
  return nearestPartner(l.lat, l.lng, seg);
}

/// PIN to its main area and the distance to the nearest service partner.
typedef Zone = ({String area, double km});
Map<String, Zone> _zones() => {for (final l in localities.reversed) l.pin: (area: '${l.name}, Jhansi', km: kmToPartner(l.lat, l.lng))};
final zones = _zones();

/// A connected build swaps in the server's partners and localities.
void loadPlaces(List<Partner> p, List<Locality> l) {
  partners
    ..clear()
    ..addAll(p);
  localities
    ..clear()
    ..addAll(l);
  zones
    ..clear()
    ..addAll(_zones());
}
int? _rate(double km) {
  for (final s in Config.slabs) {
    if (km <= s.km) return s.perTyre;
  }
  return null;
}

/// Delivery charge per tyre, or null where we do not deliver.
int? deliveryRate(String pin) => zones[pin] == null ? null : _rate(zones[pin]!.km);

/// Pickup and drop only within 15 km of a service partner (client change 6).
bool canPickup(String pin) => (zones[pin]?.km ?? 999) <= Config.pickupMaxKm;
