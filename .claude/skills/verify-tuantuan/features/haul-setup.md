# Haul setup

A Hauler creates a Haul with a name and a cutoff (`Close time`), adds Items (each with an optional maximum quantity and images), then opens it so Customers can order. New Hauls start as drafts.

## Sub-features

- `haul-create`: `New Haul` → name and close time → the Haul page shows `status: draft`.
- `haul-validate`: names under 3 characters are refused with "Name is too short".
- `item-add`: the `Add an item:` form adds an Item card with its name, `max quantity`, and images.
- `item-image`: uploaded images show as thumbnails, and the file is stored.
- `item-image-type`: a file that isn't a PNG, GIF, JPEG, WebP or HEIC is refused with "Images must be PNG, GIF, JPEG, WebP or HEIC", and the form keeps what was typed.
- `haul-open`: `Open for orders` shows "Haul is open for orders" and `status: open`, and the button disappears.
- Not driven yet: `haul-edit` (`Edit`), `haul-delete` and `item-delete` (`Delete` / `Delete Item`, both behind an "Are you sure?" confirm).

## How to get to it (user POV)

- `My Hauls` in the footer → `New Haul`.
- `My Hauls` → a Haul's name → its page, which has the item form, `Open for orders`, `Edit`, `Delete`, `Order Form` and `Orders`.

## Driving it with verify-tuantuan

Preconditions:

- Signed in as `jenny@example.com`.
- A Haul name that doesn't exist yet (the journey adds a timestamp).

- **Refuse a short name.** `nav 'New Haul', heading: 'New Haul'`, fill `Name` with `ab` and `Close time` with a `Time` 3 days ahead, then `nav 'Create Haul', text: 'Name is too short'`.
- **Create.** Fill a real name and the close time, then `nav 'Create Haul', heading: name`. The page shows `status: draft`.
- **Refuse a non-image.** `within('form.card')`, fill `Name` with `Leaflet` and `attach_file 'Images', 'test/fixtures/files/notes.txt'`, then `nav 'Create Item', text: 'Images must be PNG, GIF, JPEG, WebP or HEIC'`. The `Name` field still says `Leaflet`.
- **Add an Item with a limit and an image.** `within('form.card')`, fill `Name` with `Persimmons` and `Max quantity` with `4`, then `attach_file 'Images', 'test/fixtures/files/persimmons.png'`. `nav 'Create Item', text: 'max quantity: 4'`. A `.card img` thumbnail appears and renders (its `naturalWidth` is above 0).
- **Add an Item without a limit, with an HEIC photo.** Fill `Name` with `Honey` in the same form and `attach_file 'Images', 'test/fixtures/files/persimmons.heic'` (what iPhone Photos stores), then `nav 'Create Item', text: 'Honey'`. Both `.card img` thumbnails render; the HEIC one is converted to PNG, since browsers can't show HEIC.
- **Open.** `nav 'Open for orders', text: 'Haul is open for orders'`. The page shows `status: open` and no `Open for orders` button.
- **Proof.** Snaps of each step, plus a `db` read-back that no `Leaflet` Item exists, the Haul's status, each Item's name, max and image count, and that the image file exists in the run's storage. The journey is `journeys/haul-setup.rb`.

## Gotchas

- Scope the item form with `within('form.card')`. The page has no other `Name` field today, but the scope keeps the journey stable if one is added.
- `Close time` is a `datetime-local` input. Pass a Ruby `Time` to `fill_in`, which Capybara sets directly.
- Uploads go to the run's `storage/`, not your `storage/` (the `verify` Active Storage service).
- `attach_file` ignores the field's `accept` list, the way a user picking "All files" would, so the server-side type check is what's being tested.
- A non-image stored before the type check existed isn't shown at all.
- Upload `test/fixtures/files/persimmons.png`, not the icons in `public/`. `public/apple-touch-icon*.png` are 0-byte files: with no bytes to sniff, Active Storage goes by the `.png` name and the type check accepts them, but libvips can't build the thumbnail, so the image request returns 500 and shows a broken image.
- Checking that `.card img` exists isn't enough. The tag is there even when its image request fails, so check `naturalWidth`.
- `Open for orders` is a `button_to` form, so `nav` finds it as a button.
