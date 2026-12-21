# Tuantuan verification map

This folder is the maintained source for verifying Tuantuan's user-facing behaviour. Read this index before driving, then use the matching feature file as the recipe. Each feature has a journey in `../journeys/` that drives it end to end. Terms follow `GLOSSARY.md`: Products, Sizes, Order lines and the Cutoff.

## Baseline preconditions

- A run launched with `eval "$(.claude/skills/verify-tuantuan/scripts/verify launch)"` and a passing `verify doctor`.
- Seed data is `test/fixtures`, loaded at launch. Cutoffs are relative to launch time:

| Haul | Status | Cutoff | Products (limit): Sizes | Orders |
|---|---|---|---|---|
| Farm produce | open | launch + 3 days | Bok choy (10): Bunch $3. Eggs (3): Dozen $6.50. Lychees (4 boxes): Full box $45 (uses 1), Half box $25 (uses 0.5) | alice: 2 Bunch, 1 Dozen ($12.50). bob: 4 Bunch, 1 Full box, 1 Half box ($82.00), no Eggs line (Eggs was added after he ordered). |
| Midweek persimmons | open | launch + 1 day | Persimmons (no limit): Bag $3 | none |
| Next week's market | draft | launch + 10 days | Honey (no limit): Jar $12 | none |
| Last week's market | open | launch − 1 day (closed) | Melon (2): Whole $8 | alice: 1 Whole |

- Pickups: `Usual spot` this Saturday (launch + 3 days 6 h) is offered by Farm produce and Midweek persimmons, `Jenny’s home` (launch + 1 day 4 h) only by Midweek persimmons, and last Saturday's at the usual spot by Last week's market. Seed Orders are in Hand-offs at those Pickups. See [pickups.md](./pickups.md).
- Seed Hauler: “Jenny’s Gilroy Haul” (link name `jenny`), with Jenny as its Owner and her daughter Lily as Crew. Its flat delivery fee is $5; no seeded Haul offers Delivery (see [delivery.md](./delivery.md)). Every seeded Haul belongs to it. Visitors see nothing (`Nothing`); its Join Link is `/jenny/join/JennysJoinLinkToken123456` until a journey resets it.
- Seed people: Jenny `+14155550101` is the Owner; Lily `+14155550120` is Crew; Alice `+14155550102` and Bob `+14155550103` are active Customers (Bob joined most recently); Ray `+14155550130` is a Removed Customer. Anyone else is a Visitor until they open the Join Link. Everyone signs in with the fixed code `123456`. Request rate limits are raised to 1000 an hour in development, so journeys can sign in as often as they need.
- Journeys add records (new users, a Haul, an order) but don't change the seeded rows other journeys read, so the journeys can run in any order on one run. For a clean slate, stop and launch a new run.

## Driving conventions

- Use `nav` for every click or submit that changes the page, and give it the destination's `<h1>` or some text only that page shows.
- Scope repeated fields with `within('.card', text: '<product name>')`, then fill each Size's quantity by the Size's name (`fill_in 'Half box', with: 1`); its label is the Size name and price.
- Read tables by header, and compare Order lines by Product and Size name. Columns and the order form follow Product and Size ids, which with fixtures aren't the order they were added in (Half box can come before Full box).
- Make new phone numbers unique per run with a timestamp (`format('+1415%07d', Time.now.to_i % 10_000_000)`), as the journeys do, so the first-time name page shows.

## Proof and skip reporting

- Snap each user action's result, and back every write with a `db` read-back.
- Report the journey, the run id, the `RESULT` line, and any `WARN` lines.
- If a path can't be reached, report the attempted step and the missing precondition. Don't report it as verified through a different path.

## Gotchas

- **Input stops reaching the page after a few Turbo swaps.** After about 3-5 Turbo navigations in one browser, Chrome stops delivering synthetic clicks and keystrokes to the page. Nothing reaches the document (not even `pointerdown`), whether through WebDriver or raw DevTools `Input` events. Scripts, `Turbo.visit` and DOM-dispatched events still work, and Turbo is idle. Seen in headless Chrome 155 and 159 and in a visible Chrome 159 window. Chrome 150 timed out talking to the renderer instead. Never seen with Turbo's JavaScript blocked. It isn't known whether a person's real mouse is affected; check by hand before treating it as a product bug. `nav`, `fill_in` and `click_on` detect the loss, switch to DOM events for the rest of that journey, and log a `WARN`. So the first few steps of each journey use real input, and later steps may not.
- **Turbo swaps pages asynchronously.** Reading or clicking straight after a click can hit the previous page. Haul pages all have a `Haul link`, so the old page's link looks valid. `nav` waits for the destination.
- **Proof of sign-in is `Signed in as <name>`.** It shows at the top of every page for a signed-in person who has a name. The footer (`My Haulers`, `My Orders`, `Log Out`) shows only when signed in. A partial match on `Orders` can resolve to `My Orders` if the haul page hasn't loaded yet.
- **Quantity fields have `step=1`.** The browser refuses part of a Size, so the whole-number rule and the Product limit are proven by request tests; the form shows "<n> left" for limited Products.
- **Shared with your dev setup:** `log/development.log` and the Tailwind build in `app/assets/builds/`. Everything else is per run.

## Features

- [Sign in](./sign-in.md): phone number and texted code (fixed code `123456` here), a bad number, a wrong code, Log Out, and a first sign-in that asks for a name.
- [Hauler setup](./hauler-setup.md): a person starts a Hauler (taken and reserved link names refused), becomes its Owner, and creates a Haul under it; someone not on the Crew gets a 404.
- [Crew](./crew.md): the Owner adds her daughter to the Crew by phone number, the daughter signs in and edits a Haul, sees the Crew without Add or Remove, and loses access once the Owner removes her.
- [Haul setup](./haul-setup.md): a Hauler creates a Haul, adds Products with Sizes and prices (with a limit and a photo), and opens it for orders.
- [Copy a Haul and add from history](./copy-haul.md): spec journey 1. Copy last week's Haul (Products, Sizes, prices, the same photos), adjust a price, bring a Product back from history, and open it.
- [Customers](./customers.md): the Crew's Customer list (phone, joined date, New flag), removing a Customer with an open Order (keep one, cancel another), and the Removed Customer refused by the Join Link.
- [Joining and Visitors](./joining.md): the Join Link (join with a code, reset, a Removed Customer refused), and what Visitors see under each Visitor setting.
- [Ordering through a shared link](./ordering.md): a new Customer joins through the Join Link with a code, opens a Haul's link, orders a full box and a half box with a live total, changes the order, and is refused on draft and closed Hauls.
- [Links](./links.md): a Hauler's page at `/<hauler>` listing open Hauls, Haul links at `/<hauler>/<haul>`, the closed-Haul page, old `/<sqid>` short links, and renamed link names redirecting.
- [Cutoff and Crew editing of Orders](./cutoff.md): a Customer can't change her Order after the Cutoff; the Crew change it (part Size, custom price, custom line, note) and the Customer sees "Changed by Crew"; moving the Cutoff later reopens ordering.
- [Haul orders table](./haul-orders.md): the Hauler's per-Haul orders table (a column per Size, plus totals), and a Customer's My Orders list.
- [Pickups and Hand-offs](./pickups.md): Pickup spots and Pickups, which Pickups a Haul offers, a Customer choosing one, two Hauls' Orders in one Hand-off with one total on My Orders, and the Crew's per-Pickup list and printable packing list.
- [Delivery](./delivery.md): the flat delivery fee, a Haul's Delivery date, a Customer's own fee, choosing Delivery with an address given once, one fee per Delivery across two Hauls on My Orders, and the Crew's per-day Delivery list with a one-off fee change.
- [Hand-offs and Payments](./hand-offs.md): spec journey 4. On a Pickup's list the Crew mark paid (a Payment for the balance, with a method note) and handed over; a change after payment shows as owed or credit; the Unpaid list covers every week; a Customer stops being New once handed over, and is New again if the Crew undo it; Customers see what they owe on My Orders.
- [Shopping list](./shopping-list.md): the Crew's per-Haul totals of each Product in Product units (two half boxes make one box); Customers get a 404. Tapping a Product opens its Shortfall screen.
- [Shortfall](./shortfall.md): spec journey 3. The Crew enter how much of a Product came, share it out from an oldest-first suggestion with a running count, are refused when handing out more than they got, and cancel a Product with 0.
