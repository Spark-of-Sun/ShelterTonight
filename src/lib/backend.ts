// Server-side access to the Amplify Gen 3 backend. Nothing here runs in the browser.
import { createClient } from '@aws-amplifygen3/backend-client-js';
import type { AstroCookies } from 'astro';

const url = () => process.env.AMPLIFY_BACKEND_URL ?? '';
const key = () => process.env.AMPLIFY_BACKEND_PUBLISHABLE_KEY ?? '';
export const SESSION_COOKIE = 'ss_session';

let anonClient: any;
/** Signed-out client: can only call the public search functions. */
export function anon(): any {
  if (!anonClient) anonClient = createClient(url(), key());
  return anonClient;
}

/** Client that acts as the signed-in user, so row level security applies to them. */
export function asUser(jwt: string): any {
  return createClient(url(), key(), { webTokenProvider: () => jwt });
}

function authHeaders(extra: Record<string, string> = {}) {
  return { apikey: key(), 'content-type': 'application/json', origin: new URL(url()).origin, ...extra };
}

// We keep the backend's session cookie (name and raw value) inside one cookie of our own.
function saveSession(cookies: AstroCookies, setCookie: string[]) {
  for (const line of setCookie) {
    const [pair, ...attrs] = line.split(';');
    const name = pair.slice(0, pair.indexOf('=')).trim();
    const value = pair.slice(pair.indexOf('=') + 1);
    if (!name.endsWith('amplifygen3.session_token') || !value) continue;
    const maxAge = Number(attrs.find((a) => a.trim().toLowerCase().startsWith('max-age='))?.split('=')[1]) || 60 * 60 * 24 * 7;
    cookies.set(SESSION_COOKIE, `${name}=${value}`, {
      httpOnly: true, sameSite: 'lax', path: '/', maxAge, secure: import.meta.env.PROD, encode: (v) => encodeURIComponent(v),
    });
    return true;
  }
  return false;
}

/** `callbackURL`: where the confirmation link leads if this address is not confirmed yet and the email is sent again. */
export async function signIn(cookies: AstroCookies, email: string, password: string, callbackURL: string) {
  const res = await fetch(`${url()}/auth/sign-in/email`, {
    method: 'POST', headers: authHeaders(), body: JSON.stringify({ email, password, callbackURL }),
  }).catch(() => null);
  if (!res) return { error: 'UNREACHABLE' };
  if (!res.ok) return { error: String((await res.json().catch(() => ({}))).code ?? res.status) };
  return saveSession(cookies, res.headers.getSetCookie()) ? {} : { error: 'NO_SESSION' };
}

export async function signUp(email: string, password: string, name: string, callbackURL: string) {
  const res = await fetch(`${url()}/auth/sign-up/email`, {
    method: 'POST', headers: authHeaders(), body: JSON.stringify({ email, password, name, callbackURL }),
  }).catch(() => null);
  if (!res) return { error: 'UNREACHABLE' };
  if (!res.ok) return { error: String((await res.json().catch(() => ({}))).code ?? res.status) };
  return {};
}

export async function signOut(cookies: AstroCookies) {
  const s = cookies.get(SESSION_COOKIE)?.value;
  if (s) await fetch(`${url()}/auth/sign-out`, { method: 'POST', headers: authHeaders({ cookie: s }), body: '{}' }).catch(() => {});
  cookies.delete(SESSION_COOKIE, { path: '/' });
}

export type User = { id: string; email: string; name: string; jwt: string; emailVerified: boolean };

/** Reads the signed-in user from the request, or null. One call to the backend per request. */
export async function currentUser(cookies: AstroCookies): Promise<User | null> {
  const s = cookies.get(SESSION_COOKIE)?.value;
  if (!s) return null;
  const res = await fetch(`${url()}/auth/token`, { headers: authHeaders({ cookie: s }) }).catch(() => null);
  if (!res || !res.ok) return null;
  const { token } = await res.json().catch(() => ({}));
  if (!token) return null;
  const claims = JSON.parse(Buffer.from(token.split('.')[1], 'base64url').toString());
  return { id: claims.sub, email: claims.email ?? '', name: claims.name ?? '', jwt: token, emailVerified: !!claims.email_verified };
}
