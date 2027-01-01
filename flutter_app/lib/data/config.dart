import 'package:flutter/foundation.dart' show kDebugMode;
export 'partners.dart' show zones, Zone, deliveryRate, canPickup;

/// Switches for testing (make a payment fail, move an order on). Never in the app customers get.
/// Build with --dart-define=DEMO=true to show them.
const demoTools = bool.fromEnvironment('DEMO', defaultValue: kDebugMode);

/// The backend's address. Empty builds the sample app, which talks to nobody.
const apiUrl = String.fromEnvironment('API_URL');
const online = apiUrl != '';

/// Business settings. Every number here is a placeholder the owner must confirm (PDF page 30, open items).
class Config {
  // Replaced by the server's own figures in a connected build.
  static var slabs = [(km: 5, perTyre: 50), (km: 10, perTyre: 70), (km: 20, perTyre: 100)];
  static const minPerTyre = 50, carYearsBack = 15;
  static int pickupFee = 129, pickupMaxKm = 15, holdMinutes = 10, sameDayBufferMinutes = 30;

  /// Service partners take no same-day order after this hour (24 hour clock).
  static const lastHour = 19;

  /// Retread and refurbished tyres can be switched off here. The requirements (page 9) keep them off until a tyre
  /// specialist, a lawyer and an insurer approve; the user chose to sell them online.
  static const sellRetread = true, sellRefurbished = true;

  /// Fitting charge and most that can be bought at once, by class of vehicle (same order as [Segment]).
  static const fitting = [50, 60, 75, 90, 120, 250, 300, 400];
  static var maxQty = [3, 4, 5, 5, 7, 11, 4, 4];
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

final List<Extra> extras = [
  Extra('balancing', 'Wheel balancing', 'Stops the steering from shaking at speed', true, 90, 120),
  Extra('alignment', 'Wheel alignment', 'Measured on a machine at the service partner', false, 349, 450),
  Extra('nitrogen', 'Nitrogen fill', 'Holds pressure longer than air', true, 40, 50),
];
