import {HttpsError, beforeUserCreated} from "firebase-functions/v2/identity";

/**
 * Blocks bare email/password signup for synthetic rider emails
 * (`rider.{digits}@riders.mnd.app`). Real riders verify phone OTP first, then
 * link email/password onto that same Auth user (no new-user create).
 *
 * Requires Firebase Auth Blocking Functions / Identity Platform enabled
 * (firebase-functions >= 7.2.2 for run.app audience verification).
 * Runs in asia-south1 with no min instance: the handler does no I/O and
 * gcf_gen1 CPU keeps idle cost at zero. If cold starts ever breach the ~7s
 * blocking deadline again, set minInstances: 1 here (gcf_gen1 keeps it cheap).
 */
export const blockSyntheticRiderEmailSignup = beforeUserCreated(
  {
    region: "asia-south1",
    memory: "256MiB",
    cpu: "gcf_gen1",
  },
  (event) => {
    const email = (event.data?.email ?? "").trim().toLowerCase();
    // Fast path for phone OTP / non-rider signups (no I/O).
    if (!email.endsWith("@riders.mnd.app")) {
      return;
    }
    throw new HttpsError(
      "permission-denied",
      "Rider accounts must verify phone OTP before setting a password.",
    );
  },
);
