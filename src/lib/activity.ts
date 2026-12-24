// Turns a log entry into one plain sentence.
const GROUP: Record<string, string> = { men: 'men', women: 'women', families: 'families' };
const REPORT: Record<string, string> = { full: 'full', closed: 'closed', wrong_address: 'wrong address', wrong_rules: 'wrong rules', other: 'something wrong' };
const RESULT: Record<string, string> = { fixed: 'listing fixed', correct: 'listing was right', unclear: 'could not tell' };
const FIELD: Record<string, string> = { id_policy: 'ID rule', zip: 'ZIP code', main_rules: 'rules', bus_stop: 'bus stop', what_to_bring: 'what to bring', hours_note: 'hours note', lat: '', lng: '', slug: '', updated_at: '' };
const fields = (d: any) => [...new Set(Object.keys(d ?? {}).map((k) => FIELD[k] ?? k.replace(/^(serves)_/, 'who it serves: ').replace(/_/g, ' ')).filter(Boolean))].join(', ');

/** [icon, what happened] */
export function sentence(action: string, d: any = {}): [string, string] {
  d ??= {};
  const person = d.name || d.email || 'someone', why = REPORT[d.reason] ?? 'a problem';
  switch (action) {
    case 'beds.count': return ['🛏️', `Free beds for ${GROUP[d.grp] ?? d.grp}: ${d.old ?? '?'} → ${d.new}`];
    case 'beds.confirm': return ['🔄', 'Updated the status, same numbers'];
    case 'beds.status': return d.new === 'closed' ? ['🔒', 'Closed check-in'] : ['🟢', 'Opened check-in'];
    case 'location.proposed': return ['📍', 'Added this shelter'];
    case 'location.approved': return ['🌍', 'Made this shelter public'];
    case 'location.removed': return ['🙈', 'Hid this shelter from visitors'];
    case 'location.edited': return ['✏️', `Edited the listing${fields(d) ? `: ${fields(d)}` : ''}`];
    case 'capacity.set': return ['🔢', d.capacity == null ? `Removed the beds for ${GROUP[d.grp] ?? d.grp}` : `Set the total for ${GROUP[d.grp] ?? d.grp} to ${d.capacity} ${d.unit ?? 'beds'}`];
    case 'member.invited': return ['✉️', `Invited ${person}`];
    case 'member.removed': return ['🚫', `Removed access for ${person}`];
    case 'member.restored': return ['🔓', `Gave access back to ${person}`];
    case 'member.deleted': return ['🗑️', `Deleted ${person} from the team`];
    case 'assignment.added': return ['👤', `Made ${person} the manager`];
    case 'assignment.removed': return ['👤', `Removed ${person} as the manager`];
    case 'admin.handed_over': return ['👑', `Handed the admin role to ${person}`];
    case 'report.asked': return ['🙋', `Asked the manager about a report (${why})`];
    case 'report.answered': return ['💬', `Answered a report (${why}): ${d.result === 'fixed' ? 'it was wrong, fixed' : 'the listing is right'}`];
    case 'report.closed': return ['✅', `Closed a report (${why}): ${RESULT[d.result] ?? 'done'}`];
    case 'report.reopened': return ['↩️', `Reopened a report (${why})`];
    case 'key.created': return ['🔑', `Created the API key “${d.name}”`];
    case 'key.revoked': return ['⛔', `Revoked the API key “${d.name}”`];
    case 'org.applied': return ['📝', 'Requested access for the organization'];
    case 'org.edited': return ['⚙️', 'Edited the organization profile'];
    case 'org.approved': return ['✅', 'Approved the organization'];
    case 'demo.refreshed': return ['🧪', 'Refreshed the sample update times'];
    default: { const x = action.replace(/^org\./, 'Set the organization to ').replace(/[._]/g, ' '); return ['•', x[0].toUpperCase() + x.slice(1) + (d.reason ? `: ${d.reason}` : '')]; }
  }
}
