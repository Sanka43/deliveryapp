import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mnd_delivery_app/features/jobs/domain/job_constants.dart';

class JobListing {
  const JobListing({
    required this.id,
    required this.title,
    required this.category,
    required this.type,
    required this.salary,
    required this.location,
    required this.description,
    required this.companyName,
    required this.contactPhone,
    required this.userId,
    required this.status,
    required this.createdAt,
    this.whatsapp,
    this.responsibilities = '',
    this.schedule = '',
    this.skills = const <String>[],
    this.deadline,
    this.applyDeadline,
    this.startDate,
    this.endDate,
    this.posterType = 'user',
    this.expiresAt,
    this.verified = false,
    this.urgent = false,
    this.remote = false,
    this.city = '',
    this.imageUrl,
    this.logoUrl,
    this.viewCount = 0,
    this.reportedCount = 0,
    this.latitude,
    this.longitude,
    this.availableLaborCount = JobConstants.defaultLaborCount,
  });

  final String id;
  final String title;
  final String category;
  final String type;
  final String salary;
  final String location;
  final String description;
  final String companyName;
  final String contactPhone;
  final String? whatsapp;
  final String responsibilities;
  final String schedule;
  final List<String> skills;
  final DateTime? deadline;
  final DateTime? applyDeadline;
  final DateTime? startDate;
  final DateTime? endDate;
  final String posterType;
  final DateTime? expiresAt;
  final String userId;
  final String status;
  final bool verified;
  final bool urgent;
  final bool remote;
  final String city;
  final String? imageUrl;
  final String? logoUrl;
  final int viewCount;
  final int reportedCount;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  /// Workers needed for this post (0 = filled).
  final int availableLaborCount;

  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
  bool get isFilled => availableLaborCount <= 0;

  DateTime? get effectiveDeadline => applyDeadline ?? deadline;

  String get laborCountLabel => isFilled
      ? 'Positions filled'
      : '$availableLaborCount worker${availableLaborCount == 1 ? '' : 's'} needed';

  bool hasBookingSlotsOpen(int bookedCount) =>
      bookedCount < availableLaborCount;

  String bookingSlotsLabel(int bookedCount) =>
      '$bookedCount / $availableLaborCount selected';

  static int parseLaborCount(dynamic raw) {
    if (raw == null) {
      return JobConstants.defaultLaborCount;
    }
    final int n = (raw as num).toInt();
    if (n < 0) {
      return 0;
    }
    if (n > JobConstants.maxLaborCount) {
      return JobConstants.maxLaborCount;
    }
    return n;
  }

  bool get isExpired {
    if (status == 'expired') {
      return true;
    }
    final DateTime? exp = expiresAt;
    if (exp == null) {
      return false;
    }
    return DateTime.now().isAfter(exp);
  }

  String get postedAgo => _formatTimeAgo(createdAt);

  static String _formatTimeAgo(DateTime dt) {
    final Duration diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) {
      return 'Just now';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    }
    return '${(diff.inDays / 7).floor()}w ago';
  }

  factory JobListing.fromFirestore(String id, Map<String, dynamic> data) {
    final DateTime? parsedApplyDeadline =
        _toDateTime(data['applyDeadline']) ?? _toDateTime(data['deadline']);

    return JobListing(
      id: id,
      title: (data['title'] as String?)?.trim() ?? '',
      category: (data['category'] as String?)?.trim() ?? '',
      type: (data['type'] as String?)?.trim() ?? '',
      salary: (data['salary'] as String?)?.trim() ?? '',
      location: (data['location'] as String?)?.trim() ?? '',
      description: (data['description'] as String?)?.trim() ?? '',
      companyName: (data['companyName'] as String?)?.trim() ?? 'Employer',
      contactPhone: (data['contactPhone'] as String?)?.trim() ?? '',
      whatsapp: (data['whatsapp'] as String?)?.trim(),
      responsibilities: (data['responsibilities'] as String?)?.trim() ?? '',
      schedule: (data['schedule'] as String?)?.trim() ?? '',
      skills: _parseSkills(data['skills']),
      deadline: parsedApplyDeadline,
      applyDeadline: parsedApplyDeadline,
      startDate: _toDateTime(data['startDate']),
      endDate: _toDateTime(data['endDate']),
      posterType: (data['posterType'] as String?)?.trim() ?? 'user',
      expiresAt: _toDateTime(data['expiresAt']),
      userId: (data['userId'] as String?)?.trim() ?? '',
      status: (data['status'] as String?)?.trim() ?? 'pending',
      verified: data['verified'] == true,
      urgent: data['urgent'] == true,
      remote: data['remote'] == true,
      city: (data['city'] as String?)?.trim() ?? '',
      imageUrl: (data['imageUrl'] as String?)?.trim(),
      logoUrl: (data['logoUrl'] as String?)?.trim(),
      viewCount: (data['viewCount'] as num?)?.toInt() ?? 0,
      reportedCount: (data['reportedCount'] as num?)?.toInt() ?? 0,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      createdAt: _toDateTime(data['createdAt']) ?? DateTime.now(),
      availableLaborCount: parseLaborCount(data['availableLaborCount']),
    );
  }

  static List<String> _parseSkills(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<String>()
          .map((String s) => s.trim())
          .where((String s) => s.isNotEmpty)
          .toList();
    }
    return const <String>[];
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }

  JobListing copyWith({
    String? id,
    String? title,
    String? category,
    String? type,
    String? salary,
    String? location,
    String? description,
    String? companyName,
    String? contactPhone,
    String? whatsapp,
    String? responsibilities,
    String? schedule,
    List<String>? skills,
    DateTime? deadline,
    DateTime? applyDeadline,
    DateTime? startDate,
    DateTime? endDate,
    String? posterType,
    DateTime? expiresAt,
    String? userId,
    String? status,
    bool? verified,
    bool? urgent,
    bool? remote,
    String? city,
    String? imageUrl,
    String? logoUrl,
    int? viewCount,
    int? reportedCount,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    int? availableLaborCount,
  }) {
    return JobListing(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      type: type ?? this.type,
      salary: salary ?? this.salary,
      location: location ?? this.location,
      description: description ?? this.description,
      companyName: companyName ?? this.companyName,
      contactPhone: contactPhone ?? this.contactPhone,
      whatsapp: whatsapp ?? this.whatsapp,
      responsibilities: responsibilities ?? this.responsibilities,
      schedule: schedule ?? this.schedule,
      skills: skills ?? this.skills,
      deadline: deadline ?? this.deadline,
      applyDeadline: applyDeadline ?? this.applyDeadline,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      posterType: posterType ?? this.posterType,
      expiresAt: expiresAt ?? this.expiresAt,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      verified: verified ?? this.verified,
      urgent: urgent ?? this.urgent,
      remote: remote ?? this.remote,
      city: city ?? this.city,
      imageUrl: imageUrl ?? this.imageUrl,
      logoUrl: logoUrl ?? this.logoUrl,
      viewCount: viewCount ?? this.viewCount,
      reportedCount: reportedCount ?? this.reportedCount,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      availableLaborCount: availableLaborCount ?? this.availableLaborCount,
    );
  }

  Map<String, dynamic> toCreateMap({
    required String userId,
    required String status,
    required DateTime createdAt,
    required DateTime expiresAt,
  }) {
    return <String, dynamic>{
      'title': title,
      'category': category,
      'type': type,
      'salary': salary,
      'location': location,
      'description': description,
      'companyName': companyName,
      'contactPhone': contactPhone,
      if (whatsapp != null && whatsapp!.isNotEmpty) 'whatsapp': whatsapp,
      'responsibilities': responsibilities,
      'schedule': schedule,
      'skills': skills,
      if (applyDeadline != null)
        'applyDeadline': Timestamp.fromDate(applyDeadline!),
      if (deadline != null) 'deadline': Timestamp.fromDate(deadline!),
      if (startDate != null) 'startDate': Timestamp.fromDate(startDate!),
      if (endDate != null) 'endDate': Timestamp.fromDate(endDate!),
      'posterType': posterType,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'userId': userId,
      'status': status,
      'verified': verified,
      'urgent': urgent,
      'remote': remote,
      'city': city,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (logoUrl != null) 'logoUrl': logoUrl,
      'viewCount': 0,
      'reportedCount': 0,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'createdAt': Timestamp.fromDate(createdAt),
      'availableLaborCount': availableLaborCount,
    };
  }
}
