// Plain-language description of each staff role, used on the home page, the help page and the invite form.
export const ROLES = {
  manager: {
    icon: '🛏️', name: 'Shelter manager', who: 'Runs the front desk of one shelter',
    can: ['Set free beds with −, + or Full, then Save', 'Open or close check-in, with a reason', 'Click "Update status" when nothing changed, so visitors see a recent check', 'Answer when your admin asks about a visitor report', 'Edit details such as rules, meals and directions'],
    cant: ['See or change any shelter but your own', 'Change the address or who the shelter serves (your admin does that)', 'Approve locations, invite people or close reports'],
  },
  admin: {
    icon: '🏢', name: 'Organization admin', who: 'The one person responsible for an organization',
    can: ['Add locations and approve them so they become public', 'Set capacity (total beds or rooms) per group', 'Invite managers, choose one manager for each shelter, remove access', 'See every bed update, who made it and when', 'Handle wrong-information reports: ask the manager, fix the listing, close', 'See the activity log', 'Print door posters'],
    cant: ['Change bed counts or check-in status. Only managers do, so every number comes from the front desk.'],
  },
  developer: {
    icon: '🛠️', name: 'Developer', who: 'The ShelterTonight platform team',
    can: ['Review organization applications and record what was checked', 'Approve, reject, suspend or close an organization', 'Replace an organization\'s admin', 'See anonymous search gaps', 'Restage demo update times'],
    cant: ['Edit any organization\'s shelters, staff or bed counts'],
  },
  api: {
    icon: '🔑', name: 'API account', who: 'For people who build apps with shelter data',
    can: ['Create up to 5 API keys', 'Read the same shelter details visitors see', 'Revoke a key at any time'],
    cant: ['See or change anything inside an organization', 'Change a shelter or a bed count'],
  },
} as const;
export type RoleKey = keyof typeof ROLES;

/** Who gets in, and with which email. Shown on /request-access. */
export const ACCESS = [
  { name: 'Organization admin', scope: 'One organization and all its shelters.',
    email: 'Your own work email, on your organization\'s domain if it has one. The email that sends the request is the admin sign-in.',
    how: 'Send a request. ShelterTonight checks the organization and approves it.', href: '/signup?for=organization', action: 'Request access' },
  { name: 'Shelter manager', scope: 'One shelter: its free beds and check-in.',
    email: 'Exactly the address your admin invited. Another address will show nothing.',
    how: 'No request needed. Ask your admin to invite you, then open the link in the email we send.', href: '/signup', action: 'I was invited' },
  { name: 'ShelterTonight developer', scope: 'The platform: checks and approves organizations. Cannot change a shelter or a bed count.',
    email: 'A platform team address, not tied to any organization.',
    how: 'Added directly by the people who run ShelterTonight. It cannot be requested here.', href: '', action: '' },
  { name: 'API account', scope: 'API keys to read shelter data in your own app. Nothing inside an organization.',
    email: 'Any address that is not used by a manager, admin or developer.',
    how: 'No approval needed. Sign up, confirm your email and create a key.', href: '/signup?for=api', action: 'Create an API account' },
];
