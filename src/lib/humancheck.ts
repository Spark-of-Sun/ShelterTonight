// Invisible bot checks for the visitor report form. A real browser never sees an extra step,
// and none of this needs JavaScript, so it works on the oldest phones.
// - A signed, time-stamped token in the form: bots that post directly without loading the page fail.
// - The form must be sent at least 2 seconds and at most 3 hours after it was shown.
// - A hidden "website" field that people never fill in, but form-filling bots do.
// - The browser's own Sec-Fetch-Site header, when present, must say the post came from this site.
// - At most 5 reports per 10 minutes from one IP address (per server instance), on top of the
//   database limit of 30 reports per shelter per hour.
import { createHmac, randomBytes, timingSafeEqual } from 'node:crypto';

const SECRET = process.env.REPORT_SECRET || randomBytes(32).toString('hex');
const sign = (id: string, ts: string) => createHmac('sha256', SECRET).update(`${id}.${ts}`).digest('base64url');

export const formToken = (id: string) => { const ts = String(Date.now()); return `${ts}.${sign(id, ts)}`; };

const recent = new Map<string, number[]>();
function ipAllowed(ip: string) {
  const now = Date.now(), list = (recent.get(ip) ?? []).filter((t) => now - t < 600_000);
  if (list.length >= 5) return false;
  if (recent.size > 50000) recent.clear();
  recent.set(ip, [...list, now]);
  return true;
}

/** 'ok' to submit, 'drop' to pretend it worked (a bot), 'retry' to show the form again, 'limited' when too many. */
export function checkHuman(request: Request, fd: FormData, id: string, ip: string): 'ok' | 'drop' | 'retry' | 'limited' {
  if (String(fd.get('website') ?? '') !== '') return 'drop';
  const site = request.headers.get('sec-fetch-site');
  if (site && site !== 'same-origin') return 'drop';
  const [ts, sig] = String(fd.get('t') ?? '').split('.');
  const got = Buffer.from(sig ?? ''), want = Buffer.from(ts ? sign(id, ts) : '');
  if (!got.length || got.length !== want.length || !timingSafeEqual(got, want)) return 'retry';
  const age = Date.now() - Number(ts);
  if (!(age >= 2000 && age <= 3 * 3600_000)) return 'retry';
  return ipAllowed(ip) ? 'ok' : 'limited';
}
