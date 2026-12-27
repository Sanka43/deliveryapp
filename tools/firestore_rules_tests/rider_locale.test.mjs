// riders/{uid}.locale: optional 'en'|'si'|'ta', rider writes own doc only.
// Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/rider_locale.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, setDoc, updateDoc, serverTimestamp, deleteField } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rulesPath = resolve(here, '../../mnd_customer/firestore.rules');
let passed = 0, failed = 0; const failures = [];
async function check(name, p) {
  try { await p; passed++; console.log(`  PASS  ${name}`); }
  catch (e) { failed++; failures.push(name); console.log(`  FAIL  ${name}\n        ${String(e).split('\n')[0]}`); }
}
const env = await initializeTestEnvironment({
  projectId: 'rules-spec-rider-locale',
  firestore: { rules: readFileSync(rulesPath, 'utf8') },
});
async function seed() {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    for (const uid of ['riderA', 'riderB']) {
      await setDoc(doc(ctx.firestore(), 'riders', uid), {
        uid, role: 'rider', status: 'approved', online: false, fcmToken: 't',
      });
    }
  });
}
const db = (uid) => env.authenticatedContext(uid).firestore();
const ref = (uid, target) => doc(db(uid), 'riders', target);

console.log('\n-- riders/{uid}: locale --');
const cases = [
  ['rider CAN set locale en', 'A', { locale: 'en' }, true],
  ['rider CAN set locale si', 'A', { locale: 'si' }, true],
  ['rider CAN set locale ta + updatedAt', 'A', { locale: 'ta', updatedAt: serverTimestamp() }, true],
  ['rider CANNOT set locale fr', 'A', { locale: 'fr' }, false],
  ["rider CANNOT set locale ''", 'A', { locale: '' }, false],
  ['rider CANNOT set locale null', 'A', { locale: null }, false],
  ['rider CANNOT set numeric locale', 'A', { locale: 1 }, false],
  ['rider CANNOT sneak status in with locale', 'A', { locale: 'si', status: 'active' }, false],
  ["rider CANNOT set another rider's locale", 'B', { locale: 'si' }, false],
  // Existing self-writes still allowed
  ['presence patch still allowed', 'A', { online: true, updatedAt: serverTimestamp() }, true],
  ['fcm patch still allowed', 'A', { fcmToken: 'x', fcmTokenUpdatedAt: serverTimestamp() }, true],
  ['app info still allowed', 'A', { appVersion: '1.0.12', pushSchema: 2 }, true],
  ['preferences still allowed', 'A', { acceptsPassengerRides: false }, true],
  ['peak alerts still allowed', 'A', { peakAlertsEnabled: true }, true],
  ['location still allowed', 'A', { latitude: 6.9, longitude: 79.8, locationUpdatedAt: serverTimestamp() }, true],
];
for (const [name, target, patch, ok] of cases) {
  await seed();
  const p = updateDoc(ref('riderA', `rider${target}`), patch);
  await check(name, ok ? assertSucceeds(p) : assertFails(p));
}
await seed();
await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), 'riders', 'riderA'), { locale: 'si' }));
await check('rider CANNOT delete locale', assertFails(updateDoc(ref('riderA', 'riderA'), { locale: deleteField() })));
await check('rider CANNOT null existing locale', assertFails(updateDoc(ref('riderA', 'riderA'), { locale: null })));
await check('rider CAN switch si -> ta', assertSucceeds(updateDoc(ref('riderA', 'riderA'), { locale: 'ta' })));
await seed();
await check('signed-out user CANNOT set locale',
  assertFails(updateDoc(doc(env.unauthenticatedContext().firestore(), 'riders', 'riderA'), { locale: 'si' })));


console.log(`\n${passed} passed, ${failed} failed`);
if (failed) console.log('Failures:', failures.join(', '));
await env.cleanup();
process.exit(failed ? 1 : 0);
