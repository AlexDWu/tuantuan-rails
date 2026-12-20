# Tuantuan verification map

This folder is the maintained source for verifying Tuantuan's user-facing behaviour. Read this index before driving, then use the matching feature file as the recipe. Each feature has a journey in `../journeys/` that drives it end to end. Terms follow `GLOSSARY.md`: the code still says Item where the glossary says Product.

## Baseline preconditions

- A run launched with `eval "$(.claude/skills/verify-tuantuan/scripts/verify launch)"` and a passing `verify doctor`.
- Seed data is `test/fixtures`, loaded at launch. Close times are relative to launch time:

| Haul | Status | Cutoff | Items (max) | Orders |
|---|---|---|---|---|
| Farm produce | open | launch + 3 days | Bok choy (5), Eggs (dozen) (3) | alice: Bok choy 2, Eggs 1. bob: Bok choy 4, no Eggs line (Eggs was added after he ordered). |
| Midweek persimmons | open | launch + 1 day | none | none |
| Next week's market | draft | launch + 10 days | Honey (no limit) | none |
| Last week's market | open | launch − 1 day (closed) | Melon (2) | alice: Melon 1 |

- Seed Hauler: “Jenny’s Gilroy Haul” (link name `jenny`), with Jenny as its Owner and her daughter Lily as Crew. Every seeded Haul belongs to it.
- Seed people: Jenny `+14155550101` is the Owner; Lily `+14155550120` is Crew; Alice `+14155550102` and Bob `+14155550103` are Customers. Everyone signs in with the fixed code `123456`. Request rate limits are raised to 1000 an hour in development, so journeys can sign in as often as they need.
- Journeys add records (new users, a Haul, an order) but don't change the seeded rows other journeys read, so the journeys can run in any order on one run. For a clean slate, stop and launch a new run.

## Driving conventions

- Use `nav` for every click or submit that changes the page, and give it the destination's `<h1>` or some text only that page shows.
- Scope repeated fields with `within('.card', text: '<item name>')`. Every Item on the order form has a field labelled `Quantity`.
- Read tables by header, and compare order lines by item name. Item columns and order lines follow item id, which isn't the order items were added in.
- Make new phone numbers unique per run with a timestamp (`format('+1415%07d', Time.now.to_i % 10_000_000)`), as the journeys do, so the first-time name page shows.

## Proof and skip reporting

- Snap each user action's result, and back every write with a `db` read-back.
- Report the journey, the run id, the `RESULT` line, and any `WARN` lines.
- If a path can't be reached, report the attempted step and the missing precondition. Don't report it as verified through a different path.

## Gotchas

- **Input stops reaching the page after a few Turbo swaps.** After about 3-5 Turbo navigations in one browser, Chrome stops delivering synthetic clicks and keystrokes to the page. Nothing reaches the document (not even `pointerdown`), whether through WebDriver or raw DevTools `Input` events. Scripts, `Turbo.visit` and DOM-dispatched events still work, and Turbo is idle. Seen in headless Chrome 155 and 159 and in a visible Chrome 159 window. Chrome 150 timed out talking to the renderer instead. Never seen with Turbo's JavaScript blocked. It isn't known whether a person's real mouse is affected; check by hand before treating it as a product bug. `nav`, `fill_in` and `click_on` detect the loss, switch to DOM events for the rest of that journey, and log a `WARN`. So the first few steps of each journey use real input, and later steps may not.
- **Turbo swaps pages asynchronously.** Reading or clicking straight after a click can hit the previous page. Haul pages all have an `Order Form` link, so the old page's link looks valid. `nav` waits for the destination.
- **Proof of sign-in is `Signed in as <name>`.** It shows at the top of every page for a signed-in person who has a name. The footer (`My Haulers`, `My Orders`, `Log Out`) shows only when signed in. A partial match on `Orders` can resolve to `My Orders` if the haul page hasn't loaded yet.
- **Quantity fields carry the Item's max as an HTML `max`.** The browser refuses to submit a value over it, so the server's limit check can't be reached by typing in the form.
- **Non-image uploads will crash the page (product gap).** Item and order views fall back to `image_tag "placeholder.png"`, and that asset doesn't exist (`Propshaft::MissingAssetError`). Journeys only upload a PNG. Not driven yet.
- **Shared with your dev setup:** `log/development.log` and the Tailwind build in `app/assets/builds/`. Everything else is per run.

## Features

- [Sign in](./sign-in.md): phone number and texted code (fixed code `123456` here), a bad number, a wrong code, Log Out, and a first sign-in that asks for a name.
- [Hauler setup](./hauler-setup.md): a person starts a Hauler (taken and reserved link names refused), becomes its Owner, and creates a Haul under it; someone not on the Crew gets a 404.
- [Crew](./crew.md): the Owner adds her daughter to the Crew by phone number, the daughter signs in and edits a Haul, sees the Crew without Add or Remove, and loses access once the Owner removes her.
- [Haul setup](./haul-setup.md): a Hauler creates a Haul, adds Items (with a limit and an image), and opens it for orders.
- [Ordering through a shared link](./ordering.md): a new Customer opens a Haul's link, signs in with a code, places and changes an order, and is refused on draft and closed Hauls.
- [Haul orders table](./haul-orders.md): the Hauler's per-Haul orders table, and a Customer's My Orders list.
