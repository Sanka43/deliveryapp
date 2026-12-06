import 'dart:math' as math;

/// Client-side distance / estimate helpers (server quote remains source of truth).
class RideDistance {
  RideDistance._();

  static const double _earthRadiusKm = 6371.0088;

  /// Defaults when `ride_fare_config/rates` has not loaded yet.
  static const Map<String, RideFareRates> defaultFareTable =
      <String, RideFareRates>{
    'wheel': RideFareRates(
      baseLkr: 150,
      baseKm: 1.0,
      per500mLkr: 20,
      perKmLkr: 40,
      minLkr: 250,
      perStopLkr: 50,
      waitingPerMinLkr: 4,
      freeWaitingMins: 3,
      midRideWaitingPerMinLkr: 4,
      midRideFreeWaitingMins: 0,
      taxType: 'fixed',
      taxValue: 0.0,
    ),
    'bike': RideFareRates(
      baseLkr: 100,
      baseKm: 1.0,
      per500mLkr: 13,
      perKmLkr: 25,
      minLkr: 150,
      perStopLkr: 50,
      waitingPerMinLkr: 3,
      freeWaitingMins: 3,
      midRideWaitingPerMinLkr: 3,
      midRideFreeWaitingMins: 0,
      taxType: 'fixed',
      taxValue: 0.0,
    ),
    'car': RideFareRates(
      baseLkr: 200,
      baseKm: 1.0,
      per500mLkr: 25,
      perKmLkr: 50,
      minLkr: 400,
      perStopLkr: 100,
      waitingPerMinLkr: 6,
      freeWaitingMins: 3,
      midRideWaitingPerMinLkr: 6,
      midRideFreeWaitingMins: 0,
      taxType: 'fixed',
      taxValue: 0.0,
    ),
  };

  static double km(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final double phi1 = lat1 * math.pi / 180;
    final double phi2 = lat2 * math.pi / 180;
    final double dPhi = (lat2 - lat1) * math.pi / 180;
    final double dLambda = (lon2 - lon1) * math.pi / 180;

    final double a = math.sin(dPhi / 2) * math.sin(dPhi / 2) +
        math.cos(phi1) *
            math.cos(phi2) *
            math.sin(dLambda / 2) *
            math.sin(dLambda / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  static double roundedKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return (km(lat1, lon1, lat2, lon2) * 10).round() / 10;
  }

  /// Straight-line distance across consecutive points (pickup, stops…, dropoff).
  /// Mirrors the server's multi-leg haversine summation in `rideFare.ts`.
  static double multiLegKm(List<({double lat, double lng})> points) {
    if (points.length < 2) {
      return 0;
    }
    double total = 0;
    for (int i = 0; i < points.length - 1; i++) {
      total += km(
        points[i].lat,
        points[i].lng,
        points[i + 1].lat,
        points[i + 1].lng,
      );
    }
    return total;
  }

  /// Instant fare estimate (not bookable until Cloud Function quote).
  static int estimateFareLkr(
    String vehicleType,
    double distanceKm, {
    Map<String, RideFareRates>? fareTable,
    int stopCount = 0,
    int waitingMins = 0,
    int midRideWaitingMins = 0,
  }) {
    final Map<String, RideFareRates> table =
        fareTable ?? defaultFareTable;
    final RideFareRates? rates = table[vehicleType.trim().toLowerCase()];
    if (rates == null || !distanceKm.isFinite || distanceKm < 0) {
      return rates?.minLkr ?? 0;
    }

    final double baseKm = rates.baseKm > 0 ? rates.baseKm : 1.0;
    // Round to 0.1 km first, exactly like computeFareBreakdown on the server.
    final double extraKm =
        math.max(0.0, ((distanceKm - baseKm) * 10).round() / 10);
    final int steps500m = extraKm > 0 ? (extraKm / 0.5).ceil() : 0;
    final int per500mLkr = rates.per500mLkr > 0
        ? rates.per500mLkr
        : (rates.perKmLkr / 2).ceil();
    final int distanceFare = steps500m * per500mLkr;

    final int stopsFare = stopCount * rates.perStopLkr;
    final int billableWaitMins =
        math.max(0, waitingMins - rates.freeWaitingMins);
    final int pickupWaitingFare = billableWaitMins * rates.waitingPerMinLkr;
    final int billableMidWaitMins =
        math.max(0, midRideWaitingMins - rates.midRideFreeWaitingMins);
    final int midWaitingFare =
        billableMidWaitMins * rates.midRideWaitingPerMinLkr;
    final int waitingFare = pickupWaitingFare + midWaitingFare;

    final int subtotal = math.max(
      rates.minLkr,
      rates.baseLkr + distanceFare + stopsFare + waitingFare,
    );

    int tax = 0;
    if (rates.taxType == 'percentage') {
      tax = ((subtotal * rates.taxValue) / 100).round();
    } else {
      tax = rates.taxValue.floor();
    }

    return subtotal + tax;
  }

  /// Rough ETA minutes assuming average road speed by vehicle (display only).
  static int etaMinutes(String vehicleType, double distanceKm) {
    final double speedKmh = switch (vehicleType) {
      'bike' => 28,
      'car' => 32,
      _ => 25,
    };
    if (distanceKm <= 0 || speedKmh <= 0) {
      return 0;
    }
    return math.max(1, (distanceKm / speedKmh * 60).round());
  }
}

class RideFareRates {
  const RideFareRates({
    required this.baseLkr,
    required this.perKmLkr,
    required this.minLkr,
    this.baseKm = 1.0,
    this.per500mLkr = 20,
    this.perStopLkr = 0,
    this.waitingPerMinLkr = 0,
    this.freeWaitingMins = 3,
    this.midRideWaitingPerMinLkr = 0,
    this.midRideFreeWaitingMins = 0,
    this.taxType = 'fixed',
    this.taxValue = 0.0,
  });

  final int baseLkr;
  final double baseKm;
  final int per500mLkr;
  final int perKmLkr;
  final int minLkr;

  /// Surcharge added per intermediate stop. Falls back to 0 for
  /// `ride_fare_config/rates` docs written before this field existed.
  final int perStopLkr;

  final int waitingPerMinLkr;
  final int freeWaitingMins;
  final int midRideWaitingPerMinLkr;
  final int midRideFreeWaitingMins;
  final String taxType;
  final double taxValue;

  factory RideFareRates.fromMap(Map<String, dynamic>? data) {
    final Map<String, dynamic> m = data ?? <String, dynamic>{};
    final int baseLkr = (m['baseLkr'] as num?)?.toInt() ?? 0;
    final int minLkr = (m['minLkr'] as num?)?.toInt() ?? 0;
    final int perStopLkr = (m['perStopLkr'] as num?)?.toInt() ?? 0;
    final double baseKm = (m['baseKm'] as num?)?.toDouble() ?? 1.0;

    final int? perKmRaw = (m['perKmLkr'] as num?)?.toInt();
    int? per500m = (m['per500mLkr'] as num?)?.toInt();
    if (per500m == null && perKmRaw != null) {
      per500m = (perKmRaw / 2).ceil();
    }
    final int perKmLkr = perKmRaw ?? ((per500m ?? 20) * 2);

    final int waitingPerMinLkr = (m['waitingPerMinLkr'] as num?)?.toInt() ?? 0;
    final int freeWaitingMins = (m['freeWaitingMins'] as num?)?.toInt() ?? 3;
    final int midRideWaitingPerMinLkr =
        (m['midRideWaitingPerMinLkr'] as num?)?.toInt() ?? waitingPerMinLkr;
    final int midRideFreeWaitingMins =
        (m['midRideFreeWaitingMins'] as num?)?.toInt() ?? 0;
    final String taxType =
        ((m['taxType'] as String?)?.toLowerCase().trim() == 'percentage')
            ? 'percentage'
            : 'fixed';
    final double taxValue = (m['taxValue'] as num?)?.toDouble() ?? 0.0;

    return RideFareRates(
      baseLkr: baseLkr,
      baseKm: baseKm,
      per500mLkr: per500m ?? 20,
      perKmLkr: perKmLkr,
      minLkr: minLkr,
      perStopLkr: perStopLkr,
      waitingPerMinLkr: waitingPerMinLkr,
      freeWaitingMins: freeWaitingMins,
      midRideWaitingPerMinLkr: midRideWaitingPerMinLkr,
      midRideFreeWaitingMins: midRideFreeWaitingMins,
      taxType: taxType,
      taxValue: taxValue,
    );
  }

  bool get isValid =>
      baseLkr >= 0 &&
      baseKm >= 0 &&
      per500mLkr >= 0 &&
      perKmLkr >= 0 &&
      minLkr >= 0 &&
      perStopLkr >= 0 &&
      waitingPerMinLkr >= 0 &&
      freeWaitingMins >= 0 &&
      midRideWaitingPerMinLkr >= 0 &&
      midRideFreeWaitingMins >= 0 &&
      taxValue >= 0;
}

class RideFareConfig {
  const RideFareConfig({required this.rates});

  final Map<String, RideFareRates> rates;

  static RideFareConfig get defaults =>
      RideFareConfig(rates: RideDistance.defaultFareTable);

  factory RideFareConfig.fromMap(Map<String, dynamic>? data) {
    if (data == null) {
      return RideFareConfig.defaults;
    }
    final Map<String, RideFareRates> rates = <String, RideFareRates>{};
    for (final String key in <String>['bike', 'wheel', 'car']) {
      final Object? raw = data[key];
      if (raw is Map) {
        final RideFareRates parsed =
            RideFareRates.fromMap(Map<String, dynamic>.from(raw));
        if (parsed.isValid) {
          rates[key] = parsed;
        }
      }
    }
    if (rates.length < 3) {
      return RideFareConfig(
        rates: <String, RideFareRates>{
          ...RideDistance.defaultFareTable,
          ...rates,
        },
      );
    }
    return RideFareConfig(rates: rates);
  }
}
