// Free invitation email: Amplify's own sign-in sender (no SES). Server-side only.
// A new person gets an account with a random password nobody sees, then the backend's
// "Reset your password" email, whose link opens /set-password so they choose their own.
import { createServerAdmin } from '@aws-amplifygen3/auth-js/server';
import { randomBytes } from 'node:crypto';
import { anon } from './backend';

export async function sendInviteEmail(origin: string, email: string, name: string) {
  const url = process.env.AMPLIFY_BACKEND_URL ?? '';
  const admin = createServerAdmin({ baseUrl: `${url}/auth` });   // signed as the app (service role); never in the browser
  const addr = email.trim().toLowerCase();
  const found = await admin.listUsers({ search: { field: 'email', value: addr }, limit: 10 });
  if (found.error) return { status: 'error' as const, detail: found.error.message };
  const existing = found.data.users.find((u: any) => u.email?.toLowerCase() === addr);
  if (existing) return { status: 'existing' as const };   // they already have an account: the invite appears at their next sign-in

  const made = await admin.createUser({ email: addr, name: name || addr.split('@')[0], password: randomBytes(24).toString('base64url') });
  if (made.error || !made.data.user) return { status: 'error' as const, detail: made.error?.message };
  // We created the account for this address ourselves; only its owner can open the emailed link.
  await admin.updateUser({ userId: made.data.user.id, data: { emailVerified: true } });
  const sent = await anon().auth.requestPasswordReset({ email: addr, redirectTo: `${origin}/set-password` });
  if (sent.error) return { status: 'error' as const, detail: sent.error.message };
  return { status: 'sent' as const };
}
