// Rules tests for the optional banners/{id}.button overlay (DATABASE.md 3.5).
// Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/banner_button.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rulesPath = resolve(here, '../../mnd_customer/firestore.rules');
const ADMIN = 'admin1';
const CUSTOMER = 'cust1';

let passed = 0, failed = 0;
const failures = [];
async function check(name, promise) {
  try { await promise; passed += 1; console.log(`  PASS  ${name}`); }
  catch (err) { failed += 1; failures.push(name); console.log(`  FAIL  ${name}\n        ${String(err).split('\n')[0]}`); }
}

const env = await initializeTestEnvironment({
  projectId: 'rules-spec-banner-button',
  firestore: { rules: readFileSync(rulesPath, 'utf8') },
});
await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  await setDoc(doc(db, 'customers', ADMIN), { uid: ADMIN, role: 'admin' });
  await setDoc(doc(db, 'customers', CUSTOMER), { uid: CUSTOMER, role: 'customer' });
  await setDoc(doc(db, 'banners', 'old'), { active: true, title: 'Old', order: 1 });
});
const adminDb = () => env.authenticatedContext(ADMIN).firestore();
const customerDb = () => env.authenticatedContext(CUSTOMER).firestore();
const anonDb = () => env.unauthenticatedContext().firestore();

const base = { active: true, title: 'Promo', order: 2 };
const btn = (over = {}) => ({
  enabled: true, text: 'Order now',
  action: { type: 'route', value: '/customer/food' },
  position: 'bottomRight', offset: { x: -12, y: 8 },
  style: { bg: '#FF8A00', fg: '#FFFFFF', radius: 12, size: 'm', variant: 'filled' },
  ...over,
});
const put = (id, button) => setDoc(doc(adminDb(), 'banners', id), { ...base, button });
const style = (o) => btn({ style: { ...btn().style, ...o } });

// valid
await check('anon can read banners', assertSucceeds(getDoc(doc(anonDb(), 'banners', 'old'))));
await check('admin: banner with no button (legacy)', assertSucceeds(setDoc(doc(adminDb(), 'banners', 'nb'), base)));
await check('admin: legacy banner update without button', assertSucceeds(updateDoc(doc(adminDb(), 'banners', 'old'), { title: 'Old 2' })));
await check('admin: button null', assertSucceeds(put('null', null)));
await check('admin: valid route button', assertSucceeds(put('v1', btn())));
await check('admin: valid https url outline L', assertSucceeds(put('v2', btn({ action: { type: 'url', value: 'https://mnd.lk/x' }, style: { bg: '#000000', fg: '#ffffff', radius: 0, size: 'l', variant: 'outline' } }))));
await check('admin: disabled button, edge offsets ±200, radius 32', assertSucceeds(put('v3', btn({ enabled: false, offset: { x: 200, y: -200 }, style: { ...btn().style, radius: 32 } }))));
await check('admin: add button to legacy banner', assertSucceeds(updateDoc(doc(adminDb(), 'banners', 'old'), { button: btn() })));
for (const p of ['topLeft','topCenter','topRight','centerLeft','center','centerRight','bottomLeft','bottomCenter','bottomRight'])
  await check(`admin: position ${p}`, assertSucceeds(put(`p_${p}`, btn({ position: p }))));

// invalid
await check('customer cannot write banner', assertFails(setDoc(doc(customerDb(), 'banners', 'c'), base)));
await check('bad colour (#FFF)', assertFails(put('x1', style({ bg: '#FFF' }))));
await check('bad colour (red)', assertFails(put('x2', style({ fg: 'red' }))));
await check('offset x 201', assertFails(put('x3', btn({ offset: { x: 201, y: 0 } }))));
await check('offset y -201', assertFails(put('x4', btn({ offset: { x: 0, y: -201 } }))));
await check('offset extra key', assertFails(put('x5', btn({ offset: { x: 0, y: 0, z: 1 } }))));
await check('offset missing y', assertFails(put('x6', btn({ offset: { x: 0 } }))));
await check('http link', assertFails(put('x7', btn({ action: { type: 'url', value: 'http://mnd.lk' } }))));
await check('javascript: link', assertFails(put('x8', btn({ action: { type: 'url', value: 'javascript:alert(1)' } }))));
await check('route without leading /', assertFails(put('x9', btn({ action: { type: 'route', value: 'food' } }))));
await check('unknown action type', assertFails(put('x10', btn({ action: { type: 'deeplink', value: '/x' } }))));
await check('action extra key', assertFails(put('x11', btn({ action: { type: 'route', value: '/x', extra: 1 } }))));
await check('button unknown field', assertFails(put('x12', { ...btn(), onClick: 'x' })));
await check('button missing style', assertFails(put('x13', (({ style, ...r }) => r)(btn()))));
await check('bad position', assertFails(put('x14', btn({ position: 'middle' }))));
await check('radius 33', assertFails(put('x15', style({ radius: 33 }))));
await check('radius -1', assertFails(put('x16', style({ radius: -1 }))));
await check('size xl', assertFails(put('x17', style({ size: 'xl' }))));
await check('variant ghost', assertFails(put('x18', style({ variant: 'ghost' }))));
await check('style extra key', assertFails(put('x19', style({ shadow: true }))));
await check('empty text', assertFails(put('x20', btn({ text: '' }))));
await check('text 41 chars', assertFails(put('x21', btn({ text: 'a'.repeat(41) }))));
await check('enabled not bool', assertFails(put('x22', btn({ enabled: 'yes' }))));
await check('button not a map', assertFails(put('x23', 'Order now')));

console.log(`\n${passed} passed, ${failed} failed`);
if (failed > 0) { console.log('Failed checks:', failures.join(', ')); process.exitCode = 1; }
await env.cleanup();
