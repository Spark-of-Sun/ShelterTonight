// Wrong-information reports: the admin decides, the manager answers when asked.
export const SAYS: Record<string, [string, string]> = {
  full: ['⛔', 'it was full'], closed: ['🔒', 'it was closed'], wrong_address: ['📍', 'the address is wrong'],
  wrong_rules: ['📋', 'the rules are wrong'], other: ['💬', 'something is wrong'],
};
export const says = (r: any) => `${r.times === 1 ? 'A visitor says' : `${r.times} visitors say`} ${SAYS[r.reason]?.[1] ?? SAYS.other[1]}`;
export const OUTCOME: Record<string, string> = { fixed: 'Listing fixed', correct: 'Listing was right', unclear: 'Could not tell' };
export const ANSWER: Record<string, string> = { fixed: 'It was wrong. I fixed it.', correct: 'I checked. The listing is right.' };

/** A manager gets 2 hours to answer. After that the report comes back to the admin's to-do list. */
const WAIT = 2 * 36e5;
export type Step = 'todo' | 'waiting' | 'done';
export function step(r: any): Step {
  if (r.resolved_at) return 'done';
  return r.asked_at && !r.answered_at && Date.now() - new Date(r.asked_at).getTime() < WAIT ? 'waiting' : 'todo';
}
export const noAnswer = (r: any) => step(r) === 'todo' && !!r.asked_at && !r.answered_at;

/** Answered first (one tap to close), then reports that cost someone a trip, then most visitors, then oldest. */
export function byUrgency(a: any, b: any) {
  const trip = (r: any) => (r.reason === 'full' || r.reason === 'closed' || r.reason === 'wrong_address' ? 1 : 0);
  return Number(!!b.answered_at) - Number(!!a.answered_at) || trip(b) - trip(a) || b.times - a.times || (a.first_at < b.first_at ? -1 : 1);
}
