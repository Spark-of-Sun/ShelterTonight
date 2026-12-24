// Local stack only: sets one password on every demo account, so you can sign in at /login.
//   DEMO_PASSWORD='your-12+-char-password' node scripts/local-demo-password.mjs
import { createServerAdmin } from '@aws-amplifygen3/auth-js/server';

const base = 'http://localhost:3001';
const pw = process.env.DEMO_PASSWORD;
if (!pw || pw.length < 12) throw new Error('Set DEMO_PASSWORD (12+ characters)');
const admin = createServerAdmin({ baseUrl: `${base}/auth` });   // local stack: signed with placeholder credentials
const { data, error } = await admin.listUsers({ search: { field: 'email', value: '@example.org' }, limit: 100 });
if (error) throw new Error(error.message);
for (const u of data.users) {
  const r = await admin.setUserPassword({ userId: u.id, newPassword: pw });
  console.log(r.error ? `failed ${u.email}: ${r.error.message}` : `ok ${u.email}`);
}
