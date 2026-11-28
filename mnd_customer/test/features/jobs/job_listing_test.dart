import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';

void main() {
  group('JobListing', () {
    test('parses simplified fields correctly from Firestore map', () {
      final DateTime now = DateTime.now();
      final Map<String, dynamic> data = <String, dynamic>{
        'title': 'Senior Delivery Rider',
        'type': 'Full Time',
        'category': 'Full Time',
        'description': 'Deliver orders around Colombo safely and on time.',
        'companyName': 'BRUM Logistics',
        'contactPhone': '0771234567',
        'whatsapp': '0771234567',
        'availableLaborCount': 3,
        'status': 'pending',
        'startDate': Timestamp.fromDate(now.add(const Duration(days: 2))),
        'endDate': Timestamp.fromDate(now.add(const Duration(days: 30))),
        'applyDeadline': Timestamp.fromDate(now.add(const Duration(days: 5))),
        'posterType': 'user',
        'createdAt': Timestamp.fromDate(now),
      };

      final JobListing job = JobListing.fromFirestore('job_123', data);

      expect(job.id, 'job_123');
      expect(job.title, 'Senior Delivery Rider');
      expect(job.type, 'Full Time');
      expect(job.availableLaborCount, 3);
      expect(job.isFilled, isFalse);
      expect(job.laborCountLabel, '3 workers needed');
      expect(job.isPending, isTrue);
      expect(job.isActive, isFalse);
      expect(job.posterType, 'user');
      expect(job.startDate, isNotNull);
      expect(job.effectiveDeadline, isNotNull);
    });

    test('marks job as filled when availableLaborCount is 0', () {
      final JobListing job = JobListing(
        id: 'job_456',
        title: 'Cook',
        category: 'Kitchen',
        type: 'Full Time',
        salary: '50000',
        location: 'Kandy',
        description: 'Prepare fast food dishes',
        companyName: 'Tasty Bites',
        contactPhone: '0712345678',
        userId: 'user_1',
        status: 'active',
        availableLaborCount: 0,
        createdAt: DateTime.now(),
      );

      expect(job.isFilled, isTrue);
      expect(job.laborCountLabel, 'Positions filled');
    });

    test('copyWith updates availableLaborCount accurately', () {
      final JobListing initial = JobListing(
        id: 'job_789',
        title: 'Cashier',
        category: 'Shop Staff',
        type: 'Part Time',
        salary: 'Negotiable',
        location: 'Galle',
        description: 'Cashier for grocery shop',
        companyName: 'Super Store',
        contactPhone: '0779876543',
        userId: 'user_2',
        status: 'active',
        availableLaborCount: 2,
        createdAt: DateTime.now(),
      );

      final JobListing decremented = initial.copyWith(availableLaborCount: 1);
      expect(decremented.availableLaborCount, 1);
      expect(decremented.isFilled, isFalse);
      expect(decremented.laborCountLabel, '1 worker needed');

      final JobListing filled = decremented.copyWith(availableLaborCount: 0);
      expect(filled.availableLaborCount, 0);
      expect(filled.isFilled, isTrue);
      expect(filled.laborCountLabel, 'Positions filled');
    });
  });
}
