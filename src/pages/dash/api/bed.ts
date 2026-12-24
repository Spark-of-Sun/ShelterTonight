// JSON endpoint for the bed counter. The database function checks the caller is an assigned manager.
import type { APIRoute } from 'astro';

export const POST: APIRoute = async ({ request, locals }) => {
  const db = (locals as any).db;
  if (!db) return Response.json({ result: 'denied' }, { status: 401 });
  const b = await request.json().catch(() => null);
  if (!b || typeof b.shelter !== 'string' || typeof b.grp !== 'string' || !Number.isInteger(b.value) || !Number.isInteger(b.version))
    return Response.json({ result: 'invalid' }, { status: 400 });
  const { data, error } = await db.rpc('set_availability', { p_shelter: b.shelter, p_grp: b.grp, p_new: b.value, p_expected: b.version, p_force: !!b.force });
  if (error) return Response.json({ result: 'error' }, { status: 502 });
  return Response.json(data, { headers: { 'cache-control': 'no-store' } });
};
