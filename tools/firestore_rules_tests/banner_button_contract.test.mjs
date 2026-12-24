// Contract test: every banner doc in fixtures/banner_button_admin_save.json
// (shaped as the admin dashboard saves it) must pass the banners rules for an
// admin create AND an admin update. The same fixture is parsed by
// mnd_customer/test/features/customer/banner_button_contract_test.dart.
// Run from repo root (pick a free port if 8080 is taken):
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/banner_button_contract.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, setDoc, updateDoc } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rules = readFileSync(resolve(here, '../../mnd_customer/firestore.rules'), 'utf8');
const fixture = JSON.parse(readFileSync(resolve(here, 'fixtures/banner_button_admin_save.json'), 'utf8'));

let passed = 0, failed = 0;
async function check(name, p) {
  try { await p; passed++; console.log(`  PASS  ${name}`); }
  catch (e) { failed++; console.log(`  FAIL  ${name}\n        ${String(e).split('\n')[0]}`); }
}

const env = await initializeTestEnvironment({ projectId: 'rules-spec-banner-contract', firestore: { rules } });
await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  await setDoc(doc(db, 'customers', 'admin1'), { uid: 'admin1', role: 'admin' });
  await setDoc(doc(db, 'customers', 'cust1'), { uid: 'cust1', role: 'customer' });
  for (const c of fixture.cases) await setDoc(doc(db, 'banners', `u_${c.id}`), { title: 'seed', order: 0, active: false });
});
const admin = env.authenticatedContext('admin1').firestore();
const cust = env.authenticatedContext('cust1').firestore();

for (const c of fixture.cases) {
  await check(`${c.id}: admin create`, assertSucceeds(setDoc(doc(admin, 'banners', `c_${c.id}`), c.doc)));
  await check(`${c.id}: admin update`, assertSucceeds(updateDoc(doc(admin, 'banners', `u_${c.id}`), c.doc)));
  await check(`${c.id}: customer create denied`, assertFails(setDoc(doc(cust, 'banners', `x_${c.id}`), c.doc)));
}

console.log(`\n${passed} passed, ${failed} failed`);
if (failed) process.exitCode = 1;
await env.cleanup();
