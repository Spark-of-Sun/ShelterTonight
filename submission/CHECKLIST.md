# Submission checklist. Deadline: Jan 15, 2027, 11:59 PM PT = Jan 16, 1:29 PM India time. Aim for Jan 12.

## Ship gate (pass or fail)
- [ ] `aws login`. If `aws` is not found: `export PATH=$HOME/aws/dist:$PATH`
- [ ] Merge: `git checkout main && git merge judge-ready`
- [ ] Preview: `aws amplifygen3 deploy`, then DEPLOYMENT.md steps 5 to 7. All 57 checks must say PASS.
- [ ] Production: DEPLOYMENT.md step 8. Open the URL signed out, on a phone, on mobile data.
- [ ] `git push`. CI is green, and GitHub shows "MIT license" on the repo page.
- [ ] Add the live URL to the README, plus the repo's website field, description and topics.
- [ ] After the hackathon, when real shelters join: set `DEFAULT_MODE` to `live` in `src/lib/site.ts` and deploy.
- [ ] Keep it live until winners are announced (week of Feb 22). Check it every few days: free-plan limits stop the site, they do not bill you.

- [ ] Deploy rarely: builds share the free plan's 5 vCPU-hours a month. Do not add an uptime pinger: it would use up the free database hours.

## Submission
- [ ] You live in an eligible country, are not an Amazon employee, and no family or household member is one (see the Rules)
- [ ] The app has not been published before, and the team is five people or fewer
- [ ] The article is true in your own voice, including the skill paragraph and the "aha" moment
- [ ] Builder Center profile, 18 or over, one entry only
- [ ] Skill proof: `proof/amplify-skill-install.log`. Add a screenshot of the installed skill too.
- [ ] Video: under 3 minutes, public, says the competition name, description starts with #AWSAmplifyCompetition
- [ ] Article: every [BRACKET] filled, 500+ words, tag #social-good, links to app, repo and video

## What would raise the score most (only you can do these)
- [ ] **One real voice.** Show /demo to one shelter worker, outreach volunteer or 211 operator. Quote them with permission.
- [ ] **Time three people** finding an open bed on a phone. Put the real numbers in the article.
- [x] Name decided: ShelterTonight. Optional: rename the GitHub repository and choose a matching domain before the article goes out.
