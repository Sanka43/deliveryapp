const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

/// Standard geohash (same output as geofire-common `geohashForLocation`).
String encodeGeohash(double lat, double lng, {int precision = 9}) {
  double latMin = -90, latMax = 90, lngMin = -180, lngMax = 180;
  final StringBuffer out = StringBuffer();
  bool evenBit = true;
  int bit = 0, ch = 0;
  while (out.length < precision) {
    if (evenBit) {
      final double mid = (lngMin + lngMax) / 2;
      if (lng >= mid) {
        ch = ch * 2 + 1;
        lngMin = mid;
      } else {
        ch = ch * 2;
        lngMax = mid;
      }
    } else {
      final double mid = (latMin + latMax) / 2;
      if (lat >= mid) {
        ch = ch * 2 + 1;
        latMin = mid;
      } else {
        ch = ch * 2;
        latMax = mid;
      }
    }
    evenBit = !evenBit;
    if (++bit == 5) {
      out.write(_base32[ch]);
      bit = 0;
      ch = 0;
    }
  }
  return out.toString();
}
