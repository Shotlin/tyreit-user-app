/// Business settings. Every number here is a placeholder the owner must confirm (PDF page 30, open items).
class Config {
  static const showroomLine = 'Civil Lines, Jhansi 284001', showroomOpen = '9 AM to 7 PM';
  static const slabs = [(km: 5, perTyre: 50), (km: 10, perTyre: 70), (km: 20, perTyre: 100)];
  static const minPerTyre = 50, pickupFee = 299, pickupMaxKm = 10, fittingPerTyre = 75, holdMinutes = 10, maxQty = 5;
  static const slots = ['9 AM', '10 AM', '11 AM', '12 PM', '2 PM', '3 PM', '4 PM', '5 PM'];
  static const windows = ['9 AM – 12 PM', '12 – 3 PM', '3 – 6 PM'];
  static const phone = 'To be confirmed', grievance = 'Grievance officer: to be named by the owner before launch';
}

class Extra {
  final String id, name, why;
  final bool perTyre;
  final int price, was;
  const Extra(this.id, this.name, this.why, this.perTyre, this.price, this.was);
}

const extras = [
  Extra('balancing', 'Wheel balancing', 'Stops the steering from shaking at speed', true, 90, 120),
  Extra('alignment', 'Wheel alignment', 'Measured on a machine at the showroom', false, 349, 450),
  Extra('nitrogen', 'Nitrogen fill', 'Holds pressure longer than air', true, 40, 50),
];

/// PIN code to distance from the showroom in km (sample service zone).
typedef Zone = ({String area, int km});
const zones = <String, Zone>{
  '284001': (area: 'Civil Lines, Jhansi', km: 3),
  '284002': (area: 'Jhansi City', km: 6),
  '284003': (area: 'Nagra, Jhansi', km: 9),
  '284128': (area: 'Raksa, Jhansi', km: 16),
};
int? deliveryRate(String pin) {
  final z = zones[pin];
  if (z == null) return null;
  for (final s in Config.slabs) {
    if (z.km <= s.km) return s.perTyre;
  }
  return null;
}

bool canPickup(String pin) => (zones[pin]?.km ?? 999) <= Config.pickupMaxKm;
