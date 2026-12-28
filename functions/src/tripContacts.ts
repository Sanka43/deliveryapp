import {FieldValue, getFirestore} from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {
  buildCustomerSnapshot, buildRiderSnapshot, buildTripContacts, contactsActionFor,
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
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    const action = contactsActionFor(before, after);
    if (action === "none") return;

    const db = getFirestore();
    const tripRef = db.collection("trips").doc(event.params.tripId);
    const contactsRef = tripRef.collection("contacts").doc("current");

    if (action === "delete") {
      await contactsRef.delete();
      return;
    }

    const riderId = String(after?.riderId ?? after?.assignedRiderId ?? "").trim();
    await db.runTransaction(async (tx) => {
      const tripSnap = await tx.get(tripRef);
      const trip = tripSnap.data();
      const currentRider = String(trip?.riderId ?? trip?.assignedRiderId ?? "").trim();
      if (!trip || trip.status !== "accepted" || currentRider !== riderId) return;
      const customerId = String(trip.customerId ?? "").trim();
      const riderSnap = await tx.get(db.collection("riders").doc(riderId));
      const customerSnap = customerId ?
        await tx.get(db.collection("customers").doc(customerId)) :
        undefined;
      const rider = riderSnap.data();
      const customer = customerSnap?.data();
      tx.update(tripRef, {
        riderSnapshot: buildRiderSnapshot(rider,
          trip.riderAcceptedAt ?? FieldValue.serverTimestamp()),
        customerSnapshot: buildCustomerSnapshot(customer),
      });
      tx.set(contactsRef, buildTripContacts(trip, rider, customer));
    });
    logger.info("trip contacts written", {tripId: event.params.tripId});
  },
);
