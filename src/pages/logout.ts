import type { APIRoute } from 'astro';
import { signOut } from '../lib/backend';

export const POST: APIRoute = async ({ cookies, redirect }) => {
  await signOut(cookies);
  return redirect('/login');
};
