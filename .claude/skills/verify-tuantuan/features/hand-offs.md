# Hand-offs and Payments

Spec journey 4, Saturday night (ADR 0007). On a Pickup's list each Customer's `.hand-off` shows their total, a balance (`Owes $x`, `Paid`, `Credit $x`, or `Nothing to pay`), any Payments (`$6.00 on Dec 19 · WeChat Pay`), and two buttons. `Mark paid $x` records a Payment for the current balance, with an optional method note typed beside it (labelled `How <name> paid`). `Handed over` stamps the time. A Customer stops being New once one of their Hand-offs is handed over. Balance is the Hand-off's total less its Payments, so a change by the Crew after payment shows as owed or as credit. The Crew's `Unpaid` page (Hauler page or a Pickup page → `Unpaid`) lists every Hand-off still owing, from any week, oldest Pickup first in `#owing`, and Hand-offs in credit in `#credit`. Customers see the balance and `Collected` on `My Orders`.

## Sub-features

- `mark-paid`: `Mark paid $x` on a `.hand-off` → notice `<name> paid $x.`, balance `Paid`, the Payment listed with its method. Tapped with nothing owed, nothing is recorded.
- `hand-over`: `Handed over` → notice `<name> handed over.`, the card shows `Handed over <time>`, and the `New` badge goes from the Pickup list, the Customer list and the Shortfall screen.
- `undo-hand-over`: a handed-over card has `Undo` beside `Handed over <time>` → notice `<name> not handed over yet.`, the `Handed over` button is back, and a Customer whose first Hand-off it was is `New` again.
- `changed-after-payment`: the Crew change an Order after payment → `Owes <difference>` or `Credit <difference>`; `Mark paid` then records only the difference.
- `unpaid`: `/haulers/:id/unpaid`, `#owing .hand-off` with name, Pickup, total and balance, and the same buttons.
- `customer-balance`: `My Orders` shows `Owes`, `Paid` or `Credit` under each Hand-off's total, and `Collected` once handed over.
- `open-orders`: removing a Customer asks only about Orders not yet handed over.
- `crew-only`: Customers get the not-found page for `Unpaid`, `Handed over` and `Mark paid`.

## How to get to it (user POV)

- Crew: `My Haulers` → the Hauler → `Pickups` → a Pickup; or the Hauler → `Unpaid`. A Pickup page has no link back to the Hauler, so go through `My Haulers`.
- Customer: `My Orders`.

## Driving it with verify-tuantuan

- Seed: Alice's last-Saturday Hand-off (Last week's market, $8.00) is handed over and paid in cash; her and Bob's Farm produce Hand-offs this Saturday are neither. Bob is the only New Customer.
- The journey uses a fresh Customer per run so it doesn't change what other journeys read. She orders Midweek persimmons (no limit) for `Usual spot`, because repeated runs on Farm produce use up the Bok choy limit the ordering journey needs.
- Get the Join Link from the Hauler page; the joining journey resets it.
- Scope by the Customer's name: `within('.hand-off', text: name)`, and use `nav 'Mark paid $6.00', scope: find('.hand-off', text: name)`.
- **Proof.** `journeys/hand-offs.rb`: snaps of the Pickup list with `New` and `Owes`, after `Mark paid`, the Crew's change, the Unpaid list, the Customer's `My Orders`, after `Handed over`, the Customer list, and after `Undo` (Mei New again, then handed over for real), with `db` read-backs of the Payments, handed-over time (cleared by `Undo`), balance and `new_customer?`.

## Gotchas

- Alice has two Hand-offs at the usual spot (this week's and last week's); scope `My Orders` by a Haul name.
