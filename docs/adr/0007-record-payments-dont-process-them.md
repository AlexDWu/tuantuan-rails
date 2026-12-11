---
status: accepted
---

# Record Payments, don't process them

Customers pay the Hauler at the Hand-off, or whenever they get round to it, in cash or whatever app the Hauler and Customer already use. Tuantuan never takes card payments or holds money. The Crew records that a Hand-off was paid. In the interface that's a single "paid" button, but each Payment is stored with an amount and a date rather than as a yes/no flag. That way, running balances, partial payments, credit carried to next week and one Payment covering two Hand-offs can all be added later from data we already have.

## Considered Options

- **Take payment when the Customer orders (for example with Stripe)**: removes the Hauler's risk of no-shows, but adds fees, onboarding the Hauler to a payment provider, and refunds every time there's a Shortfall. It also changes a relationship that currently runs on trust.
- **A plain paid / not paid flag**: simpler, but it can't tell what was paid if the Hauler edits the Order afterwards, and can't support partial payments or balances later.

## Consequences

- If the Hauler changes a Hand-off after it was paid, the difference shows as owed or as credit, rather than silently flipping the Hand-off back to unpaid.
