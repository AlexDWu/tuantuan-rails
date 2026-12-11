---
status: accepted
---

# New Hauls are copied from old ones; the catalog builds itself from history

Most weeks a Hauler offers mostly the same Products as the week before, but some Products drop out for a few weeks and then come back. So a new Haul starts as a copy of a previous one, with Products, Sizes, prices and photos, and then the Hauler edits it. When adding a Product, the Hauler can search everything they have ever offered and bring an old Product back with its photo and last price. There is no catalog the Hauler has to maintain: it's built from Hauls they've already run. Each copied Product remembers which Product it came from, so we can follow a Product across Hauls, for example to see how many boxes of lychees sold this year.

## Considered Options

- **A catalog the Hauler maintains** (usual Products, usual prices, picked from each week): only worth it if Haulers want to manage the list (retire Products, set usual prices, group them into categories). Nobody has asked for that yet.
- **Copy the last Haul only**: loses Products that skipped a week.

## Consequences

- Copying a Haul or bringing back an old Product re-attaches the same photos rather than duplicating the files.
- Photos must not have prices printed on them, because the price is a separate field and the two would disagree. We're assuming Jenny will switch to plain photos. We haven't confirmed this with her.
