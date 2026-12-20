# Haul orders table

The Hauler sees one table per Haul with a row per Customer and a column per Item, holding the quantity ordered (0 when there's no line). Customers see their own orders across Hauls under `My Orders`.

## Sub-features

- `orders-table`: `Orders` on a Haul page shows "Orders for Haul: <name>" and the table.
- `orders-table-missing-line`: an Item added after a Customer ordered shows 0 for that Customer.
- `my-orders`: a Customer's `My Orders` lists each Haul they ordered from, with an `Edit` link.

## How to get to it (user POV)

- Crew: `My Haulers` → the Hauler → a Haul → `Orders`.
- Customer: `My Orders` in the footer.

## Driving it with verify-tuantuan

Preconditions:

- Seed orders on `Farm produce`: alice has Bok choy 2 and Eggs 1. bob has Bok choy 4 and no Eggs line. Other journeys may add more rows, which doesn't break this one.

- **Open the table.** `sign_in_as 'jenny'`, then `nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"`, then `nav 'Farm produce', heading: 'Farm produce'`, then `nav 'Orders', text: 'Orders for Haul: Farm produce'`.
- **Read rows by header.** Map `thead th` to each `tbody tr`'s cells. alice's row is `{"Bok choy"=>2, "Eggs (dozen)"=>1}` and bob's is `{"Bok choy"=>4, "Eggs (dozen)"=>0}`.
- **Check the database.** `db` read-back of every order's quantity per Item (0 when there's no line). It must equal the whole table.
- **My Orders.** `sign_in_as 'alice'`, then `nav 'My Orders', heading: 'Orders'`. The page lists `Farm produce` and `Last week's market`.
- **Proof.** Snaps of the table and My Orders, plus the PASS lines. The journey is `journeys/haul-orders.rb`.

## Gotchas

- Columns follow item id, not the order Items were added in, and fixture ids are hashes. Never assume column positions.
- `Orders` on the haul page is an exact match, but `click_on 'Orders'` on any other page can match the footer's `My Orders`. Always `nav` to the haul page first.
- The table's first column shows the Customer's name (`Alice`, `Bob`).
