# Ordering through a shared link

A Hauler shares each Haul's link, `/<hauler>/<haul>` (see [Links](./links.md)). A Customer who opens it signs in with their phone number and a texted code, sees every Item with a `Quantity` field, and places one order per Haul. They can change it until the cutoff. Draft Hauls and Hauls past their cutoff refuse orders.

## Sub-features

- `link-signin`: a signed-out Customer opening the link is sent to sign-in, types the code on the next page in the same tab, gives their name if it's their first time, and returns to the order form.
- `order-create`: entering quantities and `Create Order` shows "Order successfully created" and the "Your order has been received" page.
- `order-update`: changing quantities and `Update Order` shows "Order successfully updated".
- `order-list`: the order appears under `My Orders`.
- `link-draft`: a draft Haul's link is a 404 for anyone not on the Crew.
- `link-closed`: a Haul past its Cutoff shows "This Haul is closed." and no order button.
- Not driven: going over an Item's max, which the browser blocks (see Gotchas).

## How to get to it (user POV)

- The Hauler copies the `Haul link` from a Haul's page and sends it.
- The Customer opens that link. Later, `My Orders` → `Edit` reopens their order.

## Driving it with verify-tuantuan

Preconditions:

- Seed Hauls `Farm produce` (open), `Next week's market` (draft) and `Last week's market` (closed), all belonging to Jenny’s Hauler.
- A new Customer phone number (the journey derives one from the time).

- **Collect the links as the Hauler.** `sign_in_as 'jenny'`. For each Haul, `nav 'My Haulers', heading: 'My Haulers'`, then `nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"`, then `nav haul, heading: haul`, then read `find_link('Haul link')[:href]`.
- **Open the link signed out and sign in.** `Capybara.reset_sessions!` and `visit` the Farm produce link. The sign-in page shows. Fill `Phone number`, `nav 'Text me a code', heading: 'Enter your code'`, fill `Code` with `FIXED_CODE`, `nav 'Sign in', heading: 'Your name'`, fill `Name`, then `nav 'Save', text: 'Order by'`. The page shows `Farm produce`. Don't use `sign_in_as` here: it starts a fresh session, which forgets the link the Customer opened.
- **Place the order.** `within('.card', text: 'Bok choy') { fill_in 'Quantity', with: 2 }`, and the same with `Eggs (dozen)` and `1`. Then `nav 'Create Order', text: 'Order successfully created'`.
- **Change it.** Set Bok choy to `3`, then `nav 'Update Order', text: 'Order successfully updated'`.
- **Check the database.** `db` read-back: one order on Farm produce with `{"Bok choy"=>3, "Eggs (dozen)"=>1}`.
- **Check My Orders.** `nav 'My Orders', heading: 'Orders'` lists `Farm produce`.
- **Draft and closed Hauls.** `visit` each of the other two links: the draft one is a 404, the closed one says it's closed. On the closed Haul there's no `Create Order` button.
- **Proof.** Snaps of the form, the confirmation, the update, My Orders, and both refusals. The journey is `journeys/ordering.rb`.

## Gotchas

- Every Item has a field labelled `Quantity`, so always scope with `within('.card', text: '<item name>')`.
- An empty quantity is saved as 0.
- Each `Quantity` field has an HTML `max` set to the Item's limit, so the browser won't submit a value over it, and the server's "less than or equal to" error can't be reached through the form. Prove the server limit with a request or model test instead.
- One order per Customer per Haul. Opening the link again shows the existing order's form with `Update Order`.
- Read links from the `Haul link` on the Haul's page rather than hard-coding them, so the journey follows what a Hauler would share.
