import 'dart:ui';

import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// FCM data payload `type` values for the rider app.
enum RiderPushType {
  newDeliveryRequest,
  orderCancelled,
  deliveryCompleted,
  earnings,
  rideUpdate,
  documentsExpiring,
  documentsExpired,

  /// Wallet/cash-hold pushes: `withdrawal_settled`, `cash_hold_started`,
  /// `cash_settlement_confirmed`, `cash_settlement_rejected`
  /// (functions/src/riderNotify.ts). Title/body always arrive in the payload
  /// from the backend, so the defaults below are only a safety net.
  walletUpdate,

  /// `peak_alert` (functions/src/peakAlerts.ts): high demand nearby while
  /// the rider is offline. Tap opens home so they can go online.
  peakAlert,

  /// `ride_request` (data-only, pushSchema >= 2): a passenger ride offer.
  /// Carries `rideId`, `expiresAt` (epoch ms as a string), `pickupLabel`
  /// and `fareLkr`. Dropped when `expiresAt` is missing or already past.
  newRideRequest,
  unknown,
}

/// Parsed push payload from FCM `data` + notification fields.
class RiderPushMessage {
  const RiderPushMessage({
    required this.type,
    this.orderId,
    this.tripId,
    this.title,
    this.body,
    this.amountLkr,
    this.expiresAtMs,
  });

  final RiderPushType type;
  final String? orderId;
  final String? tripId;
  final String? title;
  final String? body;
  final int? amountLkr;

  /// Offer deadline (epoch ms) for [RiderPushType.newRideRequest].
  final int? expiresAtMs;

  /// True for offers that should ring with the driver's chosen alert sound.
  bool get isOffer =>
      type == RiderPushType.newDeliveryRequest ||
      type == RiderPushType.newRideRequest ||
      type == RiderPushType.peakAlert;

  /// Why this message must not be shown, or null when it is fine to show.
  /// Only ride offers can be stale: one shown after its deadline would ring
  /// for a ride that is already gone.
  String? dropReason({DateTime? now}) {
    if (type != RiderPushType.newRideRequest) {
      return null;
    }
    final int? expires = expiresAtMs;
    if (expires == null) {
      return 'ride_request without a valid expiresAt';
    }
    final int nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (expires <= nowMs) {
      return 'ride_request expired ${nowMs - expires} ms ago';
    }
    return null;
  }

  static RiderPushMessage fromRemoteMessage(
    RemoteMessage message, {
    AppLocalizations? l10n,
  }) {
    final AppLocalizations t = l10n ?? _en;
    final Map<String, dynamic> data = message.data;
    final String rawType =
        (data['type'] as String?)?.trim().toLowerCase() ?? '';
    final RiderPushType type = _parseType(rawType);

    final String? orderId = _readString(data['orderId'] ?? data['order_id']);
    final String? tripId = _readString(
      data['tripId'] ?? data['trip_id'] ?? data['rideId'],
    );
    final int? amount = _readInt(
      data['amountLkr'] ?? data['amount_lkr'] ?? data['fareLkr'],
    );
    final int? expiresAt = int.tryParse(_readString(data['expiresAt']) ?? '');
    final String? pickupLabel = _readString(data['pickupLabel']);

    final RemoteNotification? notification = message.notification;
    final String? title = _readString(data['title']) ?? notification?.title;
    final String? body = _readString(data['body']) ?? notification?.body;

    return RiderPushMessage(
      type: type,
      orderId: orderId,
      tripId: tripId,
      title: title ?? _defaultTitle(t, type),
      body:
          body ??
          _defaultBody(
            t,
            type,
            orderId: orderId,
            amountLkr: amount,
            pickupLabel: pickupLabel,
          ),
      amountLkr: amount,
      expiresAtMs: expiresAt,
    );
  }

  static RiderPushType _parseType(String raw) {
    switch (raw) {
      case 'new_delivery_request':
      case 'delivery_request':
      case 'new_order':
        return RiderPushType.newDeliveryRequest;
      case 'order_cancelled':
      case 'order_canceled':
        return RiderPushType.orderCancelled;
      case 'delivery_completed':
      case 'order_delivered':
        return RiderPushType.deliveryCompleted;
      case 'earnings':
      case 'earning':
        return RiderPushType.earnings;
      case 'ride_update':
      case 'trip_update':
        return RiderPushType.rideUpdate;
      case 'documents_expiring':
        return RiderPushType.documentsExpiring;
      case 'documents_expired':
        return RiderPushType.documentsExpired;
      case 'withdrawal_settled':
      case 'cash_hold_started':
      case 'cash_settlement_confirmed':
      case 'cash_settlement_rejected':
        return RiderPushType.walletUpdate;
      case 'peak_alert':
        return RiderPushType.peakAlert;
      case 'ride_request':
        return RiderPushType.newRideRequest;
      default:
        return RiderPushType.unknown;
    }
  }

  static String? _readString(dynamic value) {
    if (value == null) {
      return null;
    }
    final String s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  static int? _readInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    return int.tryParse(value?.toString() ?? '');
  }

  static final AppLocalizations _en = lookupAppLocalizations(
    const Locale('en'),
  );

  static String _defaultTitle(AppLocalizations t, RiderPushType type) {
    return switch (type) {
      RiderPushType.newDeliveryRequest => t.pushTitleNewDelivery,
      RiderPushType.orderCancelled => t.pushTitleOrderCancelled,
      RiderPushType.deliveryCompleted => t.pushTitleDeliveryCompleted,
      RiderPushType.earnings => t.pushTitleEarnings,
      RiderPushType.rideUpdate => t.pushTitleRideUpdate,
      RiderPushType.documentsExpiring => t.pushTitleDocExpiring,
      RiderPushType.documentsExpired => t.pushTitleDocExpired,
      RiderPushType.walletUpdate => t.pushTitleWallet,
      RiderPushType.peakAlert => t.pushTitlePeak,
      RiderPushType.newRideRequest => t.pushTitleNewRide,
      RiderPushType.unknown => 'Brum Driver',
    };
  }

  static String _defaultBody(
    AppLocalizations t,
    RiderPushType type, {
    String? orderId,
    int? amountLkr,
    String? pickupLabel,
  }) {
    return switch (type) {
      RiderPushType.newDeliveryRequest => t.pushBodyNewDelivery,
      RiderPushType.orderCancelled =>
        orderId != null
            ? t.pushBodyOrderCancelledId(orderId)
            : t.pushBodyOrderCancelled,
      RiderPushType.deliveryCompleted => t.pushBodyDeliveryCompleted,
      RiderPushType.earnings =>
        amountLkr != null && amountLkr > 0
            ? t.pushBodyEarned(LkrFormat.money(amountLkr))
            : t.pushBodyEarningsCheck,
      RiderPushType.rideUpdate => t.pushBodyRideUpdate,
      RiderPushType.documentsExpiring => t.pushBodyDocExpiring,
      RiderPushType.documentsExpired => t.pushBodyDocExpired,
      RiderPushType.walletUpdate => t.pushBodyWallet,
      RiderPushType.peakAlert => t.pushBodyPeak,
      RiderPushType.newRideRequest => <String>[
        if (pickupLabel != null) t.pushPickupLine(pickupLabel),
        if (amountLkr != null && amountLkr > 0) LkrFormat.money(amountLkr),
      ].join(' · ').ifEmpty(t.pushBodyNewRide),
      RiderPushType.unknown => t.pushBodyUnknown,
    };
  }

  String get payloadForTap =>
      <String, String>{
            'type': type.name,
            if (orderId case final String id) 'orderId': id,
            if (tripId case final String id) 'tripId': id,
          }.entries
          .map((MapEntry<String, String> e) => '${e.key}=${e.value}')
          .join('&');

  /// Parses tap payload from local notifications.
  factory RiderPushMessage.fromTapPayload(
    String? payload, {
    AppLocalizations? l10n,
  }) {
    final AppLocalizations t = l10n ?? _en;
    if (payload == null || payload.trim().isEmpty) {
      return const RiderPushMessage(type: RiderPushType.unknown);
    }
    final Map<String, String> map = <String, String>{};
    for (final String part in payload.split('&')) {
      final int eq = part.indexOf('=');
      if (eq > 0) {
        map[part.substring(0, eq)] = Uri.decodeComponent(
          part.substring(eq + 1),
        );
      }
    }
    final RiderPushType type = switch (map['type']) {
      'newDeliveryRequest' => RiderPushType.newDeliveryRequest,
      'orderCancelled' => RiderPushType.orderCancelled,
      'deliveryCompleted' => RiderPushType.deliveryCompleted,
      'earnings' => RiderPushType.earnings,
      'rideUpdate' => RiderPushType.rideUpdate,
      'documentsExpiring' => RiderPushType.documentsExpiring,
      'documentsExpired' => RiderPushType.documentsExpired,
      'walletUpdate' => RiderPushType.walletUpdate,
      'peakAlert' => RiderPushType.peakAlert,
      'newRideRequest' => RiderPushType.newRideRequest,
      _ => RiderPushType.unknown,
    };
    return RiderPushMessage(
      type: type,
      orderId: map['orderId'],
      tripId: map['tripId'],
      title: _defaultTitle(t, type),
      body: _defaultBody(t, type, orderId: map['orderId']),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
