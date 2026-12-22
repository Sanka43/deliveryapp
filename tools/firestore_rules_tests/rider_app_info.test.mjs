// Rider app may report appVersion + pushSchema on its own riders/{uid} doc,
// and nothing else rides along with them.
// Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/rider_app_info.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, setDoc, updateDoc, serverTimestamp } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rulesPath = resolve(here, '../../mnd_customer/firestore.rules');
let passed = 0, failed = 0; const failures = [];
async function check(name, p) {
  try { await p; passed++; console.log(`  PASS  ${name}`); }
  catch (e) { failed++; failures.push(name); console.log(`  FAIL  ${name}\n        ${String(e).split('\n')[0]}`); }
}
const env = await initializeTestEnvironment({
  projectId: 'rules-spec-rider-app-info',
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

console.log('\n-- riders/{uid}: appVersion / pushSchema allowlist --');
const cases = [
  ['rider CAN write appVersion + pushSchema', 'A', { appVersion: '1.0.11+24', pushSchema: 2 }, true],
  ['rider CAN write them with updatedAt', 'A', { appVersion: '1.0.11', pushSchema: 2, updatedAt: serverTimestamp() }, true],
  ['rider CAN write pushSchema alone', 'A', { pushSchema: 3 }, true],
  ['rider CANNOT sneak another field in', 'A', { pushSchema: 2, status: 'active' }, false],
  ['rider CANNOT sneak walletBalance in', 'A', { appVersion: '1', walletBalance: 9999 }, false],
  ['rider CANNOT write string pushSchema', 'A', { pushSchema: '2' }, false],
  ['rider CANNOT write pushSchema 0', 'A', { pushSchema: 0 }, false],
  ['rider CANNOT write over-long appVersion', 'A', { appVersion: 'x'.repeat(40) }, false],
  ["rider CANNOT write another rider's doc", 'B', { appVersion: '1.0.11', pushSchema: 2 }, false],
];
for (const [name, target, patch, ok] of cases) {
  await seed();
  const p = updateDoc(ref('riderA', `rider${target}`), patch);
  await check(name, ok ? assertSucceeds(p) : assertFails(p));
}
await seed();
await check('signed-out user CANNOT write pushSchema',
  assertFails(updateDoc(doc(env.unauthenticatedContext().firestore(), 'riders', 'riderA'), { pushSchema: 2 })));

console.log(`\n${passed} passed, ${failed} failed`);
if (failed) console.log('Failures:', failures.join(', '));
await env.cleanup();
process.exit(failed ? 1 : 0);
