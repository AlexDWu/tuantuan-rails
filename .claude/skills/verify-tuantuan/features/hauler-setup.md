# Hauler setup

A person starts a Hauler with a name and a link name, and becomes its Owner through a Crew membership (ADR 0005). Link names are unique and can't be one of the app's own route names (ADR 0002). Hauls are created under a Hauler, and only its Crew (so far, just the Owner) can see or manage them. Everyone else gets a plain 404, the same as for a page that doesn't exist.

## Sub-features

- `hauler-create`: `My Haulers` → `New Hauler` → name and link name → the Hauler page says "You’re its Owner" and `Owner: <name>`.
- `hauler-link-reserved`: a link name the app uses (`session`, `haulers`, `up`, ...) is refused with "Link name is reserved".
- `hauler-link-taken`: a link name another Hauler has (`jenny`) is refused with "Link name has already been taken". Case doesn't matter.
- `haul-under-hauler`: the Hauler page → `New Haul` → the Haul page links back to the Hauler, and the Hauler page lists the Haul.
- `crew-only`: someone not on the Crew opening `/haulers/:id` or `/hauls/:id/edit` gets the 404 page.

## How to get to it (user POV)

- `My Haulers` in the footer (also the home page) → `New Hauler`.
- `My Haulers` → a Hauler's name → its page with `New Haul` and its Hauls.

## Driving it with verify-tuantuan

Preconditions:

- A new person, so the "You don’t run a Hauler yet" state shows: `sign_in_as <unique number>, name: 'Mei'`.
- A unique link name and Hauler name (the journey adds a timestamp).

Steps (`journeys/hauler-setup.rb`):

- **Empty state.** After first sign-in the page is `My Haulers` with "You don’t run a Hauler yet".
- **Reserved.** `nav 'New Hauler', heading: 'New Hauler'`, fill `Name` and `Link name` with `session`, `nav 'Create Hauler', text: 'Link name is reserved'`.
- **Taken.** Fill `Link name` with `jenny`, `nav 'Create Hauler', text: 'Link name has already been taken'`.
- **Create.** Fill a unique link name, `nav 'Create Hauler', heading: <hauler name>`. The page shows `Owner: Mei` and `No Hauls yet`.
- **Haul.** `nav 'New Haul'`, fill `Name` and `Close time`, `nav 'Create Haul', heading: <haul name>`. The page shows `status: draft` and the Hauler's name. Back on the Hauler page the Haul is listed.
- **Not Crew.** `sign_in_as 'alice'`, `visit` the Hauler page and the Haul's `/edit`. Both show "The page you were looking for doesn't exist" and not the Hauler's name.
- **Proof.** Snaps of each step, and a `db` read-back of the Hauler's name, its Crew (`[['Mei', <phone>, 'owner']]`) and its Hauls.

## Gotchas

- The link name field has a `tuantuan.app/` prefix shown beside it. `fill_in 'Link name'` finds the input by its label.
- The 404 page is `public/404.html`, rendered without the app layout, so there is no `Signed in as` header or footer on it.
- `/<link_name>` itself (the public Hauler page) isn't built yet (#15). The Crew's page is `/haulers/:id`.
