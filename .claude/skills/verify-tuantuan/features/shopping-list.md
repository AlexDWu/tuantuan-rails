# Shopping list

The Crew sees, for one Haul, each Product (by name) with the total ordered across every Order in the Product's own units. Sizes are converted (a half box counts as 0.5 of a box) and custom lines with no Size count their quantity as Product units. Products nobody ordered show 0.

## Sub-features

- `shopping-list`: `Shopping list` on a Haul page shows the list.
- `shopping-list-crew-only`: anyone not on the Hauler's Crew gets the 404 page.

## How to get to it (user POV)

- Crew: `My Haulers` → the Hauler → a Haul → `Shopping list`.

## Driving it with verify-tuantuan

- **Open the list.** `sign_in_as 'jenny'`, `nav` to `Jenny’s Gilroy Haul`, `Farm produce`, then `nav 'Shopping list', heading: 'Shopping list'`.
- **Read rows.** Each `li.product` holds the Product name and its total. Seed orders alone give Bok choy 6, Eggs 1, Lychees 1.5; the ordering journey may add to these, so compare with the database.
- **Check the database.** Sum each Product's `OrderLine#units`; it must equal the page.
- **Crew only.** `sign_in_as 'alice'` and visit `/hauls/<id>/shopping_list`: the 404 page.
- **Proof.** Snaps of the list and the 404, plus the PASS lines. The journey is `journeys/shopping-list.rb`.

## Gotchas

- Custom lines can't be added through the UI yet, so the custom-line total is proven by the request test only.
