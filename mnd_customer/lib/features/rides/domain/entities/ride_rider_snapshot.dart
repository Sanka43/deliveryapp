import 'package:cloud_firestore/cloud_firestore.dart';

/// Driver details copied onto the trip when a rider accepts it
/// (`trips/{id}.riderSnapshot`). Null on trips that predate it.
class RideRiderSnapshot {
  const RideRiderSnapshot({
    required this.name,
    this.photoUrl,
    this.vehicleNumber = '',
    this.vehicleType = '',
    this.rating,
    this.acceptedAt,
  });

  final String name;
  final String? photoUrl;
  final String vehicleNumber;
  final String vehicleType;
  final double? rating;
  final DateTime? acceptedAt;

  /// Up to two initials for the avatar fallback.
  String get initials {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return '?';
    }
    final String first = parts.first.substring(0, 1);
    final String second = parts.length > 1 ? parts[1].substring(0, 1) : '';
    return (first + second).toUpperCase();
  }

  static RideRiderSnapshot? fromValue(dynamic value) {
    if (value is! Map) {
      return null;
    }
    final Map<dynamic, dynamic> m = value;
    final String name = (m['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) {
      return null;
    }
    final String photo = (m['photoUrl'] as String?)?.trim() ?? '';
    final dynamic accepted = m['acceptedAt'];
    return RideRiderSnapshot(
      name: name,
      photoUrl: photo.isEmpty ? null : photo,
      vehicleNumber: (m['vehicleNumber'] as String?)?.trim() ?? '',
      vehicleType: (m['vehicleType'] as String?)?.trim() ?? '',
      rating: (m['rating'] as num?)?.toDouble(),
      acceptedAt: accepted is Timestamp ? accepted.toDate() : null,
    );
  }
}
