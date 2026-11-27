import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:mnd_delivery_app/core/utils/profile_validation.dart';

class CustomerProfile extends Equatable {
  const CustomerProfile({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.photoUrl,
    this.bio,
    this.referralCode,
    this.referredBy,
    this.employerBusinessName,
    this.employerLogoUrl,
    this.employerPhone,
    this.employerWhatsapp,
    this.employerLocation,
  });

  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? photoUrl;
  final String? bio;

  /// This customer's own code to share with friends. Server-generated —
  /// see onCustomerProfileCreatedGenerateReferralCode in functions/src/referrals.ts.
  final String? referralCode;

  /// Set once, when this customer redeems someone else's referral code.
  final String? referredBy;

  /// Employer / Business Profile fields for job postings
  final String? employerBusinessName;
  final String? employerLogoUrl;
  final String? employerPhone;
  final String? employerWhatsapp;
  final String? employerLocation;

  /// Prefers Firestore [customers] fields when set, otherwise Firebase Auth.
  factory CustomerProfile.merge(
    firebase_auth.User authUser,
    Map<String, dynamic>? doc,
  ) {
    String? trim(String? s) {
      if (s == null) {
        return null;
      }
      final String t = s.trim();
      return t.isEmpty ? null : t;
    }

    final String? docName = trim(doc?['displayName'] as String?);
    final String? docPhone = trim(doc?['phoneNumber'] as String?);
    final String? docEmail = trim(doc?['email'] as String?);
    final String? docPhoto = trim(doc?['photoUrl'] as String?);
    final String? docBio = trim(doc?['bio'] as String?);
    final String? referralCode = trim(doc?['referralCode'] as String?);
    final String? referredBy = trim(doc?['referredBy'] as String?);

    final String? employerBusinessName = trim(doc?['employerBusinessName'] as String?);
    final String? employerLogoUrl = trim(doc?['employerLogoUrl'] as String?);
    final String? employerPhone = trim(doc?['employerPhone'] as String?);
    final String? employerWhatsapp = trim(doc?['employerWhatsapp'] as String?);
    final String? employerLocation = trim(doc?['employerLocation'] as String?);

    final String name =
        docName ?? trim(authUser.displayName) ?? 'Customer';
    final String phone =
        docPhone ?? trim(authUser.phoneNumber) ?? '';
    final String? email = docEmail ?? trim(authUser.email);
    final String? photoUrl = docPhoto ?? trim(authUser.photoURL);

    return CustomerProfile(
      id: authUser.uid,
      name: name,
      phone: phone,
      email: email,
      photoUrl: photoUrl,
      bio: docBio,
      referralCode: referralCode,
      referredBy: referredBy,
      employerBusinessName: employerBusinessName,
      employerLogoUrl: employerLogoUrl,
      employerPhone: employerPhone,
      employerWhatsapp: employerWhatsapp,
      employerLocation: employerLocation,
    );
  }

  /// False until the customer has entered a real name (merge falls back to
  /// 'Customer'). Gates the post-login complete-profile step.
  bool get hasRealName {
    final ProfileNameError? error = validateProfileName(name);
    return error == null || error == ProfileNameError.tooLong;
  }

  /// True when name and phone are set for job applications and orders.
  bool get isProfileComplete {
    final String n = name.trim();
    final bool nameOk =
        n.isNotEmpty && n.toLowerCase() != 'customer' && n.length >= 2;
    final bool phoneOk = phone.replaceAll(RegExp(r'\D'), '').length >= 8;
    return nameOk && phoneOk;
  }

  /// 0–100 for profile setup progress (email optional).
  int get profileCompletionPercent {
    int score = 0;
    if (name.trim().isNotEmpty && name.trim().toLowerCase() != 'customer') {
      score += 40;
    }
    if (phone.replaceAll(RegExp(r'\D'), '').length >= 8) {
      score += 40;
    }
    if (email != null && email!.trim().isNotEmpty) {
      score += 20;
    }
    return score;
  }

  List<String> get missingProfileFields {
    final List<String> missing = <String>[];
    if (name.trim().isEmpty || name.trim().toLowerCase() == 'customer') {
      missing.add('Full name');
    }
    if (phone.replaceAll(RegExp(r'\D'), '').length < 8) {
      missing.add('Phone number');
    }
    if (email == null || email!.trim().isEmpty) {
      missing.add('Email (recommended)');
    }
    return missing;
  }

  String get initials {
    final List<String> parts =
        name.trim().split(RegExp(r'\s+')).where((String s) => s.isNotEmpty).toList();
    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first.length >= 2
          ? parts.first.substring(0, 2).toUpperCase()
          : parts.first.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        phone,
        email,
        photoUrl,
        bio,
        referralCode,
        referredBy,
        employerBusinessName,
        employerLogoUrl,
        employerPhone,
        employerWhatsapp,
        employerLocation,
      ];
}
