import { defineMiddleware } from 'astro:middleware';
import { asUser, currentUser } from './lib/backend';
import { guard, clientIp } from './lib/open';
import { DEFAULT_MODE } from './lib/site';

export const onRequest = defineMiddleware(async (ctx, next) => {
  const { cookies, url, locals } = ctx;
  // Shelter API: key required, no cookies, per-key and per-IP limits (see lib/open.ts).
  if (url.pathname.startsWith('/api/')) {
    let addr: string | undefined; try { addr = ctx.clientAddress; } catch {}
    const stop = await guard(ctx.request, clientIp(ctx.request, addr));
    if (stop) return stop;
    const res = await next();
    res.headers.set('X-Content-Type-Options', 'nosniff');
    return res;
  }
  // Preferences: language and large text, kept in cookies so everything works without JavaScript.
  const pick = (k: string, ok: string[]) => { const x = url.searchParams.get(k); return x !== null && ok.includes(x) ? x : null; };
  const qLang = pick('lang', ['en', 'es']);
  if (qLang) cookies.set('lang', qLang, { path: '/', maxAge: 31536000, sameSite: 'lax' });
  const qBig = pick('big', ['0', '1']);
  if (qBig) cookies.set('big', qBig, { path: '/', maxAge: 31536000, sameSite: 'lax' });
  // Live or Demo. The default is in lib/site.ts. The other choice lasts until the browser closes, so a borrowed phone goes back.
  const q = url.pathname === '/demo' ? 'demo' : url.searchParams.get('mode');
  const qMode = q === 'demo' || q === 'live' ? q : null;
  if (qMode === DEFAULT_MODE) cookies.delete('mode', { path: '/' });
  else if (qMode) cookies.set('mode', qMode, { path: '/', sameSite: 'lax' });
  const kept = cookies.get('mode')?.value;
  locals.demo = (qMode ?? (kept === 'demo' || kept === 'live' ? kept : DEFAULT_MODE)) === 'demo';
  locals.lang = (qLang ?? cookies.get('lang')?.value) === 'es' ? 'es' : 'en';
  locals.big = (qBig ?? cookies.get('big')?.value) === '1';

  // Signed-in area: every request re-reads the user, and the database checks role and organization itself.
  if (/^\/(dash|dev)(\/|$)/.test(url.pathname)) {
    const user = await currentUser(cookies);
    if (!user) return ctx.redirect(`/login?next=${encodeURIComponent(url.pathname + url.search)}`);
    locals.user = user;
    locals.db = asUser(user.jwt);
  }

  const res = await next();
  const backend = process.env.AMPLIFY_BACKEND_URL ? new URL(process.env.AMPLIFY_BACKEND_URL).origin : '';
  res.headers.set('X-Content-Type-Options', 'nosniff');
  // Other sites see only our origin, never the page path or query. OpenStreetMap tiles require a referrer.
  res.headers.set('Referrer-Policy', 'strict-origin-when-cross-origin');
  res.headers.set('X-Frame-Options', 'DENY');
  res.headers.set('Strict-Transport-Security', 'max-age=31536000');
  res.headers.set('Permissions-Policy', 'geolocation=(self), camera=(), microphone=()');
  res.headers.set('Content-Security-Policy',
    "default-src 'self'; script-src 'self' 'unsafe-inline' https://unpkg.com; style-src 'self' 'unsafe-inline' https://unpkg.com; " +
    `img-src 'self' data: https://tile.openstreetmap.org https://unpkg.com; connect-src 'self' ${backend}; frame-ancestors 'none'; form-action 'self'`);
  if (/^\/(dash|dev)(\/|$)/.test(url.pathname)) res.headers.set('Cache-Control', 'no-store');
  return res;
});
