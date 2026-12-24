# ShelterSafe: Project Report

> **Planning document, written on 22 December 2026 before the build.** It is kept unedited as a record. For what exists now,
> see the [README](../README.md) and the [evidence guide](JUDGING.md).

**Finding a bed tonight, even on an old phone**
Ganpati Kumar Sah · December 2026

## Executive summary

ShelterSafe is a proposed lightweight website that helps homeless men, women and families in the United States find a nearby shelter. It shows free beds, the age of that information, entry rules and directions. Approved organizations maintain their own listings.

The website is technically feasible. The harder problem is keeping bed counts accurate, which depends on shelters updating them. Live bed finders also already exist, so a list of free beds alone is not original. ShelterSafe's case rests on combining clear entry rules, honest update times, support for old phones and easy help from another person. The recommendation is to build a small, reliable version and test it with at least one shelter or outreach worker.

## The problem

HUD's January 2026 point-in-time count found 698,425 people experiencing homelessness on one night, 6.3% fewer than in 2025. The number remains very large, and a one-night count does not capture everyone. The 2025 count found 266,320 people living unsheltered.

For one person, the problem is practical. A shelter may be full, past its intake time, limited to another group or closed to pets. It may require identification or a referral. Learning this at the door costs a walk, a bus fare and perhaps the last chance to get inside that night.

Access to information is also uneven. Many people have cheap or old phones, little data and few places to charge. A heavy site with large images and automatic maps can fail exactly when it is needed.

## Research findings

**Availability data is the weak point.** A 2023 Los Angeles audit found the city's bed reservation system unreliable enough that staff depended on daily emails. Software cannot correct a count that nobody enters. Updating must take seconds, and old data must be labeled.

**Phone access varies.** One study of adults moving into supportive housing found that 94% owned a cell phone and more than half owned a smartphone. A study of homeless people over 50 in Oakland found that many had only basic phones. Both studies are several years old and cover particular groups, but they support a light website with other routes to the same information.

**The national picture is fragmented.** 211 and HUD's Find Shelter tool help people locate providers, but they are not a nationwide list of confirmed free beds. Earlier research for this project found live bed finders only at local level. That search was not exhaustive.

## Existing solutions

| Service | What it offers | Lesson |
|---|---|---|
| Fresno Bed Finder | Public bed list and restrictions, updated by providers | The core idea works locally |
| Shelter Oakland, Michigan | Live availability and bed applications | Committed shelters matter |
| Humboldt County hub | Emergency shelter and bed updates | Weather response is important |
| Shelter Ready, San Diego | Bed finding and booking for outreach workers | Helpers are key users |
| ShelterBridge | Phone app with resources and availability | A website avoids installation |
| Finding A Bed Tonight | Open-source live search and bed holds | These features are not new |
| 211 | Referral by phone and online | Use it as the fallback |

The competitor details come from earlier desk research and should be checked again before publication.

ShelterSafe should not claim to be the first. Its intended difference is a focused combination:

- a very small public site built for old phones
- entry rules shown before someone makes the journey
- counts that visibly become less certain with age
- posters at shelter doors that lead people to alternatives
- screens designed for asking another person for help
- one platform that many verified organizations can join

The name also needs to change. Women's Shelters Canada already runs ShelterSafe.ca, a shelter map for women facing violence.

## Proposed solution

### For visitors

A visitor chooses Men, Women or Families with children, then shares a location or types a ZIP code or city. A list shows suitable shelters with the closest first, and a map is available on request. Each listing includes beds free, update time, organization, phone, address, nearest landmark, directions, check-in times and key rules.

Filters cover open intake, ID, pets, wheelchair access, youth and veterans. If a shelter is full, the next two suitable places appear. Emergency numbers stay at the top of every page: 911, 988, 211 and the National Domestic Violence Hotline at 1-800-799-7233.

Domestic violence shelters are not listed, because their locations are often confidential.

Someone without a working phone can ask a passer-by to open the site. A short web address, a "Can you help me find a shelter tonight?" screen and QR posters support this.

### For organizations

NGOs, government agencies, faith groups and community organizations apply with their legal details, website, headquarters, contacts and proof of legitimacy. Developers verify them and appoint the first administrator. Admins approve every new location. Shelter managers update only their assigned shelters, using large plus, minus and Full buttons in a separate dashboard. Only they change bed counts and status. Admins, who have less time to spare, can see the updates but do not make them. Each shelter should have at least two managers to cover time off.

### Later additions

Email reminders, severe weather mode, meal and charging points, spreadsheet upload, arrival notices and counts of unsuccessful searches can follow the core. Text and telephone access would serve people without smartphones once the website is stable.

## Feasibility

| Area | Assessment | Reason |
|---|---|---|
| Technology | Good | Search, sign-in and updates are established patterns |
| Time | Tight | 24 days remain from 22 December to 15 January |
| Data | Difficult | Shelters must join and keep updating |
| Originality | Moderate to weak | Bed finders already exist |
| Impact | Promising, unproven | Needs testing with real users or helpers |

The new AWS Amplify, announced on 30 November 2026, combines hosting, serverless PostgreSQL, Better Auth sign-in and a PostgREST-compatible data API. This suits a system with organizations, roles and frequently changing records.

The server will search and sort, then send simple pages. The first page targets less than 50 KB, ZIP search should work without JavaScript, and map code loads only when chosen. These are targets to test, not results. An idle database sleeps and wakes within seconds, so the first request delay should be measured.

The main technical risk is one organization seeing or changing another's data. Server permission checks, row level security and tests with two sample organizations are essential.

"Works anywhere" needs care. The platform can accept approved organizations across the US, but it shows beds only where they participate. Elsewhere it should direct visitors to 211. A single pilot city gives the clearest test.

## Market and funding

People seeking shelter should never pay. Possible later supporters include cities, counties, Continuums of Care, foundations and nonprofits. Public purchasing and grants are likely to be slow, and no revenue is assumed. Before asking for funding, the project should show that shelters actually update it and that visitors or helpers find it useful.

## Expected impact and how to measure it

The intended benefit is fewer wasted journeys. That cannot be claimed from a hackathon demonstration, so early measures should be modest and observable.

First, ask testers to find a suitable shelter from a given starting point and time how long it takes, with a target under 60 seconds. Watch where they hesitate, especially on the choice buttons, entry rules and freshness labels. Second, time a manager changing a count, with a target under 30 seconds. Third, check the first page's size and loading time on a real older phone over a slow connection.

In a pilot, record how many counts are under two hours old during intake hours. Ask shelter staff whether callers arrive better informed or call less often, and ask outreach workers whether they would use it again. The anonymous count of searches without a suitable result can show where a group, such as people with pets, has few options. It shows searches, not the number of people in need, and should be reported that way.

Stop or change course if shelters cannot keep information current. In that case, ShelterSafe could still work as a clear directory of entry rules and phone numbers.

## Safety, privacy and ethics

Visitors need no account and are not asked for names or stories. Location is optional and not stored. Only addresses a shelter agrees to publish appear. The site never promises a bed, and an arrival notice states that nothing is reserved.

Fake organizations are addressed through document checks and a call to a public number. Reports of wrong information alert the organization but do not change listings automatically. Sample records must be clearly marked. A public launch also needs a privacy policy, terms of use, organization agreements, accessibility testing and qualified legal advice.

There is also a fairness issue. A listing platform may favor organizations with more staff to keep it updated. Very fast updating and help with onboarding can reduce that gap.

## Costs

| Item | Expected cost |
|---|---|
| Amplify Basic | $0, with 1 GB database per backend and 100 GB data transfer |
| Custom domain | Optional, about $10–20 a year |
| Email | Roughly $0.10–0.16 per 1,000 |
| US toll-free text number | About $2 a month, before message and carrier fees |
| Voice line and map | To be priced after choosing services |

The Amplify figures were checked against recent reporting on AWS pricing. Other figures are planning estimates and need confirmation. The plan price does not cover other AWS services. Spending alerts should be set for anything billed separately, and the organizers should be asked how those services fit the free-tier requirement.

## Hackathon fit and plan

ShelterSafe fits the social good category, which covers measurable improvement for underserved communities in health, education or climate resilience. Severe weather mode and safe access to shelter support that case.

The entry needs proof that the Amplify skill from the AWS Agent Toolkit was installed and used, deployment on the Amplify free tier, a working public URL, a GitHub repository, a video under three minutes, an article of at least 500 words including running costs, one category tag and original work.

| Criterion (25% each) | How ShelterSafe responds |
|---|---|
| Technical innovation and originality | Age-aware counts, door posters, tenant isolation |
| Craft and execution | Small clean pages, error handling, clear README |
| Usefulness and impact | One named user journey and a real tester |
| Creativity and storytelling | A borrowed-phone story shown end to end |

The video can follow a fictional woman with a dog who finds her usual shelter full. A passer-by helps her scan the poster, choose another and call. A manager then updates a count and the public list changes.

| Dates | Work |
|---|---|
| 23–27 December | Set up proof of skill use, contact shelters and apply for message access |
| 28 December–3 January | Accounts, roles, approvals and bed updates |
| 4–8 January | Search, list, map, filters, emergency help and posters |
| 9–11 January | Testing and optional features |
| 12–14 January | Video, article and submission |

The deadline is 15 January at 11:59 PM PST, which is 16 January at 1:29 PM in India. Entrants must be at least 18. Some countries are excluded, and the list was not readable during research, so eligibility must be checked on the Rules tab.

## Risks

| Risk | Likelihood | Mitigation |
|---|---|---|
| No shelter responds during holidays | High | Contact several, include outreach groups, label demo data |
| Too many features | High | Complete the core first; postpone text and voice |
| Stale counts | High | Backup managers, freshness labels, reminders and Call buttons |
| Data leak between organizations | Medium | Access rules and two-organization tests |
| Old phone cannot connect | Medium | Real-device testing and later text access |

## Conclusion and next steps

ShelterSafe addresses a real and urgent difficulty, but its success depends on trust. A small service with accurate information is more useful than a large one with old counts. Build sign-in, approval, updating, search and emergency help first.

This week:

1. Read the hackathon rules and confirm eligibility.
2. Install the Amplify skill and record proof before writing code.
3. Choose a pilot city and contact five to ten shelters or outreach groups.
4. Ask how they track open beds and whether they would update daily.
5. Choose a new name.

If no organization responds, submit an honest demonstration with sample data and make no claim of real-world impact.

## Sources

- [Amplify Your Ideas hackathon page](https://builder.aws.com/build/hackathons/f6996585-e410-3e91-911c-cffaf779e7ae/amplify-your-ideas)
- [InfoQ: AWS relaunches Amplify](https://www.infoq.com/news/2026/12/aws-amplify-relaunch-postgres/)
- [HUD 2026 count, reported by Wrenews](https://wrenews.com/hud-2026-homelessness-count-698425-down-6-percent/)
- [HUD 2025 assessment, reported by Contra Costa News](https://contracosta.news/2026/06/01/hud-releases-2025-annual-homelessness-assessment-report-to-congress/)
- [FOX LA: Los Angeles shelter bed data](https://www.foxla.com/news/finding-shelter-beds-and-interim-housing-difficult-los-angeles-city-controller)
- [PubMed: phone ownership study](https://pubmed.ncbi.nlm.nih.gov/31097900/)
- [UCSF: phone access among older homeless adults](https://www.ucsf.edu/news/2018/12/412476/cell-phones-without-annual-plans-offer-limited-help-homeless-people)
- [Finding A Bed Tonight](https://findabed.org/)
- [ShelterSafe.ca](https://sheltersafe.ca/about/)
- [AWS: toll-free number registration](https://docs.aws.amazon.com/id_id/sns/latest/dg/channels-sms-originating-identities-tfn.html)
