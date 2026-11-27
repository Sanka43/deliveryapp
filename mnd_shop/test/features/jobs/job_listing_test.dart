import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_shop/features/jobs/domain/job_listing.dart';

void main() {
  group('Vendor JobListing', () {
    test('parses simplified fields correctly from Firestore map', () {
      final DateTime now = DateTime.now();
      final Map<String, dynamic> data = <String, dynamic>{
        'title': 'Shop Assistant',
        'type': 'Full Time',
        'category': 'Shop Staff',
        'description': 'Stock shelves and assist customers in shop.',
        'companyName': 'City Mart',
        'contactPhone': '0771234567',
        'whatsapp': '0771234567',
        'availableLaborCount': 2,
        'status': 'pending',
        'startDate': Timestamp.fromDate(now.add(const Duration(days: 1))),
        'endDate': Timestamp.fromDate(now.add(const Duration(days: 60))),
        'applyDeadline': Timestamp.fromDate(now.add(const Duration(days: 7))),
        'posterType': 'shop',
        'createdAt': Timestamp.fromDate(now),
      };

      final JobListing job = JobListing.fromFirestore('shop_job_1', data);

      expect(job.id, 'shop_job_1');
      expect(job.title, 'Shop Assistant');
      expect(job.availableLaborCount, 2);
      expect(job.isFilled, isFalse);
      expect(job.laborCountLabel, '2 workers needed');
      expect(job.isPending, isTrue);
      expect(job.posterType, 'shop');
    });

    test('marks job as filled when labor count is 0', () {
      final JobListing job = JobListing(
        id: 'shop_job_2',
        title: 'Cleaner',
        category: 'Shop Staff',
        type: 'Part Time',
        salary: '25000',
        location: 'Kurunegala',
        description: 'Clean shop premises daily',
        companyName: 'City Mart',
        contactPhone: '0771234567',
        userId: 'vendor_uid_1',
        status: 'active',
        availableLaborCount: 0,
        createdAt: DateTime.now(),
      );

      expect(job.isFilled, isTrue);
      expect(job.laborCountLabel, 'Positions filled');
    });
  });
}
