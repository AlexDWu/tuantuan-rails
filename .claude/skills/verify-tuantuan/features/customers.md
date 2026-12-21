# Customers

The Crew see the Hauler's Customer list and remove Customers (ADR 0006). Each active Customer shows their name, phone number, joined date and, while they're a New Customer, a `New` flag. New Customer is worked out, not stored: an active Customer with no Hand-off handed over yet. Alice collected last Saturday, so in the seed only Bob is New. Removal asks only about open Orders, those not yet handed over. Removing a Customer who has open Orders asks, per Order, `Cancel it` or `Keep it`; nothing is cancelled unasked. A cancelled Order is deleted. A Removed Customer moves to `Removed Customers`, can't order, and the Join Link refuses them.

## Sub-features

- `customer-list`: Crew → Hauler page → `Customers`. Active Customers newest first, then `Removed Customers` (no `Remove` button). Customers and Visitors get a 404.
- `customer-remove`: `Remove` on a row → "Remove <name>?" with one fieldset per open Order (Haul name, total, Cutoff) → choose `Cancel it` or `Keep it` for each (required) → `Remove <name>` → "<name> is no longer your Customer." A Customer with no open Orders gets just the button.
- `customer-removed`: the Removed Customer opening the Join Link sees "can’t order from <Hauler>" (403) and stays removed; the Haul link has no order form.

## How to get to it (user POV)

- `My Haulers` → the Hauler → `Customers` (beside `Crew`).

## Driving it with verify-tuantuan

Preconditions: the seed Hauler and Lily (Crew). Two new people per run (the journey adds a timestamp). Each orders a dozen Eggs (limit 3, Alice has 1), so run it once per launch.

Steps (`journeys/customers.rb`):

- **Join.** Jenny's Hauler page gives the current Join Link. Dana and Evan each sign in, open it, and order 1 Dozen in Farm produce.
- **List.** Lily → `Customers`: Evan with phone, `Joined …` and `New`; Ray under `Removed Customers`.
- **Keep.** `Remove Dana` → "They have open Orders", Farm produce → `Keep it` → `Remove Dana` → Dana under `Removed Customers`.
- **Cancel.** `Remove Evan` → `Cancel it` → `Remove Evan`.
- **Proof.** `db` read-back: Dana removed with her Farm produce Order kept, Evan removed with no Orders. Dana then opens the Join Link (refused) and the Haul link (no order form), and is still removed.

## Gotchas

- Row `Remove` links repeat; each has an aria-label `Remove <name>`, and the journey turns on `Capybara.enable_aria_label` to click by it. Scoping `nav` with `within('li', …)` goes stale once the page changes.
