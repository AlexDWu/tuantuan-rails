# Haul orders table

The Hauler sees one table per Haul with a row per Customer and a column per Size (`Lychees (Half box)`), holding the quantity ordered (0 when there's no line), and a `Total` column at the prices the Customer ordered at. Customers see their own orders across Hauls under `My Orders`.

## Sub-features

- `orders-table`: `Orders` on a Haul page shows "Orders for Haul: <name>" and the table.
- `orders-table-missing-line`: a Product added after a Customer ordered shows 0 for that Customer.
- `orders-table-new`: a New Customer (never had a Hand-off handed over) has a `New` badge (`.new-customer`) next to their name, as on the Crew's other lists. In the seed data Bob is New and Alice isn't.
- `orders-table-crew`: each Customer's name links to the Crew's page for changing their Order; `Custom lines` and `Note` columns, and a `Changed` mark, show what the Crew did (driven in [cutoff.md](./cutoff.md)).
- `my-orders`: a Customer's `My Orders` groups their Orders by Hand-off (`.hand-off`, one per Pickup with a combined total); each Order is an `li.order` with its Haul, total and an `Edit` link.

## How to get to it (user POV)

- Crew: `My Haulers` → the Hauler → a Haul → `Orders`.
- Customer: `My Orders` in the footer.

## Driving it with verify-tuantuan

Preconditions:

- Seed orders on `Farm produce`: alice has 2 Bok choy (Bunch) and 1 Eggs (Dozen), $12.50. bob has 4 Bok choy, a Full box and a Half box of Lychees, $82.00, and no Eggs line. Other journeys may add more rows, which doesn't break this one.

- **Open the table.** `sign_in_as 'jenny'`, then `nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"`, then `nav 'Farm produce', heading: 'Farm produce'`, then `nav 'Orders', text: 'Orders for Haul: Farm produce'`.
- **Read rows by header.** Map `thead th` to each `tbody tr`'s cells. alice's row has `Bok choy (Bunch)` 2, `Eggs (Dozen)` 1, `Total` $12.50; bob's has 4, 0, `Lychees (Full box)` 1, `Lychees (Half box)` 1, `Total` $82.00.
- **New flags.** Bob's name cell has the `.new-customer` `New` badge and Alice's doesn't; a `db` read-back of `Hauler#new_customer_ids` agrees. Read the name from the cell's link, so the badge isn't part of it.
- **Check the database.** `db` read-back of every order's quantity per Size (0 when there's no line) and its total. It must equal the table's Size and `Total` columns (leave out `Custom lines` and `Note`).
- **My Orders.** `sign_in_as 'alice'`, then `nav 'My Orders', heading: 'Orders'`. The page lists `Farm produce` and `Last week's market`.
- **Proof.** Snaps of the table and My Orders, plus the PASS lines. The journey is `journeys/haul-orders.rb`.

## Gotchas

- Columns follow Product and Size id, not the order they were added in, and fixture ids are hashes. Never assume column positions.
- `Orders` on the haul page is an exact match, but `click_on 'Orders'` on any other page can match the footer's `My Orders`. Always `nav` to the haul page first.
- The table's first column shows the Customer's name (`Alice`, `Bob`), followed by `New` for New Customers, or their phone number if they haven't given a name.
