# Copy a Haul and add from history

Spec journey 1: Jenny copies last week's Haul, adjusts it and opens it (ADR 0008). A new Haul can start as a copy of any earlier Haul of the same Hauler. The copy is a draft with the same Products, Sizes, prices and photos. The photos re-use the same stored files, and each copied Haul and Product remembers its source (`copied_from`). While setting up a Haul, "Add from history" searches every Product the Hauler has offered before, shows the newest one for each name, and brings one back with its photo, Sizes and last prices.

## Sub-features

- `copy-link`: a Haul page's `Copy this Haul` link opens `New Haul` with `Start from` set to that Haul.
- `copy-create`: `Start from` (a select: `Start from scratch`, or `Copy <name> (<cutoff date>)`) plus `Name` and `Close time` → `Create Haul` makes a draft with the source's Products, Sizes, prices and photos.
- `copy-adjust`: editing a copied Product (`Edit <name>` → `Save Product`) changes only the copy, and keeps its photos.
- `history-search`: the Haul page's `Search past Products` field and `Search` button open `Add from history`. Each name shows once: the Product from the Haul with the latest Cutoff, outside this Haul. A name already in this Haul says `Already in this Haul` and has no button.
- `history-add`: `Add <name>` copies that Product into the Haul. The flash says `<name> added`.
- Not driven (request tests cover them): copying another Hauler's Haul or bringing back their Product is a 404, a failed copy (short name) saves nothing, and deleting the source Haul leaves the copy and its photos alone.

## How to get to it (user POV)

- `My Haulers` → the Hauler → a Haul → `Copy this Haul`. Or `New Haul` and pick from `Start from`.
- A Haul page → `Add from history` section → type in `Search past Products` → `Search`.

## Driving it with verify-tuantuan

The journey is `journeys/copy-haul.rb`. It builds its own "last week" Haul through the UI (Persimmons with a photo, Full box $45 and Half box $25 at 0.5), so it doesn't change seeded rows.

- **Copy.** On last week's Haul, `nav 'Copy this Haul', heading: 'New Haul'`, check `Start from` is preselected, fill `Name` and `Close time`, then `nav 'Create Haul', heading: name`. Expect `status: draft`, both Sizes with prices, and a rendering photo.
- **Adjust.** `nav 'Edit Persimmons', heading: 'Edit Persimmons'`, set `product_sizes_attributes_0_price` to 48, `nav 'Save Product', text: 'Persimmons saved'`. The card shows $48.00 and still has its photo.
- **Add from history.** `fill_in 'Search past Products', with: 'lych'`, `nav 'Search', heading: 'Add from history'`, then `nav 'Add Lychees', text: 'Lychees added'`.
- **Open.** `nav 'Open for orders', text: 'Haul is open for orders'`.
- **Proof.** A `db` read-back: the copy is open and links to last week's Haul; the copied Persimmons links to its source and shares its blob (one blob); the price change is on the copy only; Lychees links to the newest past Lychees with its prices.

## Gotchas

- The Haul page has the `Add a Product` form, whose Size fields have the same ids as the edit page's. Wait for the `Edit <name>` heading before filling, or you'll type into the Haul page's form.
- On a fresh run, Lychees comes back from the seeded `Farm produce`. On later drives in the same run, an earlier drive's copy is newer, so history offers that one. The journey checks "newest", not a Haul name.
- Seeded Products have no photos, so the history card for Lychees shows none.
