import {FieldValue, getFirestore} from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {
  buildCustomerSnapshot, buildRiderSnapshot, buildTripContacts, contactsActionFor,
  isActiveTrip, keepsSnapshots, tripRiderId,
} from "./tripContactsLogic";

/**
 * Rides are claimed by a client transaction in the rider app
 * (`claimTrip`), and customers/riders can also cancel by direct client
 * writes, so there is no server claim to hook into. This trigger is the
 * server side of the claim: on the move to `accepted` it writes
 * `riderSnapshot`, `customerSnapshot` and `contacts/current` in one
 * transaction (re-checking the trip is still accepted by the same rider);
 * when the trip ends it deletes `contacts/current`. Rules also hide the
 * contacts doc once the trip is no longer active, so a late delete leaks
 * nothing.
 */
export const onTripContactsSync = onDocumentWritten(
  {document: "trips/{tripId}", region: "asia-south1"},
  async (event) => {
    const action = contactsActionFor(event.data?.before.data(), event.data?.after.data());
    if (action === "none") return;

    const db = getFirestore();
    const tripRef = db.collection("trips").doc(event.params.tripId);
    const contactsRef = tripRef.collection("contacts").doc("current");

    await db.runTransaction(async (tx) => {
      const tripSnap = await tx.get(tripRef);
      const trip = tripSnap.data();
      if (!isActiveTrip(trip)) {
        // Ended, reopened or deleted: phones go; snapshots too unless completed.
        tx.delete(contactsRef);
        if (tripSnap.exists && !keepsSnapshots(trip) &&
          (trip?.riderSnapshot || trip?.customerSnapshot)) {
          tx.update(tripRef, {
            riderSnapshot: FieldValue.delete(),
            customerSnapshot: FieldValue.delete(),
          });
        }
        return;
      }
      if (action !== "write") return;
      const riderId = tripRiderId(trip);
      const customerId = String(trip?.customerId ?? "").trim();
      const riderSnap = await tx.get(db.collection("riders").doc(riderId));
      const customerSnap = customerId ?
        await tx.get(db.collection("customers").doc(customerId)) :
        undefined;
      const rider = riderSnap.data();
      const customer = customerSnap?.data();
      tx.update(tripRef, {
        riderSnapshot: buildRiderSnapshot(rider,
          trip?.riderAcceptedAt ?? FieldValue.serverTimestamp()),
        customerSnapshot: buildCustomerSnapshot(customer),
      });
      tx.set(contactsRef, buildTripContacts(trip, rider, customer));
    });
    logger.info("trip contacts synced", {tripId: event.params.tripId, action});
  },
);
