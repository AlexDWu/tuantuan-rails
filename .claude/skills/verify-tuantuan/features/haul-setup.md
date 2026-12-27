# Haul setup

A Crew member creates a Haul under their Hauler with a name and a `Cutoff`, adds Products (each with an optional limit, photos, and one or more Sizes with a price and how much of the Product each uses), then opens it so Customers can order. New Hauls start as drafts. Products can also be added once the Haul is open.

## Sub-features

- `haul-create`: the Hauler's page → `New Haul` → `Start from` left at `Start from scratch`, name and Cutoff → the Haul page shows `status: draft`.
- `haul-validate`: names under 3 characters are refused with "Name is too short".
- `product-add`: the `Add a Product` form adds a Product card with its name, `limit`, Sizes (`Full box (uses 1) $45.00`, `Half box (uses 0.5) $25.00`) and photos. The flash says `<name> added`.
- `product-photo`: uploaded photos show as thumbnails, and the file is stored. An HEIC photo (what iPhone Photos stores) shows as a PNG thumbnail.
- `product-photo-type`: a file that isn't a PNG, GIF, JPEG, WebP or HEIC is refused with "Photos must be PNG, GIF, JPEG, WebP or HEIC", and the form keeps what was typed.
- `haul-open`: `Open for orders` shows "Haul is open for orders" and `status: open`, and the button disappears.
- Not driven yet: `haul-edit` (`Edit`), `product-edit` (`Edit <name>`, change a price or add a Size), `haul-delete` and `product-delete` (`Delete` / `Delete <name>`, both behind an "Are you sure?" confirm), and adding a Product to an open Haul (covered by request tests).

## How to get to it (user POV)

- `My Haulers` in the footer → the Hauler → `New Haul`.
- `My Haulers` → the Hauler → a Haul's name → its page, which has the `Add from history` search (see [copy-haul.md](./copy-haul.md)), the `Add a Product` form, `Open for orders`, `Edit`, `Delete`, `Haul link` and `Orders`.

## Driving it with verify-tuantuan

Preconditions:

- Signed in as Jenny (`sign_in_as 'jenny'`), the Owner of “Jenny’s Gilroy Haul”. Open it first: `nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"`.
- A Haul name that doesn't exist yet (the journey adds a timestamp).

- **Refuse a short name.** `nav 'New Haul', heading: 'New Haul'`, fill `Name` with `ab` and `Cutoff` with a `Time` 3 days ahead, then `nav 'Create Haul', text: 'Name is too short'`.
- **Create.** Fill a real name and the Cutoff, then `nav 'Create Haul', heading: name`. The page shows `status: draft`.
- **Refuse a non-image.** `within('form.card')`, fill `Name` with `Leaflet`, `attach_file 'Photos', 'test/fixtures/files/notes.txt'` and one Size (`Sheet` at `1`), then `nav 'Add Product', text: 'Photos must be PNG, GIF, JPEG, WebP or HEIC'`. The `Name` field still says `Leaflet`.
- **Add a Product with a limit, a photo and two Sizes.** `within('form.card')`, fill `Name` with `Persimmons` and `Limit` with `4`, `attach_file 'Photos', 'test/fixtures/files/persimmons.png'`, then the Size rows by id: `product_sizes_attributes_0_name` `Full box`, `..._0_price` `45`, `..._1_name` `Half box`, `..._1_price` `25`, `..._1_units` `0.5`. `nav 'Add Product', text: 'Persimmons added'`. The card shows both Sizes with prices, and a `.card img` thumbnail renders (its `naturalWidth` is above 0).
- **Add a Product without a limit, with an HEIC photo.** `Honey` with one Size `Jar` at `12` and `attach_file 'Photos', 'test/fixtures/files/persimmons.heic'`, then `nav 'Add Product', text: 'Honey added'`. Both `.card img` thumbnails render; the HEIC one is converted to PNG, since browsers can't show HEIC.
- **Open.** `nav 'Open for orders', text: 'Haul is open for orders'`. The page shows `status: open` and no `Open for orders` button.
- **Proof.** Snaps of each step, plus a `db` read-back that no `Leaflet` Product exists, the Haul's status, each Product's name, limit, photo count and Sizes (name, price in cents, uses), and that the image file exists in the run's storage. The journey is `journeys/haul-setup.rb`.

## Gotchas

- Scope the Product form with `within('form.card')`. Size rows repeat the labels `Size`, `Price ($)` and `Uses`, so fill them by id (`product_sizes_attributes_<row>_<field>`). New rows start with `Uses` at 1, and a blank row is ignored.
- `Cutoff` is a `datetime-local` input. Pass a Ruby `Time` to `fill_in`, which Capybara sets directly.
- Uploads go to the run's `storage/`, not your `storage/` (the `verify` Active Storage service).
- `attach_file` ignores the field's `accept` list, the way a user picking "All files" would, so the server-side type check is what's being tested.
- A refused upload isn't kept: the re-rendered form has an empty `Photos` field, so attach again if you retry.
- A non-image stored before the type check existed isn't shown at all.
- Upload `test/fixtures/files/persimmons.png`, not the icons in `public/`. `public/apple-touch-icon*.png` are 0-byte files: with no bytes to sniff, Active Storage goes by the `.png` name and the type check accepts them, but libvips can't build the thumbnail, so the image request returns 500 and shows a broken image.
- Checking that `.card img` exists isn't enough. The tag is there even when its image request fails, so check `naturalWidth`.
- `Open for orders` is a `button_to` form, so `nav` finds it as a button.
