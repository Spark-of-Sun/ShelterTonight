// Release-criteria checks (PRD 13) through the Data API, as real users and as an anonymous visitor.
// Run against the local stack or preview only:
//   AMPLIFY_BACKEND_URL=http://localhost:3001 AMPLIFY_BACKEND_PUBLISHABLE_KEY=hpk_v1.local CHECK_PASSWORD=... node scripts/check-rls.mjs
// Needs the demo accounts demo.manager1, demo.admin and demo.harbor.admin (@example.org) with CHECK_PASSWORD.
import { createClientFromEnv } from '@aws-amplifygen3/backend-client-js';

const pw = process.env.CHECK_PASSWORD;
const S = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
let failed = 0;
const check = (name, ok) => { console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}`); if (!ok) failed++; };
async function as(email) {
  const c = createClientFromEnv();
  const r = await c.auth.signIn.email({ email, password: pw });
  if (r.error) throw new Error(`${email}: ${r.error.code ?? r.error.message}`);
  await c.rpc('claim_invites');   // the dashboard does this at first sign-in; a fresh deploy has not had one yet
  return c;
}
const anon = createClientFromEnv();
const manager = await as('demo.manager1@example.org');   // Emerald, runs shelter 1
const admin = await as('demo.admin@example.org');        // Emerald admin
const other = await as('demo.harbor.admin@example.org'); // Harbor admin (another organization)

// Visitors
check('anonymous visitor cannot read the shelters table', !!(await anon.from('shelters').select('id')).error);
check('anonymous visitor cannot read bed counts directly', !!(await anon.from('availability').select('*')).error);
const all = [];
for (const g of ['men', 'women', 'families'])
  all.push(...((await anon.rpc('search_shelters', { p_lat: 47.6, p_lng: -122.33, p_group: g, p_limit: 50, p_demo: true })).data ?? []));
check('public search returns demo shelters', all.length > 5);
check('a proposed (unapproved) location never appears publicly', !all.some((s) => s.id === S(9)));
check('a suspended organization\'s listings never appear publicly', !all.some((s) => s.id === S(13)));
check('a readable link opens the same shelter as its id', (await anon.rpc('shelter_public', { p_id: 'pine-street-night-shelter' })).data?.shelter.id === S(1));
check('details page refuses an unapproved location', (await anon.rpc('shelter_public', { p_id: S(9) })).data === null);
check('pet filter shows only shelters that accept pets',
  ((await anon.rpc('search_shelters', { p_lat: 47.6, p_lng: -122.33, p_group: 'women', p_pets: true, p_demo: true })).data ?? []).every((s) => s.accepts_pets === true));

// Live and Demo never mix
const live = [];
for (const g of ['men', 'women', 'families'])
  live.push(...((await anon.rpc('search_shelters', { p_lat: 47.6, p_lng: -122.33, p_group: g, p_limit: 50 })).data ?? ['failed']));
check('a search that does not ask for samples gets none', live.every((s) => s.is_demo === false));
check('a demo search gets only samples', all.every((s) => s.is_demo === true));
const ids = async (d) => ((await anon.rpc('open_shelters', d)).data ?? []).map((s) => s.id);
const [apiLive, apiDemo] = [await ids({}), await ids({ p_demo: true })];
check('the API list keeps real and sample shelters apart', apiDemo.includes(S(1)) && !apiLive.some((x) => apiDemo.includes(x)));
const [tLive, tDemo] = [(await anon.rpc('shelter_totals', {})).data, (await anon.rpc('shelter_totals', { p_demo: true })).data];
check('front page totals match the lists', tLive.shelters === apiLive.length && tDemo.shelters === apiDemo.length && tDemo.beds_free <= tDemo.beds);

// Organization isolation
const otherSees = (await other.from('shelters').select('id').in('id', [S(1), S(2), S(3)])).data ?? [];
check('another organization cannot read Emerald shelters', otherSees.length === 0);
const otherAvail = (await other.from('availability').select('*').eq('shelter_id', S(1))).data ?? [];
check('another organization cannot read Emerald bed counts', otherAvail.length === 0);
const otherEdit = await other.from('shelters').update({ name: 'hacked' }).eq('id', S(1)).select('id');
check('another organization cannot change an Emerald shelter', !otherEdit.error ? (otherEdit.data ?? []).length === 0 : true);
const otherApprove = await other.from('shelters').update({ approval: 'approved' }).eq('id', S(1)).select('id');
check('another organization cannot approve Emerald locations', !otherApprove.error ? (otherApprove.data ?? []).length === 0 : true);

// Admin is view-only for counts
const adminView = (await admin.from('availability').select('*').eq('shelter_id', S(1))).data ?? [];
check('admin can see counts for own shelters', adminView.length > 0);
const v = adminView[0];
const adminRpc = await admin.rpc('set_availability', { p_shelter: S(1), p_grp: v.grp, p_new: 0, p_expected: v.version, p_force: true });
check('admin cannot change a bed count through the server function', adminRpc.data?.result === 'denied');
const adminDirect = await admin.from('availability').update({ free_count: 0 }).eq('shelter_id', S(1)).select();
check('admin cannot change a bed count by a direct request', !!adminDirect.error || (adminDirect.data ?? []).length === 0);
check('admin cannot change check-in status', (await admin.rpc('set_shelter_status', { p_shelter: S(1), p_status: 'closed' })).data?.result === 'denied');

// Manager
const mv = (await manager.from('availability').select('*').eq('shelter_id', S(1)).eq('grp', v.grp).single()).data;
const up = await manager.rpc('set_availability', { p_shelter: S(1), p_grp: v.grp, p_new: Math.max(0, mv.free_count - 1), p_expected: mv.version });
check('assigned manager can update a count', up.data?.result === 'ok');
const stale = await manager.rpc('set_availability', { p_shelter: S(1), p_grp: v.grp, p_new: mv.free_count, p_expected: mv.version });
check('simultaneous edit is detected (stale version)', stale.data?.result === 'conflict');
const undo = await manager.rpc('set_availability', { p_shelter: S(1), p_grp: v.grp, p_new: mv.free_count, p_expected: up.data?.version });
check('manager can undo', undo.data?.result === 'ok');
check('count cannot go below zero', (await manager.rpc('set_availability', { p_shelter: S(1), p_grp: v.grp, p_new: -1, p_expected: undo.data?.version })).data?.result === 'invalid');
check('manager cannot update an unassigned shelter', (await manager.rpc('set_availability', { p_shelter: S(7), p_grp: 'men', p_new: 1, p_expected: 0, p_force: true })).data?.result === 'denied');
const addr = await manager.from('shelters').update({ address: '1 Fake St' }).eq('id', S(1)).select('id');
check('manager cannot change a shelter address (admin approval needed)', !!addr.error);

// One admin per organization, one manager per shelter, one shelter per manager
const seesNow = async () => ((await manager.from('shelters').select('id')).data ?? []).map((x) => x.id);
check('manager sees only their own shelter', (await seesNow()).join() === S(1));
check('manager cannot update a neighbouring shelter of the same organization', (await manager.rpc('set_availability', { p_shelter: S(2), p_grp: 'men', p_new: 1, p_expected: 0, p_force: true })).data?.result === 'denied');
const orgId = (await admin.from('shelters').select('org_id').eq('id', S(1)).single()).data.org_id;
check('manager cannot add a shelter', !!(await manager.from('shelters').insert({ org_id: orgId, name: 'x', address: 'x', zip: '98101', lat: 47.6, lng: -122.3 }).select('id')).error);
check('admin cannot appoint a second admin', (await admin.rpc('invite_member', { p_org: orgId, p_email: 'second.admin@example.org', p_role: 'admin' })).data?.result === 'has_admin');
check('admin cannot make themselves a manager', (await admin.rpc('invite_member', { p_org: orgId, p_email: 'demo.admin@example.org', p_role: 'manager' })).data?.result === 'is_admin');
check('manager cannot take over the admin role', (await manager.rpc('hand_over_admin', { p_membership: 1 })).data?.result === 'denied');
check('a manager of another organization cannot be hired twice', (await admin.rpc('invite_member', { p_org: orgId, p_email: 'demo.harbor.manager@example.org', p_role: 'manager' })).data?.result === 'busy');
const staff = (await admin.from('assignments').select('membership_id, shelter_id')).data ?? [];
check('no shelter has two managers and no manager has two shelters', staff.length > 1 && new Set(staff.map((x) => x.shelter_id)).size === staff.length && new Set(staff.map((x) => x.membership_id)).size === staff.length);
const one = staff.find((x) => x.shelter_id === S(1)).membership_id, two = staff.find((x) => x.shelter_id === S(2)).membership_id;
const assign = (m, n) => admin.rpc('set_assignment', { p_membership: m, p_shelter: S(n), p_on: true });
try {
  await assign(one, 2);
  const after = (await admin.from('assignments').select('membership_id, shelter_id').in('shelter_id', [S(1), S(2)])).data ?? [];
  check('giving a manager another shelter moves them and replaces its manager', after.length === 1 && after[0].membership_id === one && after[0].shelter_id === S(2) && (await seesNow()).join() === S(2));
} finally { await assign(one, 1); await assign(two, 2); }
check('the original managers are back in place', (await seesNow()).join() === S(1));

// The email behind a request is for reviewers only
const peek = await admin.rpc('dev_applicants');
check('an admin cannot list who applied', !peek.error && peek.data.length === 0);
check('a visitor cannot list who applied', !!(await anon.rpc('dev_applicants')).error);

// Wrong-information reports: admins handle them, managers answer
const rep = ((await admin.from('reports').select('id').eq('shelter_id', S(1)).is('resolved_at', null).is('asked_at', null)).data ?? [])[0]?.id;
const res = async (c, fn, extra = {}) => (await c.rpc(fn, { p_report: rep, ...extra })).data?.result ?? 'error';
if (!rep) console.log('SKIP  report rules (no untouched open report on the first sample shelter)');
else {
  check('a manager cannot close a report', await res(manager, 'close_report', { p_outcome: 'fixed' }) === 'denied');
  check('another organization cannot see, ask about or close a report', ((await other.from('reports').select('id').eq('id', rep)).data ?? []).length === 0
    && await res(other, 'ask_manager') === 'denied' && await res(other, 'close_report', { p_outcome: 'fixed' }) === 'denied');
  check('an admin cannot answer for the manager', await res(admin, 'answer_report', { p_answer: 'correct' }) === 'denied');
  check('an admin asks, the manager answers', await res(admin, 'ask_manager') === 'ok' && await res(manager, 'answer_report', { p_answer: 'correct' }) === 'ok');
  check('an admin closes and reopens a report', await res(admin, 'close_report', { p_outcome: 'correct' }) === 'ok' && await res(admin, 'reopen_report') === 'ok');
  check('visitors cannot handle reports', !!(await anon.rpc('close_report', { p_report: rep, p_outcome: 'fixed' })).error);
}

// Activity
const act = async (c, args = {}) => (await c.rpc('activity', args)).data ?? [];
const emerald = (await admin.from('organizations').select('id').limit(1)).data?.[0]?.id;
const mineOnly = await act(manager);
check('an account sees only its own activity', mineOnly.length > 0 && mineOnly.every((r) => r.mine));
check('an admin sees activity by their managers', (await act(admin, { p_org: emerald })).some((r) => !r.mine));
check('managers, other organizations and visitors cannot read an organization\'s activity', (await act(manager, { p_org: emerald })).length === 0
  && (await act(other, { p_org: emerald })).length === 0 && !!(await anon.rpc('activity')).error);

// API keys are for API accounts only
const apiUser = await as('demo.api@example.org');
const hex = [...crypto.getRandomValues(new Uint8Array(32))].map((b) => b.toString(16).padStart(2, '0')).join('');
const make = (c, h) => c.rpc('create_api_key', { p_name: 'rule check', p_hash: h, p_prefix: 'ss_check' });
check('a manager cannot create an API key', (await make(manager, hex)).data?.result === 'denied');
check('an admin cannot create an API key', (await make(admin, hex)).data?.result === 'denied');
check('an API account can create one, and it works', (await make(apiUser, hex)).data?.result === 'ok' && !!(await anon.rpc('api_key_check', { p_hash: hex })).data);
const mine = (await apiUser.from('api_keys').select('id, name').is('revoked_at', null).eq('name', 'rule check')).data ?? [];
check('nobody else can see or revoke that key', ((await admin.from('api_keys').select('id')).data ?? []).every((k) => !mine.some((m) => m.id === k.id)) && (await manager.rpc('revoke_api_key', { p_id: mine[0]?.id })).data?.result === 'denied');
for (const k of mine) await apiUser.rpc('revoke_api_key', { p_id: k.id });
check('a revoked key stops working', !(await anon.rpc('api_key_check', { p_hash: hex })).data);
check('an API account sees no organization data', ((await apiUser.from('memberships').select('id')).data ?? []).length === 0 && ((await apiUser.from('organizations').select('id')).data ?? []).length === 0);

// Public functions added for check-in times and the demo
const win = (await anon.rpc('intake_windows', { p_ids: [S(1), S(9), S(13)] })).data ?? [];
check('check-in windows are returned only for listed shelters', win.length === 1 && win[0].id === S(1));
check('visitor cannot read the sample baseline', !!(await anon.from('demo_baseline').select('*')).error);
check('demo page cannot set a shelter that is not listed', (await anon.rpc('demo_set_beds', { p_shelter: S(9), p_grp: 'men', p_new: 1 })).data === 'denied');
check('demo page cannot set more beds than exist', (await anon.rpc('demo_set_beds', { p_shelter: S(1), p_grp: 'men', p_new: 9999 })).data === 'invalid');

console.log(failed ? `\n${failed} check(s) failed` : '\nAll checks passed');
process.exitCode = failed ? 1 : 0;
