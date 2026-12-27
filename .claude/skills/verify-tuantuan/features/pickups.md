# Pickups and Hand-offs

The Crew keep Pickup spots (name, address, notes) and make Pickups from them (a spot at a start time). Each Haul offers some of the Hauler's Pickups, ticked on the Haul's Edit page. Customers choose one of the offered Pickups on the order form (a Haul offering just one chooses it for them). Each Order joins the Customer's Hand-off at that Pickup, so Orders from two Hauls going to the same Pickup show on `My Orders` as one Hand-off with one total. The Crew open a Pickup to see everyone collecting there with all their Orders across Hauls, and print a packing list from it.

## Sub-features

- `pickup-spots`: `Pickups` on the Hauler page → `New Pickup spot` form → `Save Pickup spot`; spots are listed with `Edit`.
- `pickups`: `New Pickup` form (spot + `Starts`) → `Add Pickup`; upcoming Pickups are listed as `li.pickup`.
- `haul-pickups`: a Haul's Edit page has a `Pickups` checkbox per upcoming Pickup; the Haul page lists the ones it offers.
- `choose-pickup`: the order form's `fieldset.pickups` has one radio per offered Pickup.
- `hand-off`: `My Orders` shows one `.hand-off` per Pickup with each Order's Haul and a combined total.
- `per-pickup-list`: a Pickup's page lists a `.hand-off` per Customer (name, phone, total, every Order and line); `Packing list` opens a printable page of `.packing-slip`s with tick boxes.
- `crew-change-pickup`: the Crew's Order page (`Haul` → `Orders` → the Customer) has the same `fieldset.pickups`; changing it moves the Order to another Hand-off and marks it changed by Crew (story 61).
- `crew-only`: Customers get the not-found page for Pickups pages.

## How to get to it (user POV)

- Crew: `My Haulers` → the Hauler → `Pickups` → a Pickup → `Packing list`. A Haul → `Edit` → `Pickups` checkboxes.
- Customer: a Haul link (`/jenny/midweek-persimmons`) → `Pickup` choices; `My Orders` for Hand-offs.

## Driving it with verify-tuantuan

- Seed: `Usual spot` (Saturday Pickup, launch + 3 days 6 h) is offered by Farm produce and Midweek persimmons; `Jenny’s home` (launch + 1 day 4 h) only by Midweek persimmons; last Saturday's Pickup (past) by Last week's market. Alice and Bob each have a Hand-off at Saturday's Pickup for their Farm produce Orders; Alice also has one at last Saturday's, handed over and paid ($8.00 cash). Handing over and Payments are in [hand-offs.md](./hand-offs.md).
- The two forms on the Pickups page are `#new-pickup` and `#new-pickup-spot`; scope with `within`. `Starts` is a datetime-local field: pass a `Time` to `fill_in`.
- Tick a Haul's Pickup with `find('label', text: name).find('input[type=checkbox]').click` (the driver's `check` is the PASS/FAIL helper).
- Choose a Pickup with `within('fieldset.pickups') { choose 'Usual spot' }`.
- Alice has two Hand-offs at the usual spot (this Saturday's and last Saturday's), so scope `My Orders` by a Haul name, not the spot.
- **Proof.** The journey is `journeys/pickups.rb`: snaps of the Pickups page, the Haul's Pickups, the order form choice, `My Orders`, the per-Pickup list, the packing list and the Crew moving Alice's Midweek Order to Jenny's home, with `db` read-backs of the Pickup, the Haul's Pickups, Alice's Hand-off and the moved Order.

## Gotchas

- Times show in UTC (the app has no time zone set), so seeded Pickups can show odd hours like 4:21 AM.
- The journey adds an Order for Alice on Midweek persimmons. Run it once per run: a second run finds `Update Order` instead of `Create Order`.
