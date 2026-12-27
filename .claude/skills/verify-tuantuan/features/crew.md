# Crew

The Owner adds people to the Crew by phone number and removes them (ADR 0005). Someone who has never signed in is created by that number, so they're already Crew the first time they sign in. Crew can do everything needed to run Hauls. Only the Owner can change the Crew or delete the Hauler. A removed Crew member gets the same 404 as anyone else.

## Sub-features

- `crew-add`: Owner → Hauler page → `Crew` → type a phone number in any common format → "<number or name> is on the Crew." A person who hasn't signed in yet shows as "Not signed in yet".
- `crew-add-refused`: something that isn't a phone number ("That doesn’t look like a phone number"), or someone already on the Crew ("User is already on the Crew").
- `crew-runs-hauls`: a Crew member sees the Hauler in `My Haulers`, and creates, edits and opens Hauls and sees their Orders.
- `crew-limits`: a Crew member sees the Crew page without `Add to Crew` or `Remove`, and the Hauler page without `Delete Hauler`.
- `crew-remove`: the Owner taps `Remove` on a Crew member and confirms → "<name> is off the Crew." That person then gets a 404 on the Hauler's pages. The Owner has no `Remove` button.
- `hauler-delete`: only the Owner sees `Delete Hauler` (with a confirm) at the bottom of the Hauler page. Not driven, so other journeys keep the seed Hauler.

## How to get to it (user POV)

- `My Haulers` → the Hauler → `Crew` (beside `Owner: <name>`).

## Driving it with verify-tuantuan

Preconditions: the seed Hauler, Jenny (Owner) and Lily (Crew). A unique number for the daughter (the journey adds a timestamp).

Steps (`journeys/crew.rb`):

- **Haul.** Jenny creates a draft Haul for this run, so no seeded Haul is changed.
- **Refused.** On `Crew`, `Phone number` = `my daughter` → "That doesn’t look like a phone number".
- **Add.** The daughter's number typed as `(415) 555-1234` → "+1415… is on the Crew." and "Not signed in yet".
- **Daughter.** `sign_in_as <number>, name: 'Daughter'` → `My Haulers` lists the Hauler; its page has no `Delete Hauler`; she opens the run's Haul → `Edit` → new name → `Update Haul`. Her `Crew` page has no `Add to Crew` or `Remove`.
- **Remove.** Jenny → `Crew` → `Remove` in the Daughter row, confirm → "Daughter is off the Crew." The daughter then gets the 404 page for the Haul.
- **Proof.** Snaps of each step, and `db` read-backs of the renamed Haul, the daughter's Crew row (`['Daughter', <phone>, 'crew']`), and that row gone after removal.

## Gotchas

- `Remove` buttons repeat per row: scope with `within('li', text: '<name>')`.
- The `Crew` link text also matches any link containing "Crew" (partial match), so don't give the run's Haul a name containing "Crew".
