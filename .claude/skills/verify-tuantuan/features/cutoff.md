# Cutoff and Crew editing of Orders

Each Haul has a Cutoff. Customers see it on the shared link and on their Order, and can change their Order until then. After it, their Order is read-only and only the Crew can change it. The Crew can change any Order at any time (ADR 0003): part of a Size, a custom price for a line, a custom line with no Size, and a note only the Crew see. An Order the Crew changed shows "Changed by Crew" to its Customer. The Crew can move the Cutoff, even after it passed, which reopens ordering.

## Sub-features

- `cutoff-shown`: the order form and the Customer's Order show `Cutoff <day, date, time>` and "You can change your order until the Cutoff."
- `cutoff-closed`: after the Cutoff the Customer's Order shows "Ordering closed", the lines read-only (`1 × $8.00`), and no `Update Order` button. The Haul page tells the Crew "Ordering closed. Only the Crew can change orders now."
- `crew-edit`: Haul → `Orders` → a Customer's name opens "<name>’s order". Each Size has `<Size> amount` and `<Size> price ($)`; `Add a custom line` has `Product`, `Custom amount`, `Custom price ($)` and `Line note`; `Note for the Crew` is a text area. The total updates live. `Save order` shows "<name>’s order updated".
- `crew-edit-table`: the orders table shows `Changed`, the custom line (`0.5 Melon × $4.00 (bruised half)`) and the note.
- `changed-by-crew`: the Customer's `My Orders` and Order show "Changed by Crew", the new lines and total, but not the Crew's note.
- `cutoff-move`: Haul → `Edit` → `Cutoff` later → `Update Haul` reopens ordering: the Customer gets the form and `Update Order` again.
- `cutoff-pacific`: the Crew type the Cutoff in Pacific time (the app's zone, whatever the server's): a Cutoff typed as Friday 20:00 shows as `Cutoff: Fri, <date>, 8:00 PM`, comes back as `20:00` in the edit form, and is stored as Saturday 04:00 UTC (PST).
- Not driven: the Customer being refused a change after the Cutoff by a crafted request, Product limits not binding the Crew, and a Crew save that changes nothing leaving the Order unmarked. Request tests prove these (`test/controllers/cutoff_test.rb`, `test/controllers/crew_orders_controller_test.rb`).

## How to get to it (user POV)

- Customer: `My Orders` → `Edit` on the Haul's row (`li.order`), or the Haul's shared link.
- Crew: `My Haulers` → the Hauler → the Haul → `Orders` → the Customer's name. To move the Cutoff: the Haul → `Edit`.

## Driving it with verify-tuantuan

Preconditions:

- Seed Haul `Last week's market` is open with its Cutoff a day before launch. alice has 1 Whole Melon at $8 on it. Lily is Crew.

- **Customer after the Cutoff.** `sign_in_as 'alice'`, `nav 'My Orders'`, then `nav 'Edit', scope: find('li.order', text: "Last week's market")`. Expect "Ordering closed", `1 × $8.00` and no `Update Order` button.
- **Crew edit.** `sign_in_as 'lily'`, the Hauler, the Haul ("Ordering closed. Only the Crew can change orders now."), `nav 'Orders'`, `nav 'Alice', heading: 'Alice’s order'`. In the Melon card fill `Whole amount` 1.5 and `Whole price ($)` 6: `Total $9.00`. In `fieldset` "Add a custom line" select `Melon`, fill `Custom amount` 0.5, `Custom price ($)` 4, `Line note` "bruised half": `Total $11.00`. Fill `Note for the Crew`, then `nav 'Save order', text: 'Alice’s order updated'`.
- **Check the database.** The Order has 1.5 Whole at 600, a custom line of 0.5 at 400 with its note, the Crew note, `changed_by_crew_at` set, and 1100 cents.
- **Orders table.** Alice's row shows `Changed`, the custom line and the note.
- **Customer sees the change.** `sign_in_as 'alice'`: `My Orders` shows "Changed by Crew" and `$11.00`; her Order shows `1.5 × $6.00`, "bruised half", `Total $11.00`, and not the Crew note.
- **Move the Cutoff.** As Lily: the Haul → `nav 'Edit', heading: 'Edit Haul'`, `fill_in 'Cutoff'` with a `Time` whose wall clock is 20:00 on the first Friday at least 2 days ahead (Pacific, from `db`), `nav 'Update Haul'`. Expect `Cutoff: Fri, <date>, 8:00 PM`, a `db` read-back of `["Fri 20:00 PST", "Sat 04:00 UTC"]`, and `20:00` back in the edit form. As alice her Order shows the form and `Update Order` again. The journey then moves the Cutoff back a day before now in Pacific (`Time.now.getlocal('-08:00')`; the field takes the `Time`'s wall clock), so other journeys still see a closed Haul.
- **Proof.** Snaps of each step. The journey is `journeys/cutoff.rb`.

## Gotchas

- `nav` inside `within` fails with a stale element once the page changes. Pass the scope instead: `nav 'Edit', scope: find('li.order', text: ...)`.
- `Add a custom line` is a `fieldset`, not a `.card`, because its Product menu names every Product and would match `within('.card', text: ...)`.
- Order lines are listed with custom lines (no Size) first in SQLite; sort before comparing.
- The journey changes alice's Order on `Last week's market`. Running it twice on one run adds a second custom line; launch a new run to repeat it.
- Datetimes are entered in UTC (the app has no time zone set).
