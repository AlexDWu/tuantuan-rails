# Shortfall

When the Crew get less of a Product than was ordered (including none), they say how much they got and decide how much each Order gets (ADR 0003). Spec journey 3.

## Sub-features

- `shortfall-received`: the Shortfall screen asks how much was received and says how much was ordered.
- `shortfall-suggestion`: every Order line for the Product, with the Customer, what they ordered, when, and a `New` badge for New Customers; amounts pre-filled oldest Order first, in Product units.
- `shortfall-count`: a running count, `Handed out X of Y`, flagged `more than you got` when over (Stimulus).
- `shortfall-refused`: saving more than received is refused with `<n> handed out but only <m> received`.
- `shortfall-save`: saving sets each line (a cleared amount removes it), marks each Order changed by Crew, and returns to the shopping list.
- `shortfall-cancel`: received 0 offers `Cancel <Product> from every Order`, which removes the Product from every Order.

## How to get to it (user POV)

- Crew: a Haul → `Shopping list` → tap a Product → enter the amount received → `Share it out`.

## Driving it with verify-tuantuan

- The journey is `journeys/shortfall.rb`. It builds its own Haul (Peaches and Figs, one `Box` Size each), Alice orders 2 Peaches and 1 Figs, then Bob 4 and 1, so seeded rows stay untouched.
- Amount fields are labelled `<Customer> gets`. Read `.allocation` rows for the `New` badge and `Ordered <time>`.
- **Check the database.** Order lines per Order after saving, and `changed_by_crew_at` set.
- **Proof.** Snaps of the suggestion, the over count, the refusal, the shopping list after, and the cancel.

## Gotchas

- New Customer means no Hand-off handed over yet (`CustomerMembership#new_customer?`). Alice collected last Saturday, so only Bob shows `New`.
- Amounts are in the Product's full units; a half box line given 1 gets 2 half boxes (request test only).
