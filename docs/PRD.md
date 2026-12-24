# ShelterSafe: Product Requirements Document

> **Planning document, written on 22 December 2026 before the build.** It is kept unedited as a record. For what exists now,
> see the [README](../README.md) and the [evidence guide](JUDGING.md). Added since: live weather alerts, a public two-sided demo, and one manager per shelter.

**Owner:** Ganpati Kumar Sah
**Version:** 1.0, 22 December 2026
**Status:** Draft for build
**Target:** AWS "Amplify Your Ideas" hackathon, social good category

## 1. Overview

ShelterSafe is a very light website that helps people experiencing homelessness in the United States find a nearby shelter bed. A visitor chooses who needs a bed, shares or types a location, and sees suitable shelters with the closest first. Each listing shows free beds, how recently the count was updated, entry rules and how to get there.

Approved organizations, such as NGOs, government agencies and faith groups, manage their own listings. Developers verify each organization. Organization admins approve locations. Only shelter managers update bed counts and status, and admins can see those updates.

"ShelterSafe" is a working title. Women's Shelters Canada already uses it for a shelter map, so the name must change before a public launch.

## 2. Problem

A person looking for a bed may walk to a shelter and find it full, closed for intake, or unable to accept them. Each wasted trip costs time, energy, bus fare and safety. Many also depend on old phones, weak signal, limited data and short battery life. Information that exists is often scattered, out of date or buried in heavy websites.

The product must answer one question quickly: **where can I try to sleep tonight, and will they let me in?**

## 3. Goals and non-goals

### 3.1 Goals

- Let a first-time visitor find a suitable shelter in under 60 seconds.
- Work well on old, low-end phones over slow connections.
- Show honestly how fresh each bed count is.
- Let a shelter manager update a count in under 30 seconds.
- Keep each organization's data separate.
- Work anywhere in the US where an approved organization lists shelters.
- Make it easy to ask another person for help.

### 3.2 Non-goals

- Listing domestic violence shelters or any confidential location. A hotline is shown instead.
- Reserving or guaranteeing a bed.
- Case management, medical records or client files.
- Visitor accounts, ratings or reviews.
- Payments, donations or advertising.
- A native mobile app.

### 3.3 Design principles

1. Function before decoration, while still looking calm and well made.
2. One main action on each screen.
3. Never show a guess as a fact.
4. Never leave the visitor at a dead end.
5. Collect as little personal data as possible.

## 4. Users

| User | Situation | Main need |
|---|---|---|
| Man seeking shelter | Low battery, maybe no ID | Nearby places that accept him |
| Woman seeking shelter | Concerned about safety, may have a pet | Women's spaces and clear rules |
| Parent with children | Needs the family kept together | Family space and intake hours |
| Helper | Passer-by, volunteer or librarian | A fast search and easy sharing |
| Shelter manager | Busy at the front desk | One-tap updates of beds and status |
| Organization admin | Accountable, with little spare time | Control of locations and staff, and a view of updates |
| Developer | Runs the platform | Verification and suspension tools |

## 5. Key user journeys

**Finding a bed.** Maria, a fictional user, finds her usual shelter full. She scans the QR code on the poster at its entrance. The page lists nearby women's shelters without asking for her location. One accepts pets and was updated 20 minutes ago. She taps Call, confirms the bed and follows the landmark directions.

**Borrowing a phone.** A man without a working phone asks a passer-by for help, using the short web address from a poster. The helper opens the site, chooses Men, types the ZIP code and reads out the closest options.

**Updating beds.** A manager signs in, sees only assigned shelters, taps the minus button twice and closes the page. The public list shows the new count and time, and the organization admin can see who made the change.

**Joining.** An agency submits its details. A developer checks them and calls a public number. After approval, the first admin adds locations, approves them and invites managers.

### 5.1 User stories and acceptance criteria

| Story | Accepted when |
|---|---|
| As a visitor, I want to search without an account so I can get help quickly | No sign-up, name or phone number is requested at any step |
| As a visitor without GPS, I want to type a ZIP code | A valid ZIP code returns nearby results; an invalid one shows a plain correction message |
| As a woman with a pet, I want to see where both of us can go | The pet filter shows only shelters that state they accept pets |
| As a parent, I want to know whether my family can stay together | Family results show space for families and any age limits on children |
| As a helper, I want to pass on the details | Sharing sends the name, address, phone and update time |
| As a manager, I want to update a count while busy | A signed-in manager can change it with one tap and undo a mistake |
| As an admin, I want to see updates without making them | Counts, status, update time and manager are visible, with no edit buttons |
| As an admin, I want to control what appears | A proposed location stays hidden until approved |
| As a developer, I want to stop a bad actor quickly | Suspension removes all of an organization's listings from search and maps |

### 5.2 Screens

**Public screens**

1. **Home:** emergency bar, three large choices, location button, ZIP box and language switch.
2. **Results:** filters and shelter cards, with a clear switch between list and map.
3. **Details:** entry rules, travel directions, what to bring and the report link.
4. **Map:** filtered results, loaded only on request.
5. **Ask for help:** one large message and a share button.
6. **Emergency and basics:** help lines, weather sites and nearby services.

**Signed-in screens**

1. **My shelters (manager):** counts, status, last update and large update buttons.
2. **Updates overview (admin, view only):** every shelter's count, status, last update and manager.
3. **Locations:** add, edit and approve places.
4. **Team:** invite managers and assign shelters.
5. **Inbox:** wrong-information reports and arrival notices.
6. **Organization:** profile and service area.
7. **Developer review:** applications, checks and suspensions.

## 6. Functional requirements: public site

Priority: **P0** is required for the first release, **P1** is added if time allows, and **P2** follows once the website is stable.

### 6.1 Search

| ID | Requirement | Priority |
|---|---|---|
| S1 | Offer three large choices: Men, Women, Families with children | P0 |
| S2 | Offer "Use my location" as an optional action | P0 |
| S3 | Accept a ZIP code or city as typed input | P0 |
| S4 | ZIP search works without JavaScript | P0 |
| S5 | Never store a visitor's exact location | P0 |
| S6 | Filters: open for check-in now, no ID needed, pet, wheelchair access | P0 |
| S7 | Filters for youth and veterans | P0 |
| S8 | English and Spanish | P0 |

If location permission is refused or fails, the page keeps the typed-location box visible and explains what to do in one sentence.

### 6.2 List view

The list is the default view, sorted by straight-line distance with the closest first. Each card shows:

- shelter and organization name
- approximate distance, labeled as straight-line
- beds or family rooms free, or "Full"
- freshness label and last-updated time
- open, closed or "Closing soon" for intake
- address, nearest landmark and bus route
- short written directions
- Call and Directions buttons

A "More details" link opens the full record. When a shelter is full or closed, the next two nearest suitable shelters appear automatically under "Full? Try these".

### 6.3 Map view

The visitor switches to the map by choosing it. Map code and tiles load only then, so list users do not pay the data cost. Pins show the same filtered results, and tapping a pin opens a short card. If the map fails, the page returns to the list with a plain message.

### 6.4 Shelter details

| Group | Fields |
|---|---|
| Entry | Check-in hours, check-out time, ID or referral, cost, age limits |
| Stay | Maximum length, curfew, meals, showers, bag limits, main rules |
| Access | Children, pets, wheelchair access, languages |
| Travel | Landmark, bus stop, bus route, free ride if offered |
| Preparation | A "What to bring" checklist |
| Trust | Organization, last update, "Report wrong information" link |

Missing information reads "Not provided. Please call." It is never filled by assumption.

### 6.5 Emergency and nearby help

- Every page has a tap-to-call bar: **911** for immediate danger, **988** for a mental health crisis, **211** for local services, and the **National Domestic Violence Hotline, 1-800-799-7233** (or text START to 88788).
- Youth results show the National Runaway Safeline, 1-800-786-2929.
- Veteran results show the homeless veterans line, 1-877-424-3838.
- Organizations can add free meals, showers, toilets, water, phone charging and Wi-Fi points (P1).
- Severe weather mode shows a banner and warming, cooling or overflow sites (P1).

### 6.6 Asking for help

- **Show this to someone:** a high-contrast screen reading "Can you help me find a shelter tonight?" (P0).
- **Share:** send shelter details by text or the phone's share menu, with a plain link as fallback (P0).
- **Entrance poster:** each participating shelter displays a poster with the short web address, QR code and emergency numbers (P0).

Each QR code carries the shelter's ID, so results start from that shelter. No visitor identity is included. If the shelter leaves the platform, the old link still shows nearby alternatives.

### 6.7 Feedback and arrival notice

A report link lets anyone flag wrong information by choosing a reason: full, closed, wrong address, wrong rules or other. The shelter manager is notified, and the organization admin can see the report. A report never changes a listing by itself (P0).

"I'm on my way" sends the shelter an anonymous arrival notice with group and number of people. The screen clearly states that no bed is held. Notices expire after two hours (P1).

### 6.8 No-result state

When nothing suitable is listed, the page says so plainly. It shows 211, any overflow site and the nearest places to call. It also records an anonymous search gap.

## 7. Functional requirements: organizations

### 7.1 Application and verification

An organization submits:

- legal name, type and official website
- headquarters address and service area
- logo, public phone and email
- main and backup contacts
- proof of legitimacy
- agreement to keep data current, avoid confidential locations and display posters

US nonprofits can be checked by tax ID in the IRS Tax Exempt Organization Search. Government agencies should apply from an official email address. A developer also calls a publicly listed number.

States are: submitted, checking, approved, rejected, suspended and closed. Rejections include a reason. The system records who checked what and when. Approval is reviewed yearly or after serious complaints.

### 7.2 Roles and permissions

| Action | Developer | Org admin | Shelter manager | Visitor |
|---|---|---|---|---|
| Approve or suspend organizations | Yes | No | No | No |
| Appoint first admin | Yes | No | No | No |
| Edit organization profile | No | Yes | No | No |
| Invite or remove managers | No | Yes | No | No |
| Propose a location | No | Yes | Yes | No |
| Approve or remove a location | No | Yes | No | No |
| Update beds and status | No | No | Assigned only | No |
| See updates and history | No | All its shelters | Assigned only | No |
| Search shelters | Yes | Yes | Yes | Yes |

Suspending an organization hides all its listings immediately. Each organization must keep at least one active admin. Each shelter should have at least two managers, so one can update when the other is off duty. Removing a manager ends access at once.

### 7.3 Locations

A location stores name, address, map point, time zone, landmark, directions, phone, groups served, capacity by group, daily hours, holiday changes and all details in section 6.4. It stays hidden until an admin approves it. Changes to the address or groups served need admin approval again. Other edits are published immediately and logged.

### 7.4 Dashboard

The dashboard is separate from the public site. It can be richer and more modern, but must still work on a phone.

| ID | Requirement | Priority |
|---|---|---|
| D1 | Secure sign-in and role-based pages | P0 |
| D2 | Manager: one-tap +, − and Full buttons for each group, plus open or closed status | P0 |
| D3 | Manager: "Confirm no change" button to refresh the timestamp | P0 |
| D4 | Admin: view-only list of counts, status, update time and manager | P0 |
| D5 | Location proposal and approval queue | P0 |
| D6 | Staff invitations and removal | P0 |
| D7 | Wrong-information reports: managers act, admins can view | P0 |
| D8 | Email reminder to the manager when a count gets old | P1 |
| D9 | Spreadsheet (CSV) upload with row-by-row error messages | P1 |
| D10 | Severe weather switch | P1 |
| D11 | Arrival notices to shelter managers | P1 |
| D12 | Search-gap summary by broad area and need | P1 |

Uploaded locations follow the same approval rule as manually added ones.

## 8. Text and phone access

These are P2 features for people without smartphones or internet.

- **Text:** send a ZIP code and receive up to three nearby shelters. Follow-up words choose men, women or families. STOP and HELP are honored.
- **Voice:** a phone line with a short menu reads the same information and offers to repeat it.

Both use the same data and freshness rules as the website and include emergency numbers. US toll-free text registration can take up to 15 business days, so neither is promised for the hackathon.

## 9. Business rules

### 9.1 Freshness

| Age of count | Public display |
|---|---|
| Under 2 hours | Number shown as "Confirmed" |
| 2 to 12 hours | Number shown with "Call first" |
| Over 12 hours | Number hidden, "Call to check" shown |

These are starting values. Participating shelters should review them.

### 9.2 Availability

- A count cannot go below zero or above capacity without an admin changing capacity.
- "Full" sets the count to zero.
- Family space may be counted as rooms, and the unit is always shown.
- "Open for check-in" uses the shelter's local time, including hours that cross midnight.
- Simultaneous edits show a warning before one overwrites another.

### 9.3 Eligibility

Each shelter states whom it accepts, including its policy on gender and age. ShelterSafe displays that policy and does not decide eligibility. Mixed shelters appear under every group they serve.

### 9.4 Edge cases

| Situation | Expected behavior |
|---|---|
| Location is refused | Keep the ZIP box and explain in one sentence |
| No shelter within a reasonable distance | Show the nearest ones with their distance, plus 211 |
| All nearby shelters are full | Say so, then show overflow sites and numbers to call |
| Intake closes while the visitor is travelling | Show the closing time and a "Closing soon" warning beforehand |
| A shelter is temporarily closed | Mark it closed with a reason and suggest alternatives |
| Manager loses connection while saving | Show that the update was not saved and offer to retry |
| The same report is sent many times | Group duplicates and limit the rate |
| No manager is available to update | The count ages and is then hidden; the admin sees the overdue shelter and can assign another manager |
| Organization has no active admin | Block removal of the last admin until another is appointed |
| A CSV file contains bad rows | Import nothing from those rows and list each error |
| A scanned poster points to a removed shelter | Show nearby alternatives, not an error page |

## 10. Data model

| Entity | Main fields |
|---|---|
| Organization | id, legal name, type, status, profile, contacts |
| Membership | user, organization, role, active flag |
| Assignment | manager, shelter |
| Shelter | organization, address, coordinates, time zone, rules, approval status |
| Hours | shelter, day, intake start and end, exceptions |
| Availability | shelter, group, free count, unit, updated at, updated by |
| Report | shelter, reason, time, resolution |
| Arrival notice | shelter, group, party size, expiry |
| Nearby service | type, location, hours, approving organization |
| Weather event | organization, sites, start, end |
| Search gap | broad area, group, filters, time |
| Audit entry | actor, action, record, time |

Search gaps hold no name, phone number or precise coordinates.

## 11. Non-functional requirements

### 11.1 Performance

- First page under 50 KB transferred.
- Server performs searching, filtering and sorting.
- No web fonts, animations, advertising or trackers.
- Test on at least one old Android phone and with slow-network throttling.
- Measure the delay after the database has been idle, and show a clear loading state.

Very old phones may not support current secure connections. This limit must be stated and tested, not hidden.

### 11.2 Interface and accessibility

- One column, system fonts, one accent color and generous spacing.
- Large tap targets and a large-text button.
- Icons always appear beside words.
- Status never relies on color alone.
- Aim for WCAG 2.2 level AA, with keyboard and screen reader checks.

### 11.3 Security

- The server checks role and organization on every request.
- Row level security is enabled on every table.
- Strong passwords, with two-step verification where supported.
- Rate limits on sign-in, reports and arrival notices.
- Uploads limited to small image and CSV files, with validation.
- Secrets stay out of the GitHub repository.
- Backups are taken and a restore is practised.

### 11.4 Privacy

Visitors need no account and give no name. Location is used to answer the search and is kept out of logs where the platform allows. Reports, notices and phone numbers are deleted on a published schedule. A privacy policy, terms and organization agreement are required before real use, with qualified legal review.

### 11.5 Reliability

If the backend is unavailable or its allowance is exhausted, a static page still shows emergency numbers and shelter phone numbers, without bed counts.

## 12. Architecture

| Layer | Proposed choice |
|---|---|
| Hosting | The new AWS Amplify, Basic plan |
| Public site | Astro with server rendering (confirm support first) |
| Dashboard | A modern web interface in the same project |
| Sign-in | Amplify's managed Better Auth |
| Database | Amplify's serverless PostgreSQL |
| Data access | Server functions and the PostgREST-compatible API |
| Distance | Straight-line calculation on the server |
| ZIP lookup | Stored US ZIP-to-coordinate table |
| Map | Light map library, loaded on request |
| Email, text, voice | AWS messaging and contact services, billed separately |

Use separate preview and production databases so test records never reach the public.

## 13. Release plan

| Dates | Deliverable |
|---|---|
| 23–27 Dec | Install the Amplify skill, save proof, contact shelters, request email and text access |
| 28 Dec–3 Jan | Sign-in, roles, approval, locations, bed buttons |
| 4–8 Jan | List, map, filters, emergency bar, backup shelters, reports, poster |
| 9–11 Jan | Testing, then P1 features if the core is stable |
| 12–14 Jan | README, video, article and submission |

The deadline is 15 January 2027 at 11:59 PM PST.

### Release criteria

- All P0 requirements pass.
- One test organization cannot read or change another's private data.
- An unapproved location never appears publicly.
- An organization admin can see bed counts and status but cannot change them, even by a direct request to the server.
- Old counts change label and then hide correctly.
- The live link, ZIP search and Call buttons work on a real phone.
- Sample data is clearly labeled as a demo.

## 14. Success measures

| Measure | Target |
|---|---|
| Time for a tester to find a suitable shelter | Under 60 seconds |
| Manager bed update | Under 30 seconds |
| First page weight | Under 50 KB |
| Counts under 2 hours old during intake | At least 80% in a pilot |
| Shelters or outreach workers giving feedback | At least one before submission |

## 15. Risks and open questions

| Risk | Response |
|---|---|
| Shelters do not update | One-tap buttons, backup managers, reminders, honest labels |
| Fake organization | Manual verification and phone call |
| Scope too large | Finish P0 before anything else |
| Wrong information causes a wasted trip | Call button, freshness rules, reports |
| Similar products exist | Focus on entry rules, old phones and assisted use |

Open questions:

1. Which city will be the pilot?
2. Which shelter or outreach group will test it?
3. What freshness limits do shelters consider realistic?
4. Who handles verification and complaints after the hackathon?
5. What will the final product name be?
