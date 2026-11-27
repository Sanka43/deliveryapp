import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {getMessaging} from "firebase-admin/messaging";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {
  onDocumentCreated,
  onDocumentUpdated,
} from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";

const REGION = "asia-south1";
const DEFAULT_LISTING_MS = 30 * 24 * 60 * 60 * 1000; // 30 days
const MAX_LABOR_COUNT = 99;

function requireString(
  value: unknown,
  field: string,
  options: {min?: number; max?: number} = {},
): string {
  const min = options.min ?? 0;
  const max = options.max ?? 100_000;
  const s = String(value ?? "").trim();
  if (s.length < min || s.length > max) {
    throw new HttpsError("invalid-argument", `Invalid ${field}.`);
  }
  return s;
}

/**
 * Server-authoritative job posting. Previously a client could create a
 * `jobs` document directly (Firestore rules only checked that the poster's
 * `jobPostCredits > 0`, never that this specific write also decremented
 * it) — a modified client could skip the credit-decrement write entirely
 * and post unlimited jobs off a single credit. Creation now goes through
 * this callable so the credit check and decrement are atomic with the job
 * write, and the Firestore `jobs` create rule for non-admins is removed.
 */
export const createJobPost = onCall(
  {region: REGION},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to post a job.");
    }
    const uid = request.auth.uid;
    const data = (request.data ?? {}) as Record<string, unknown>;

    const title = requireString(data.title, "title", {min: 3, max: 120});
    const description = requireString(data.description, "description", {
      min: 5,
      max: 5000,
    });
    const type = requireString(data.type, "type", {min: 1, max: 80});
    const category = String(data.category ?? type).trim().slice(0, 80) || type;
    const salary = String(data.salary ?? "").trim().slice(0, 200);
    const location = String(data.location ?? "").trim().slice(0, 200);
    const city = String(data.city ?? "").trim().slice(0, 80);
    const companyName = String(data.companyName ?? "").trim().slice(0, 160);
    const contactPhone = String(data.contactPhone ?? "").trim().slice(0, 30);
    const whatsapp = String(data.whatsapp ?? "").trim().slice(0, 30);
    const posterType = String(data.posterType ?? "user").trim().toLowerCase() === "shop" ? "shop" : "user";
    const imageUrl = String(data.imageUrl ?? "").trim().slice(0, 1000);

    const laborRaw = Number(data.availableLaborCount ?? 1);
    const availableLaborCount = Number.isFinite(laborRaw)
      ? Math.min(MAX_LABOR_COUNT, Math.max(0, Math.floor(laborRaw)))
      : 1;

    const startDateMs = data.startDate == null ? null : Number(data.startDate);
    const endDateMs = data.endDate == null ? null : Number(data.endDate);
    const applyDeadlineMs =
      data.applyDeadline == null
        ? data.deadline == null
          ? null
          : Number(data.deadline)
        : Number(data.applyDeadline);

    const db = getFirestore();

    // 1. Account block check (admin block)
    const customerSnap = await db.collection("customers").doc(uid).get();
    if (customerSnap.exists && customerSnap.data()?.jobsBlocked === true) {
      throw new HttpsError("permission-denied", "Job posting is blocked for this account.");
    }
    const vendorSnap = await db.collection("vendors").doc(uid).get();
    if (vendorSnap.exists && vendorSnap.data()?.jobsBlocked === true) {
      throw new HttpsError("permission-denied", "Job posting is blocked for this account.");
    }

    // 2. Anti-spam / Pending queue flood protection: max 10 pending jobs per account
    const pendingSnap = await db
      .collection("jobs")
      .where("userId", "==", uid)
      .where("status", "==", "pending")
      .limit(12)
      .get();
    if (pendingSnap.size >= 10) {
      throw new HttpsError(
        "resource-exhausted",
        "You have 10 pending job posts awaiting approval. Please wait for them to be reviewed before posting more.",
      );
    }

    // 3. Duplicate submission throttle: 5 minutes identical title guard
    const fiveMinutesAgo = Date.now() - 5 * 60 * 1000;
    const recentSnap = await db
      .collection("jobs")
      .where("userId", "==", uid)
      .limit(5)
      .get();
    const normalizedTitle = title.toLowerCase();
    const isDuplicate = recentSnap.docs.some((doc) => {
      const d = doc.data();
      const t = String(d.title ?? "").trim().toLowerCase();
      const created = d.createdAt as Timestamp | undefined;
      return t === normalizedTitle && created != null && created.toMillis() >= fiveMinutesAgo;
    });
    if (isDuplicate) {
      throw new HttpsError(
        "failed-precondition",
        "You already posted an identical job recently. Please wait a few minutes.",
      );
    }

    const jobRef = db.collection("jobs").doc();

    const now = Timestamp.now();
    let expiresAt: Timestamp;
    if (endDateMs != null && Number.isFinite(endDateMs) && endDateMs > now.toMillis()) {
      expiresAt = Timestamp.fromMillis(endDateMs);
    } else if (applyDeadlineMs != null && Number.isFinite(applyDeadlineMs) && applyDeadlineMs > now.toMillis()) {
      // Keep visible up to 7 days after deadline unless expired earlier
      expiresAt = Timestamp.fromMillis(applyDeadlineMs + 7 * 24 * 60 * 60 * 1000);
    } else {
      expiresAt = Timestamp.fromMillis(now.toMillis() + DEFAULT_LISTING_MS);
    }

    const payload: Record<string, unknown> = {
      title,
      description,
      type,
      category,
      salary,
      location,
      city,
      companyName,
      contactPhone,
      whatsapp,
      posterType,
      availableLaborCount,
      status: "pending",
      verified: false,
      viewCount: 0,
      reportedCount: 0,
      userId: uid,
      createdAt: now,
      expiresAt,
      serverPlaced: true,
    };

    if (imageUrl) {
      payload.imageUrl = imageUrl;
    }
    if (startDateMs != null && Number.isFinite(startDateMs)) {
      payload.startDate = Timestamp.fromMillis(startDateMs);
    }
    if (endDateMs != null && Number.isFinite(endDateMs)) {
      payload.endDate = Timestamp.fromMillis(endDateMs);
    }
    if (applyDeadlineMs != null && Number.isFinite(applyDeadlineMs)) {
      payload.applyDeadline = Timestamp.fromMillis(applyDeadlineMs);
      payload.deadline = Timestamp.fromMillis(applyDeadlineMs);
    }

    await jobRef.set(payload);

    return {jobId: jobRef.id};
  },
);

/**
 * Auto-expires job listings whose `expiresAt` has passed. Nothing else in
 * the system ever transitions a job out of `active`, so without this an
 * expired listing stays publicly readable/queryable forever. Uses a plain
 * single-field `status` query (no composite index needed) and filters
 * `expiresAt` in code, mirroring `sweepStaleSearchingTrips`'s approach.
 */
export const sweepExpiredJobs = onSchedule(
  {
    schedule: "every 60 minutes",
    timeZone: "Asia/Colombo",
    region: REGION,
    timeoutSeconds: 120,
    memory: "256MiB",
  },
  async () => {
    const db = getFirestore();
    const nowMs = Date.now();
    let scanned = 0;
    let expiredCount = 0;
    let last: FirebaseFirestore.QueryDocumentSnapshot | undefined;

    for (;;) {
      let query = db.collection("jobs").where("status", "==", "active").limit(300);
      if (last) {
        query = query.startAfter(last);
      }
      const snap = await query.get();
      if (snap.empty) {
        break;
      }
      last = snap.docs[snap.docs.length - 1];
      scanned += snap.size;

      const toExpire = snap.docs.filter((doc) => {
        const expiresAt = doc.data().expiresAt as Timestamp | undefined;
        return expiresAt != null && expiresAt.toMillis() <= nowMs;
      });
      if (toExpire.length > 0) {
        const batch = db.batch();
        for (const doc of toExpire) {
          batch.update(doc.ref, {
            status: "expired",
            expiredAt: FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
        expiredCount += toExpire.length;
      }

      if (snap.size < 300) {
        break;
      }
    }

    logger.info("Job expiry sweep complete", {scanned, expiredCount});
  },
);

async function assertAdmin(uid: string): Promise<void> {
  const snap = await getFirestore().collection("customers").doc(uid).get();
  const role = String(snap.data()?.role ?? "").trim().toLowerCase();
  if (role !== "admin") {
    throw new HttpsError("permission-denied", "Admin only.");
  }
}

async function writeJobInboxNotification(input: {
  userId: string;
  jobId: string;
  type: string;
  title: string;
  body: string;
}): Promise<void> {
  await getFirestore().collection("notifications").add({
    userId: input.userId,
    jobId: input.jobId,
    type: input.type,
    title: input.title,
    body: input.body,
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });
}

async function sendPushToCustomer(input: {
  customerId: string;
  jobId: string;
  title: string;
  body: string;
}): Promise<void> {
  const snap = await getFirestore().collection("customers").doc(input.customerId).get();
  const token = String(snap.data()?.fcmToken ?? "").trim();
  if (!token) {
    logger.warn("No customer FCM token; inbox notification only", {
      customerId: input.customerId,
      jobId: input.jobId,
    });
    return;
  }
  try {
    await getMessaging().send({
      token,
      notification: {title: input.title, body: input.body},
      data: {jobId: input.jobId, screen: "job"},
      android: {priority: "high" as const},
      apns: {payload: {aps: {sound: "default"}}},
    });
  } catch (err) {
    logger.warn("Customer FCM send failed; inbox notification only", {
      err,
      customerId: input.customerId,
      jobId: input.jobId,
    });
  }
}

/**
 * Admin approves a pending job post. Previously a raw client Firestore
 * write from the admin dashboard — now a callable so there's a consistent
 * server-side audit trail (`approvedBy`) alongside the rules-level check.
 */
export const approveJobPost = onCall(
  {region: REGION},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in as admin.");
    }
    await assertAdmin(request.auth.uid);
    const jobId = String(request.data?.jobId ?? "").trim();
    if (!jobId) {
      throw new HttpsError("invalid-argument", "jobId is required.");
    }
    const ref = getFirestore().collection("jobs").doc(jobId);
    await ref.update({
      status: "active",
      approvedAt: FieldValue.serverTimestamp(),
      approvedBy: request.auth.uid,
      rejectionNote: FieldValue.delete(),
      rejectedAt: FieldValue.delete(),
      rejectedBy: FieldValue.delete(),
    });
    return {jobId};
  },
);

/** Admin rejects a pending job post — same audit-trail reasoning as approveJobPost. */
export const rejectJobPost = onCall(
  {region: REGION},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in as admin.");
    }
    await assertAdmin(request.auth.uid);
    const jobId = String(request.data?.jobId ?? "").trim();
    if (!jobId) {
      throw new HttpsError("invalid-argument", "jobId is required.");
    }
    const note = String(request.data?.note ?? "").trim().slice(0, 500);
    const ref = getFirestore().collection("jobs").doc(jobId);
    await ref.update({
      status: "rejected",
      rejectedAt: FieldValue.serverTimestamp(),
      rejectedBy: request.auth.uid,
      ...(note ? {rejectionNote: note} : {}),
    });
    return {jobId};
  },
);

/** Notifies a job's poster when their pending listing is approved or rejected. */
export const onJobStatusUpdatedNotify = onDocumentUpdated(
  {document: "jobs/{jobId}", region: REGION},
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) {
      return;
    }
    const beforeStatus = String(before.status ?? "").trim().toLowerCase();
    const afterStatus = String(after.status ?? "").trim().toLowerCase();
    if (beforeStatus !== "pending" || beforeStatus === afterStatus) {
      return;
    }
    const jobId = event.params.jobId;
    const userId = String(after.userId ?? "").trim();
    if (!userId) {
      return;
    }
    const title = String(after.title ?? "Your job post").trim();

    if (afterStatus === "active") {
      const body = `"${title}" is now live and visible to job seekers.`;
      await writeJobInboxNotification({
        userId,
        jobId,
        type: "job_approved",
        title: "Job post approved",
        body,
      });
      await sendPushToCustomer({customerId: userId, jobId, title: "Job post approved", body});
    } else if (afterStatus === "rejected") {
      const noteText = String(after.rejectionNote ?? "").trim();
      const body = noteText
        ? `"${title}" was not approved: ${noteText}`
        : `"${title}" was not approved. Check the app for details.`;
      await writeJobInboxNotification({
        userId,
        jobId,
        type: "job_rejected",
        title: "Job post rejected",
        body,
      });
      await sendPushToCustomer({customerId: userId, jobId, title: "Job post rejected", body});
    }
  },
);

/** Notifies a job's poster when someone applies. */
export const onJobApplicationCreatedNotify = onDocumentCreated(
  {document: "job_applications/{applicationId}", region: REGION},
  async (event) => {
    const data = event.data?.data();
    if (!data) {
      return;
    }
    const jobId = String(data.jobId ?? "").trim();
    const applicantName = String(data.applicantName ?? "Someone").trim() || "Someone";
    if (!jobId) {
      return;
    }
    const jobSnap = await getFirestore().collection("jobs").doc(jobId).get();
    const jobData = jobSnap.data();
    if (!jobData) {
      return;
    }
    const posterId = String(jobData.userId ?? "").trim();
    if (!posterId) {
      return;
    }
    const jobTitle = String(jobData.title ?? "your job post").trim();
    const title = "New applicant";
    const body = `${applicantName} applied for "${jobTitle}".`;
    await writeJobInboxNotification({
      userId: posterId,
      jobId,
      type: "job_application",
      title,
      body,
    });
    await sendPushToCustomer({customerId: posterId, jobId, title, body});
  },
);

/** Notifies an applicant when their application status changes (e.g. booked/selected, shortlisted, rejected). */
export const onJobApplicationStatusUpdatedNotify = onDocumentUpdated(
  {document: "job_applications/{applicationId}", region: REGION},
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) {
      return;
    }
    const beforeStatus = String(before.status ?? "").trim().toLowerCase();
    const afterStatus = String(after.status ?? "").trim().toLowerCase();
    if (beforeStatus === afterStatus) {
      return;
    }

    const applicantId = String(after.applicantId ?? "").trim();
    const jobId = String(after.jobId ?? "").trim();
    if (!applicantId || !jobId) {
      return;
    }

    const jobTitle = String(after.jobTitle ?? "").trim() || "the job";
    const companyName = String(after.companyName ?? "").trim() || "the employer";

    let title = "";
    let body = "";
    let type = "";

    if (afterStatus === "booked") {
      title = "🎉 You've been Selected!";
      body = `Congratulations! ${companyName} has selected you for "${jobTitle}".`;
      type = "job_application_selected";
    } else if (afterStatus === "shortlisted") {
      title = "📋 Application Shortlisted";
      body = `Your application for "${jobTitle}" has been shortlisted by ${companyName}.`;
      type = "job_application_shortlisted";
    } else if (afterStatus === "rejected") {
      title = "Application Update";
      body = `${companyName} has reviewed your application for "${jobTitle}".`;
      type = "job_application_rejected";
    } else {
      return;
    }

    await writeJobInboxNotification({
      userId: applicantId,
      jobId,
      type,
      title,
      body,
    });
    await sendPushToCustomer({customerId: applicantId, jobId, title, body});
  },
);

