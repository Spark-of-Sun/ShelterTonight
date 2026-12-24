// GET /api/v1/shelters/{id} : one listed shelter.
import type { APIRoute } from 'astro';
import { allShelters, modeOf, json, notFound, ATTRIBUTION } from '../../../../lib/open';
export const prerender = false;
export const GET: APIRoute = async ({ params, url }) => {
  const id = String(params.id ?? '').toLowerCase();
  if (!/^[0-9a-f-]{36}$/.test(id)) return notFound('Unknown shelter id');
  try {
    const s = (await allShelters(modeOf(url) === 'demo')).find((x) => x.id === id);
    return s ? json({ ...ATTRIBUTION, mode: modeOf(url), updated_at: new Date().toISOString(), shelter: s }) : notFound('Shelter not listed');
  } catch { return json({ error: 'Temporarily unavailable' }, 503); }
};
