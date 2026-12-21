# Delivery

A Haul can offer Delivery on a chosen date (ADR 0004). Customers choose it on the order form like a Pickup, and give their delivery address the first time; it's remembered on their Customer membership. Orders from several Hauls delivered on the same day are one Delivery Hand-off with one delivery fee. The fee is the Customer's own (set by the Crew, including $0) or the Hauler's flat fee, and the Crew can change it for one Delivery. The Crew plan the drive from each day's list of Deliveries.

## Sub-features

- `flat-fee`: the Owner's Hauler `Edit` page has `Delivery fee` ($0 allowed).
- `haul-delivery-date`: a Haul's `Edit` (and the new / copy form) has a `Delivery` date field; the Haul page shows the date under `Delivery`, linking to that day's list.
- `customer-fee`: `Customers` → `Edit <name>` (aria-label) has `Delivery fee` (blank = the flat fee) and `Delivery address`; the list shows each Customer's fee, marked `(own fee)` when set.
- `choose-delivery`: the order form's `fieldset.pickups` (legend `Pickup or Delivery`) has a `Delivery · <day>` radio showing the Customer's fee, and a `Delivery address` textarea, prefilled once given. Choosing Delivery with no address is refused with `Give a delivery address`.
- `delivery-hand-off`: `My Orders` shows a `.hand-off.delivery` with the day, address, each Order, `Delivery fee` and one total.
- `delivery-list`: Hauler page → `Deliveries` lists upcoming Delivery days with counts; a day's page has a `.hand-off` per Customer with name, address, phone, every Order and line, the total, and a `Delivery fee` field with `Change fee` (a one-off: the Customer's own fee is untouched).
- `delivery-settle`: each `.hand-off` on a day's page also has the Saturday-night buttons from [Hand-offs and Payments](./hand-offs.md): `Mark paid $<balance>` (the balance includes the fee), `Handed over`, and the balance (`Owes`, `Paid`, `Credit`). A Delivery also shows on the Hauler's `Unpaid` list as `Delivery · <day>`.
- `crew-only`: Customers get the not-found page for the Delivery list and fee changes.

## How to get to it (user POV)

- Owner: `My Haulers` → the Hauler → `Edit` → `Delivery fee`.
- Crew: a Haul → `Edit` → `Delivery`; the Hauler → `Customers` → `Edit`; the Hauler → `Deliveries` → a day.
- Customer: a Haul link → `Delivery`; `My Orders`.

## Driving it with verify-tuantuan

- Seed: Jenny's flat fee is $5. No seeded Haul offers Delivery: Farm produce offering only one Pickup lets other journeys order without choosing, so leave it alone. The journey sets a date on Midweek persimmons and on a fresh copy of it, and uses a new Customer from the Join Link, so it doesn't touch seeded Orders.
- The delivery day is launch + 3 days (whatever weekday that is); dates show as `Thu Dec 24`.
- `Delivery fee` on My Orders is in separate elements from its amount: match `/Delivery fee\s+\$4\.00/`.
- `Edit <name>` on the Customer list is an aria-label: set `Capybara.enable_aria_label = true`.
- **Proof.** `journeys/delivery.rb`: snaps of the flat fee, the Haul's Delivery date, the Customer's own fee, choosing Delivery with an address, the address remembered on a second Haul, `My Orders` with one fee across two Hauls, the Delivery days, the day's list, Mark paid on the doorstep for the Orders plus the fee, and the waived fee showing as credit, with `db` read-backs of the fee, the date, the single Hand-off, the remembered address, the Payment and the one-off fee.

## Gotchas

- A Delivery Hand-off takes the Customer's fee when it's created. Changing a Customer's own fee later applies to new Deliveries, not ones they've already chosen; change those with `Change fee`.
- The journey changes Jenny's flat fee to $6 and gives Midweek persimmons a Delivery date, so run it once per run.
