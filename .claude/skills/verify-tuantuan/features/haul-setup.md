# Haul setup

A Crew member creates a Haul under their Hauler with a name and a cutoff (`Close time`), adds Items (each with an optional maximum quantity and images), then opens it so Customers can order. New Hauls start as drafts.

## Sub-features

- `haul-create`: the Hauler's page → `New Haul` → name and close time → the Haul page shows `status: draft`.
- `haul-validate`: names under 3 characters are refused with "Name is too short".
- `item-add`: the `Add an item:` form adds an Item card with its name, `max quantity`, and images.
- `item-image`: uploaded images show as thumbnails, and the file is stored.
- `haul-open`: `Open for orders` shows "Haul is open for orders" and `status: open`, and the button disappears.
- Not driven yet: `haul-edit` (`Edit`), `haul-delete` and `item-delete` (`Delete` / `Delete Item`, both behind an "Are you sure?" confirm).

## How to get to it (user POV)

- `My Haulers` in the footer → the Hauler → `New Haul`.
- `My Haulers` → the Hauler → a Haul's name → its page, which has the item form, `Open for orders`, `Edit`, `Delete`, `Order Form` and `Orders`.

## Driving it with verify-tuantuan

Preconditions:

- Signed in as Jenny (`sign_in_as 'jenny'`), the Owner of “Jenny’s Gilroy Haul”. Open it first: `nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"`.
- A Haul name that doesn't exist yet (the journey adds a timestamp).

- **Refuse a short name.** `nav 'New Haul', heading: 'New Haul'`, fill `Name` with `ab` and `Close time` with a `Time` 3 days ahead, then `nav 'Create Haul', text: 'Name is too short'`.
- **Create.** Fill a real name and the close time, then `nav 'Create Haul', heading: name`. The page shows `status: draft`.
- **Add an Item with a limit and an image.** `within('form.card')`, fill `Name` with `Persimmons` and `Max quantity` with `4`, then `attach_file 'Images', '.claude/skills/verify-tuantuan/fixtures/persimmons.png'`. `nav 'Create Item', text: 'max quantity: 4'`. A `.card img` thumbnail appears and renders (its `naturalWidth` is above 0).
- **Add an Item without a limit.** Fill `Name` with `Honey` in the same form, then `nav 'Create Item', text: 'Honey'`.
- **Open.** `nav 'Open for orders', text: 'Haul is open for orders'`. The page shows `status: open` and no `Open for orders` button.
- **Proof.** Snaps of each step, plus a `db` read-back of the Haul's status, each Item's name, max and image count, and that the image file exists in the run's storage. The journey is `journeys/haul-setup.rb`.

## Gotchas

- Scope the item form with `within('form.card')`. The page has no other `Name` field today, but the scope keeps the journey stable if one is added.
- `Close time` is a `datetime-local` input. Pass a Ruby `Time` to `fill_in`, which Capybara sets directly.
- Uploads go to the run's `storage/`, not your `storage/` (the `verify` Active Storage service).
- Only upload images. A non-image file renders a fallback `placeholder.png` that doesn't exist, and the page errors (see the README gotchas).
- Upload `fixtures/persimmons.png`, not the icons in `public/`. `public/apple-touch-icon*.png` are 0-byte files: Active Storage accepts them, but libvips can't build the thumbnail, so the image request returns 500 and shows a broken image.
- Checking that `.card img` exists isn't enough. The tag is there even when its image request fails, so check `naturalWidth`.
- `Open for orders` is a `button_to` form, so `nav` finds it as a button.
