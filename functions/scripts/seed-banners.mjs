/**
 * Seeds the two former hard-coded home hero slides as `banners` docs.
 * Idempotent (fixed doc IDs, merge). Usage: node scripts/seed-banners.mjs
 * Needs ADC (gcloud auth application-default login) or GOOGLE_APPLICATION_CREDENTIALS.
 */
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";

initializeApp({ projectId: process.env.FIREBASE_PROJECT || "mnd-masterndelivery" });
const db = getFirestore();

const banners = {
  seed_live_dispatch: {
    title: "Anything you need, straight to your door.",
    subtitle: "Food, groceries, rides and jobs in one premium flow.",
    badge: "Live dispatch",
    ctaLabel: "Book a ride",
    targetRoute: "rides",
    startColor: 0xff2e0a00,
    endColor: 0xff7a2a00,
    iconKey: "delivery",
    order: 0,
    active: true,
  },
  seed_rider_register: {
    title: "Earn with BRUM, ride on your schedule.",
    subtitle: "Deliver parcels, food & rides with great daily income and flexible hours.",
    badge: "Drive & Earn",
    ctaLabel: "Register as Rider",
    targetRoute: "rider_register",
    startColor: 0xff3d1200,
    endColor: 0xff0f766e,
    iconKey: "rider",
    order: 1,
    active: true,
  },
};

for (const [id, data] of Object.entries(banners)) {
  await db.collection("banners").doc(id).set(data, { merge: true });
  console.log("seeded banners/" + id);
}
