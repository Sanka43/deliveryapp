import {initializeApp} from "firebase-admin/app";

initializeApp();

export {
  validateCoupon,
  onOrderCreatedValidateCoupon,
  requestVendorCoupon,
} from "./coupons";
export {
  onOrderCreatedNotify,
  onOrderStatusUpdatedNotify,
  onVendorApprovalStatusUpdatedNotify,
} from "./orderNotifications";
export {
  onCustomerProfileCreatedGenerateReferralCode,
  redeemReferralCode,
  onOrderDeliveredIssueReferralReward,
} from "./referrals";
export {
  onTripStatusUpdatedNotify,
  onTripCreatedNotifyRiders,
  onOrderReadyDispatchRiders,
} from "./tripNotifications";
export {
  onSupportMessageCreated,
  onVendorSupportMessageCreated,
} from "./supportChat";
export {
  onOrderCreatedVendorStats,
  onOrderUpdatedVendorStats,
} from "./vendorStats";
export {
  onStoreRatingCreated,
  onStoreRatingUpdated,
  onStoreRatingDeleted,
} from "./storeRatings";
export {
  onRiderRatingCreated,
  onRiderRatingUpdated,
  onRiderRatingDeleted,
} from "./riderRatings";
export {paymentWebhook} from "./paymentWebhook";
export {
  placeCashOnDeliveryOrder,
  createPayHereCheckoutForOrder,
  createPayHereCheckoutForExistingOrder,
  lookupVendorOrderCustomer,
  placeVendorManualOrder,
  completeDeliveryOrder,
  markOrderDelivered,
  getVendorOrderRiderContact,
  getCustomerOrderRiderContact,
} from "./placeOrder";
export {
  adminMarkProductCashRemitted,
  adminMarkProductCashSettledToShop,
  riderMarkProductCashRemitted,
} from "./productCash";
export {
  onOrderDeliveredCreditRider,
  onTripCompletedCreditRider,
  requestRiderWithdrawal,
  adminSettleRiderWithdrawal,
} from "./riderEarnings";
export {onOrderRiderFeeLock, onTripRiderFeeLock} from "./riderFee";
export {onTripContactsSync} from "./tripContacts";
export {
  onOrderCompletedCreditVendor,
  requestVendorPayout,
  adminSettleVendorPayout,
} from "./vendorEarnings";
export {
  riderRequestCashSettlement,
  adminConfirmCashSettlement,
  adminRejectCashSettlement,
} from "./riderCash";
export {sweepStaleRiderPresence} from "./riderPresence";
export {sweepRiderDocumentExpiry} from "./riderDocumentExpiry";
export {sweepStalePlacedOrders} from "./orderVendorAcceptReminders";
export {
  cancelOrderByCustomer,
  requestOrderRefund,
  adminApproveOrderRefund,
  adminMarkOrderRefundedManually,
  adminDismissOrderRefundRequest,
} from "./orderRefunds";
export {
  requestShopPasswordResetOtp,
  verifyShopPasswordResetOtp,
  confirmShopPasswordReset,
} from "./shopPasswordReset";
export {requestPhoneOtp, verifyPhoneOtp} from "./phoneOtp";
export {quoteRideFare, quoteRideFares} from "./rideFare";
export {
  confirmCashRide,
  createPayHereCheckout,
  createPayHereCheckoutForTrip,
  completeCashOrRideTrip,
  confirmCashRidePayment,
  setRideWaitingState,
  advanceRideStop,
  sweepStaleSearchingTrips,
  getCustomerTripRiderContact,
  cancelRideTrip,
  sweepUnpaidCompletedTrips,
} from "./rideTrips";
export {
  startRideTrip,
  reportRideUnpaid,
  onTripPaymentSettledFreeRider,
} from "./rideStart";
export {payHereNotify, payHereCheckoutPage, payHereReturnPage} from "./payHere";
export {
  getDrivingRoute,
  geocodePlace,
  reverseGeocodeReadable,
  findNearestPlace,
  placeAutocomplete,
  placeDetails,
} from "./mapsProxy";
export {requestVendorAccountDeletion} from "./vendorAccountDeletion";
export {requestRiderAccountDeletion} from "./riderAccountDeletion";
export {syncVendorOpenHours} from "./vendorOpenHours";
export {blockSyntheticRiderEmailSignup} from "./riderAuthBlocking";
export {
  createJobPost,
  sweepExpiredJobs,
  approveJobPost,
  rejectJobPost,
  onJobStatusUpdatedNotify,
  onJobApplicationCreatedNotify,
  onJobApplicationStatusUpdatedNotify,
} from "./jobs";
export {
  onOrderUpdatedCashFlow,
  onTripUpdatedCashFlow,
  onWithdrawalUpdatedCashFlow,
  onVendorPayoutUpdatedCashFlow,
  onMonthlyInvoiceUpdatedCashFlow,
} from "./platformCashFlow";
export {backfillPlatformCashFlow} from "./platformCashFlowBackfill";
export {
  createRiderPlanCheckout,
  claimRiderFreeTrial,
  onRiderApprovalGrantFreeTrial,
  verifyRiderPlanPurchase,
  buyRiderPlanWithWallet,
  submitRiderPlanBankTransfer,
  adminApproveRiderPlanPurchase,
  adminRejectRiderPlanPurchase,
} from "./riderPlans";
export {
  adminUpdateOrder,
  adminSoftDeleteOrder,
  adminRestoreOrder,
  adminUpdatePlatformFees,
  adminApproveRider,
} from "./adminOrders";
export {
  adminSavePaymentAccount,
  adminDeletePaymentAccount,
  adminSetRidePayHere,
  submitRideQrPayment,
  adminApproveRideQrPayment,
  adminRejectRideQrPayment,
} from "./qrPayments";
export {sendPeakAlerts} from "./peakAlerts";
export {
  getNearbyPeakZones,
  getPeakAlertStats,
  sendManualPeakAlert,
  onRiderOnlinePeakConversion,
} from "./peakAlertsAdmin";
export {getNearbyRiders} from "./nearbyRiders";
export {nearbyDrivers} from "./nearbyDrivers";
