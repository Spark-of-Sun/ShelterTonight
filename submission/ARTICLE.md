<!-- DRAFT in your voice for the AWS Amplify your Ideas Competition. Correct anything untrue. Fill every [BRACKET], then delete this comment. -->
# A bed count is only as good as the person behind it

**Category:** Social good, #social-good
**Live app:** [LIVE URL] · **Try both sides, no account:** [LIVE URL]/demo
**Code:** https://github.com/Spark-of-Sun/ShelterTonight · **Video:** [VIDEO URL]

Picture a woman at 9 PM with a borrowed phone. A website says a shelter has two free beds, so she walks 25 minutes. The beds are gone. The number was from this morning, and nobody had changed it.

Bed finders already exist in some US cities, and they answer "where are the beds?". I built ShelterTonight around the next question: "who says so, and when did they last check?"

## The problem, and why it matters

HUD's January 2026 count found [698,425 people experiencing homelessness](https://wrenews.com/hud-2026-homelessness-count-698425-down-6-percent/) in the US on one night. For any one of them, a wrong door costs a walk, a bus fare and perhaps the last place still open.

## What I built

You choose who needs a bed and type a ZIP code. ShelterTonight lists the nearest shelters with free beds, how old each count is, and when each door closes. If a place is full, it points to the next two that are not. There is no account and no stored location.

At the shelter, one manager looks after one shelter, on one screen with three large buttons: minus, plus and Full. Nothing reaches visitors until they press Save. Counts age in public. For four hours they say Confirmed, then Call first, and after 24 hours the number disappears.

**You can play both sides at [LIVE URL]/demo.** Mark the first shelter full and watch the visitor's phone change.

The site has two modes. Live shows only real, approved shelters, and none has joined yet. Demo shows sample shelters and says so on every page. For the hackathon the site opens in Demo. The weather alerts are real, live from the National Weather Service.

## How it works on AWS Amplify

One deploy to the new AWS Amplify creates the website, a serverless PostgreSQL database and staff sign-in. I installed the AWS Amplify skill from the AWS Agent Toolkit and built with an AI coding agent that loaded it. The skill changed real decisions. For example, it told us that Amplify Gen 3 has no scheduled jobs, so the sample data refreshes itself when someone searches.

The database is the guard. Bed counts have no write permission at all. They change only through a function that checks you are that shelter's one manager. Even that organization's admin is refused. A script tests 35 of these rules as real users.

Pages work without JavaScript, and the home page is under 5 KB compressed, because old phones matter here. An automatic check fails if it ever passes 50 KB unpacked.

## My "aha" moment

[CHECK THIS IS TRUE FOR YOU] My first version let several managers share several shelters. It looked flexible. Then I saw the problem: when everyone can update a number, nobody has to.

So I made it strict. One shelter has one manager. One manager has one shelter. They sign in and land on a single screen with their shelter's name on it. The rule sits in the database, not just in the buttons, so there is always exactly one person to ask. The admin can choose someone else in seconds, but cannot touch the number.

## A tip for other builders

Test your project as a stranger would, from an empty database and several days later. Mine failed both ways. The setup guide promised demo accounts that did not exist, and every bed count had vanished because my own freshness rule had hidden them.

One Amplify detail: if your migrations create their own schema, `aws amplifygen3 local reset` can fail. Use `local destroy` and then `local run`. This deletes your local data.

## What I learned, and what I would do differently

The code was the easier half. The hard half is a busy front desk keeping counts current. Next time I would talk to shelter staff before writing any code. [IF TRUE: I showed the demo to ____, who said "____". Three people found an open bed in ____ seconds on average.]

One manager per shelter also has a cost: when they are off, the admin has to choose someone else. A pilot will show whether that holds up on a real night.

## What it costs to run

**$0 a month.** Hosting, database and sign-in fit the free AWS Amplify Basic plan. Weather alerts and map tiles are free public services. A custom domain is optional, about $10 to $20 a year.

If you know a shelter or outreach team that would try it, please leave a comment.

#social-good
