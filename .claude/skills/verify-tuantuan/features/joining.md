# Joining and what Visitors see

ADR 0006. Each Hauler has a Join Link at `/<hauler>/join/<token>`. Whoever opens it and signs in becomes an active Customer straight away. The Crew sees it on the Hauler's Crew page (`My Haulers` → the Hauler) and can reset it; the old link then says "This Join Link no longer works" and existing Customers stay. A Removed Customer opening it sees "You can’t order from <Hauler>" and stays removed.

Only active Customers and Crew get the order form. Everyone else is a Visitor, signed in or not, and sees what the Hauler's Visitor setting allows (the Owner picks it on the Hauler's `Edit` page under "What Visitors see"): `Nothing` (no Hauls or Products), `Products without prices`, or `Products with prices`. Visitors are told they need to be a Customer and to ask for the Join Link; signed-out ones also get `Sign in`, which brings them back to the same page.

## Sub-features

- `crew-join-link`: the Hauler's page shows a `Join Link` field and a `Reset Join Link` button.
- `visitor-hidden`: with `Nothing`, `/jenny` and `/jenny/farm-produce` show no Hauls or Products, only "Only Customers of Jenny’s Gilroy Haul can see what’s on offer".
- `join`: a new person opens the Join Link signed out, signs in with the code, gives a name, lands on `/jenny` with "You’re a Customer of Jenny’s Gilroy Haul", and orders.
- `removed`: Ray (Removed Customer) gets "You can’t order from Jenny’s Gilroy Haul" on the Join Link and on Haul links, and no order form.
- `visitor-products` / `visitor-prices`: Products without and with prices, no order form either way.
- `link-signin`: a signed-out Customer on a Haul link taps `Sign in` and lands back on the Haul with their order form.
- `reset`: after `Reset Join Link`, the old link says it no longer works and the new one joins.

## Driving it with verify-tuantuan

`journeys/joining.rb`. Preconditions: seed Hauler `jenny` with Visitors set to `Nothing`, Ray `+14155550130` as a Removed Customer, Alice and Bob as active Customers. Two new phone numbers are derived from the time.

- Read the Join Link with `URI(find_field('Join Link').value).path`; it changes on reset, so never hard-code it.
- Pick the Visitor setting with the driver's `choose 'Products without prices'`, then `nav 'Save', text: 'Hauler saved'`.
- Reset with `accept_confirm { click_on 'Reset Join Link' }`.
- `db` read-backs: the new person's membership is active with a recent `joined_at` and a $25.00 Order; Ray stays removed; existing Customers stay active after the reset; the Visitor setting saved.
- The journey ends by setting Visitors back to `Nothing` through the `Edit` page, so other journeys see the seeded setting. It orders only a Half box of Lychees so seeded limits hold for the ordering journey.

## Gotchas

- Driving this journey twice on one run is fine, but other journeys' orders use up Product limits; launch a fresh run for a clean slate.
- New Customer isn't shown yet: it needs Hand-offs (every active Customer counts as new until then).
