# Links

Readable links (ADR 0002). Each Hauler has a page at `/<hauler>` listing its open Hauls (open and before the Cutoff). Each Haul has its own link at `/<hauler>/<haul>`, with a link name unique within its Hauler. Renaming a Hauler's or a Haul's link name keeps the old name, and the old link redirects (302) to the current one. Old `/<sqid>` short links redirect to the Haul's readable link. Anyone can open these pages, signed in or not; what a Visitor sees there is in [Joining](./joining.md). A draft Haul's link is a 404 for anyone not on the Crew.

## Sub-features

- `hauler-page`: `/jenny` lists `Farm produce` and `Midweek persimmons`, not the draft or closed Hauls. Each links to its Haul link.
- `haul-link`: `/jenny/farm-produce` shows the order form (`Order by ...`).
- `old-short-link`: `/<sqid>` redirects to `/jenny/farm-produce`.
- `closed-haul`: `/jenny/last-week` says "This Haul is closed", shows Alice’s Order (`Melon, Whole × 1` and its total) under `Your Order`, has no order button, and links to `See Jenny’s Gilroy Haul’s open Hauls`.
- `draft-haul`: `/jenny/next-week` is a 404 for a Customer.
- `haul-link-name`: a Haul made with a blank link name gets one from its name (`Saturday plums` → `saturday-plums`); `join` is refused as reserved.
- `rename`: the Crew changes a Haul's link name on `Edit Haul`; the Owner changes the Hauler's link name on the Hauler's `Edit` page. Old links, including one with both old names, redirect to the current one.

## How to get to it (user POV)

- A Customer taps a link shared in WeChat: `/jenny` or `/jenny/<haul>`, or an old `/<sqid>` link.
- The Crew copies `Haul link` from a Haul's page. The Owner renames from `My Haulers` → the Hauler → `Edit`.

## Driving it with verify-tuantuan

Preconditions: the seed Hauls (see the README table), and a new person for the rename steps (the journey derives a phone number and link names from the time, so the seeded `jenny` names stay unchanged for other journeys).

Steps (`journeys/links.rb`):

- `sign_in_as 'alice'`, `visit '/jenny'`, check the list, `nav 'Farm produce'` and check the URL path.
- Read the sqid with `db("print Haul.find_by!(link_name: 'farm-produce').sqid.to_json")`, `visit "/#{sqid}"`, check the path is `/jenny/farm-produce`.
- `visit '/jenny/last-week'`, check the closed text and Order, then `nav` the open-Hauls link back to `/jenny`.
- `visit '/jenny/next-week'` and expect the 404 text.
- As a new person: create a Hauler, create a Haul with `Link name` `join` (refused), then blank (derived), open it, rename the Haul on `Edit Haul`, then rename the Hauler on its `Edit` page, choosing `Products with prices` so Bob, a Visitor of the new Hauler, can see its Haul.
- `sign_in_as 'bob'` and visit the old Hauler link and the old Hauler + old Haul link; both land on the current link.
- `db` read-back of the Hauler's and Haul's former link names.

## Gotchas

- Sqids come from Haul ids, which differ between runs. Read them with `db`; never hard-code them.
- Redirects are 302, not 301, because a link name can be renamed back and a cached 301 would then loop.
- `/<hauler>` also catches old short links: a name that is neither a current nor a former Hauler link name is tried as a sqid, then 404s.
