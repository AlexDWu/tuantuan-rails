---
status: accepted
---

# Readable links per Hauler and per Haul

Haulers share links in WeChat groups and on social media, where old messages stay around for a long time. A Hauler can also have more than one Haul open at once. So each Hauler gets a permanent page (`/jenny`) that lists their open Hauls, and each Haul gets its own link under it (`/jenny/persimmons-dec-17`) for announcing that Haul. A Haul link keeps working after the Haul closes: it says the Haul is closed and links to the Hauler's page. Links are readable rather than random or secret, because a Customer should be able to tell whose link it is before tapping it, and who can see a Haul is controlled by the Hauler approving Customers, not by hiding the link.

## Considered Options

- **Hauler link only**: never goes stale, but can't point at one specific Haul when several are open, and the page may not match the announcement it was shared with.
- **Haul link only, as a random short code (the original sqid route)**: points at exactly one Haul, but old links lead nowhere useful, nobody can tell whose link it is, and short codes can be guessed.

## Consequences

- Hauler names in links must be unique and can't collide with app routes (`/login`, `/up`, and so on), so we need a list of reserved words.
- Renaming a Hauler or a Haul must not break links people have already shared: old names keep redirecting to the new ones.
