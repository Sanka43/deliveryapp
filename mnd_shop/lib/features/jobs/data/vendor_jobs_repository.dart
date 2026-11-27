import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_shop/app/providers/firebase_providers.dart';
import 'package:mnd_shop/core/constants/firebase_collections.dart';
import 'package:mnd_shop/features/jobs/domain/job_application.dart';
import 'package:mnd_shop/features/jobs/domain/job_constants.dart';
import 'package:mnd_shop/features/jobs/domain/job_listing.dart';

final Provider<VendorJobsRepository> vendorJobsRepositoryProvider =
    Provider<VendorJobsRepository>((Ref ref) {
  return VendorJobsRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
  );
});

class VendorJobsRepository {
  VendorJobsRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    FirebaseStorage? storage,
    FirebaseFunctions? functions,
  })  : _firestore = firestore,
        _auth = auth,
        _storage = storage ?? FirebaseStorage.instance,
        _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'asia-south1');

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _jobs =>
      _firestore.collection(FirebaseCollections.jobs);

  CollectionReference<Map<String, dynamic>> get _applications =>
      _firestore.collection(FirebaseCollections.jobApplications);

  String? get _uid => _auth.currentUser?.uid;

  /// Jobs posted by the signed-in vendor (any status).
  Stream<List<JobListing>> watchMyPostedJobs({int limit = 50}) {
    final String? uid = _uid;
    if (uid == null) {
      return Stream<List<JobListing>>.value(const <JobListing>[]);
    }
    return _jobs
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<JobListing> list = snap.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                JobListing.fromFirestore(d.id, d.data()),
          )
          .toList();
      list.sort(
        (JobListing a, JobListing b) => b.createdAt.compareTo(a.createdAt),
      );
      return list.take(limit).toList();
    });
  }

  Stream<JobListing?> watchJob(String jobId) {
    return _jobs.doc(jobId).snapshots().map(
      (DocumentSnapshot<Map<String, dynamic>> snap) {
        if (!snap.exists || snap.data() == null) {
          return null;
        }
        return JobListing.fromFirestore(snap.id, snap.data()!);
      },
    );
  }

  Stream<List<JobApplication>> watchApplicationsForJob(String jobId) {
    return _applications
        .where('jobId', isEqualTo: jobId)
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .map(_mapApplications);
  }

  Stream<int> watchApplicationCountForJob(String jobId) {
    return watchApplicationsForJob(jobId).map((List<JobApplication> list) {
      return list
          .where((JobApplication a) => a.status != JobApplicationStatus.rejected)
          .length;
    });
  }

  Stream<int> watchBookedCountForJob(String jobId) {
    return watchApplicationsForJob(jobId).map(
      (List<JobApplication> list) =>
          list.where((JobApplication a) => a.isBooked).length,
    );
  }

  Future<int> countBookedForJob(String jobId) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _applications
        .where('jobId', isEqualTo: jobId)
        .where('status', isEqualTo: JobApplicationStatus.booked)
        .get();
    return snap.docs.length;
  }

  Future<String> submitJob({
    required JobListing draft,
    File? imageFile,
    File? logoFile,
  }) async {
    final String? uid = _uid;
    if (uid == null) {
      throw StateError('Sign in to post a job.');
    }

    final String jobId;
    try {
      final HttpsCallableResult<dynamic> result = await _functions
          .httpsCallable('createJobPost')
          .call(<String, dynamic>{
        'title': draft.title,
        'category': draft.category.isNotEmpty ? draft.category : draft.type,
        'type': draft.type,
        if (draft.salary.isNotEmpty) 'salary': draft.salary,
        if (draft.location.isNotEmpty) 'location': draft.location,
        'description': draft.description,
        if (draft.companyName.isNotEmpty) 'companyName': draft.companyName,
        if (draft.contactPhone.isNotEmpty) 'contactPhone': draft.contactPhone,
        if (draft.whatsapp != null && draft.whatsapp!.isNotEmpty)
          'whatsapp': draft.whatsapp,
        if (draft.responsibilities.isNotEmpty)
          'responsibilities': draft.responsibilities,
        if (draft.schedule.isNotEmpty) 'schedule': draft.schedule,
        if (draft.skills.isNotEmpty) 'skills': draft.skills,
        if (draft.effectiveDeadline != null)
          'applyDeadline': draft.effectiveDeadline!.millisecondsSinceEpoch,
        if (draft.startDate != null)
          'startDate': draft.startDate!.millisecondsSinceEpoch,
        if (draft.endDate != null)
          'endDate': draft.endDate!.millisecondsSinceEpoch,
        'posterType': 'shop',
        'urgent': draft.urgent,
        'remote': draft.remote,
        if (draft.city.isNotEmpty) 'city': draft.city,
        'availableLaborCount': draft.availableLaborCount,
      });

      final Map<dynamic, dynamic> data =
          result.data as Map<dynamic, dynamic>;
      jobId = (data['jobId'] as String?)?.trim() ?? '';
      if (jobId.isEmpty) {
        throw StateError('Could not post job. Try again.');
      }
    } on FirebaseFunctionsException catch (e) {
      throw StateError(
        (e.message?.trim().isNotEmpty ?? false)
            ? e.message!.trim()
            : 'Could not post job. Try again.',
      );
    }

    final DocumentReference<Map<String, dynamic>> ref = _jobs.doc(jobId);
    String? imageUrl;
    String? logoUrl;
    try {
      if (imageFile != null) {
        imageUrl = await _uploadJobAsset(jobId, imageFile, 'banner');
      }
      if (logoFile != null) {
        logoUrl = await _uploadJobAsset(jobId, logoFile, 'logo');
      }
      if (imageUrl != null || logoUrl != null) {
        await ref.update(<String, dynamic>{
          'imageUrl': ?imageUrl,
          'logoUrl': ?logoUrl,
        });
      }
    } on FirebaseException {
      // Listing saved; images optional.
    }

    return jobId;
  }

  Future<void> updateLaborCount({
    required String jobId,
    required int newCount,
  }) async {
    final int clamped = newCount.clamp(0, JobConstants.maxLaborCount);
    await _jobs.doc(jobId).update(<String, dynamic>{
      'availableLaborCount': clamped,
    });
  }

  Future<void> deletePendingJob(String jobId) async {
    final String? uid = _uid;
    if (uid == null) {
      throw StateError('Sign in required.');
    }
    final DocumentSnapshot<Map<String, dynamic>> snap =
        await _jobs.doc(jobId).get();
    if (!snap.exists || snap.data() == null) {
      throw StateError('Job not found.');
    }
    final JobListing job = JobListing.fromFirestore(snap.id, snap.data()!);
    if (job.userId != uid) {
      throw StateError('You can only delete your own job posts.');
    }
    if (job.status != JobConstants.statusPending) {
      throw StateError('Only pending jobs can be deleted.');
    }
    await _jobs.doc(jobId).delete();
  }

  Future<String> _uploadJobAsset(String jobId, File file, String kind) async {
    final Reference ref = _storage.ref().child('jobs/$jobId/$kind.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Future<void> updateApplicationStatus({
    required String applicationId,
    required String status,
  }) async {
    await _applications.doc(applicationId).update(<String, dynamic>{
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      if (status == JobApplicationStatus.booked)
        'bookedAt': FieldValue.serverTimestamp(),
    });
  }

  List<JobApplication> _mapApplications(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    return snap.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
              JobApplication.fromFirestore(d.id, d.data()),
        )
        .toList();
  }
}
