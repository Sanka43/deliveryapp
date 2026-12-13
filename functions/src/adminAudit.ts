import {FieldValue, getFirestore, Transaction} from "firebase-admin/firestore";

export type AdminAuditEntry = {
  action: string;
  actorUid: string;
  targetType: "order" | "rider" | "platform_config" | "payment_account" | "trip";
  targetId: string;
  before: Record<string, unknown>;
  after: Record<string, unknown>;
  reason?: string;
  meta?: Record<string, unknown>;
};

/** Writes inside the caller's transaction so audit and change commit together. */
export function writeAdminAudit(tx: Transaction, e: AdminAuditEntry): string {
  const ref = getFirestore().collection("admin_audit_log").doc();
  tx.set(ref, {
    ...e,
    reason: e.reason ?? null,
    meta: e.meta ?? {},
    createdAt: FieldValue.serverTimestamp(),
  });
  return ref.id;
}
