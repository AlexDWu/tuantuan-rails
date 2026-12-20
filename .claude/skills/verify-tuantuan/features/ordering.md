# Ordering through a shared link

A Hauler shares each Haul's link, `/<hauler>/<haul>` (see [Links](./links.md)). Only Customers and Crew can order, so a new person first joins through the Join Link (see [Joining](./joining.md)), signing in with their phone number and a texted code. A Customer who opens a Haul link sees every Product with a quantity field per Size (labelled with the Size's name and price) and a live `Total`, and places one order per Haul. They can change it until the cutoff. Draft Hauls and Hauls past their cutoff refuse orders.

## Sub-features

- `join-signin`: a signed-out new person opening the Join Link is sent to sign-in, types the code on the next page in the same tab, gives their name, and is a Customer; then the Haul link shows the order form. (Signing in from a Haul link itself is in [Joining](./joining.md).)
- `order-total`: the `Total` updates as quantities change, before saving (Stimulus).
- `order-create`: a Full box and a Half box of Lychees plus 2 Bunches of Bok choy shows `Total $76.00`; `Create Order` shows "Order successfully created" and the "Your order has been received" page with the same total.
- `order-update`: changing quantities and `Update Order` shows "Order successfully updated".
- `order-list`: the order appears under `My Orders` with its total.
- `link-draft`: a draft Haul's link is a 404 for anyone not on the Crew.
- `link-closed`: a Haul past its Cutoff shows "This Haul is closed." and no order button.
- Not driven: going over a Product's limit, and part of a Size, both proven by request tests (see Gotchas).

## How to get to it (user POV)

- The Hauler copies the `Haul link` from a Haul's page and sends it.
- The Customer opens that link. Later, `My Orders` → `Edit` reopens their order.

## Driving it with verify-tuantuan

Preconditions:

- Seed Hauls `Farm produce` (open), `Next week's market` (draft) and `Last week's market` (closed), all belonging to Jenny’s Hauler.
- A new Customer phone number (the journey derives one from the time).

- **Collect the links as the Hauler.** `sign_in_as 'jenny'`. For each Haul, `nav 'My Haulers', heading: 'My Haulers'`, then `nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"`, then `nav haul, heading: haul`, then read `find_link('Haul link')[:href]`.
- **Join signed out.** Read the Join Link from the Hauler's page (`find_field('Join Link').value`). `Capybara.reset_sessions!` and `visit` it. The sign-in page shows. Fill `Phone number`, `nav 'Text me a code', heading: 'Enter your code'`, fill `Code` with `FIXED_CODE`, `nav 'Sign in', heading: 'Your name'`, fill `Name`, then `nav 'Save', text: 'You’re a Customer of Jenny’s Gilroy Haul'`. Then `visit` the Farm produce link: it shows `Order by`. Don't use `sign_in_as` here: it starts a fresh session, which forgets the link the person opened.
- **Build the order and watch the total.** `within('.card', text: 'Lychees')`, fill `Full box` and `Half box` with `1`: the page shows `Total $70.00`. `within('.card', text: 'Bok choy') { fill_in 'Bunch', with: 2 }`: `Total $76.00`. Then `nav 'Create Order', text: 'Order successfully created'`, which shows `Total $76.00` again.
- **Change it.** Set Bunch to `3` (`Total $79.00`), then `nav 'Update Order', text: 'Order successfully updated'`.
- **Check the database.** `db` read-back: one order on Farm produce, 7900 cents, with lines Bok choy/Bunch 3 at 300, Lychees/Full box 1 at 4500, Lychees/Half box 1 at 2500.
- **Check My Orders.** `nav 'My Orders', heading: 'Orders'` lists `Farm produce` with `$79.00`.
- **Draft and closed Hauls.** `visit` each of the other two links: the draft one is a 404, the closed one says it's closed. On the closed Haul there's no `Create Order` button.
- **Proof.** Snaps of the form, the confirmation, the update, My Orders, and both refusals. The journey is `journeys/ordering.rb`.

## Gotchas

- Quantity fields are labelled by Size name, which can repeat across Products, so always scope with `within('.card', text: '<product name>')`.
- An empty or 0 quantity means none: the line is removed.
- Quantity fields have `step=1`, so the browser won't submit part of a Size. The whole-number rule and Product limits (counted across all Orders, a Half box as 0.5) are proven by request tests. Limited Products show `<n> left`.
- The journey orders 1.5 boxes of the 4 Lychees and Bob already has 1.5, so running it a second time on the same run leaves too few. Launch a new run to repeat it.
- One order per Customer per Haul. Opening the link again shows the existing order's form with `Update Order`.
- Read links from the `Haul link` on the Haul's page rather than hard-coding them, so the journey follows what a Hauler would share.
