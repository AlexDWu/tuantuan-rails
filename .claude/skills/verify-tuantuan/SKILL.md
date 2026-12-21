---
name: verify-tuantuan
description: Drive the Tuantuan Rails web app in a real browser against an isolated, seeded dev server and capture proof (screenshots, page text, database state) that a user-facing change works. Use to verify or reproduce behaviour of sign-in, Haulers and their Crew, Hauls, Products and Sizes, copying a Haul and adding Products from history, Hauler pages and Haul links (and their redirects), the Join Link and what Visitors see, the Customer list and removing Customers, ordering through a shared link, the Cutoff and Crew editing of Orders, Pickups and Hand-offs (choosing a Pickup, the per-Pickup list and packing list), Delivery (delivery fees, choosing Delivery with an address, the per-day Delivery list), handing over Hand-offs and Payments (Mark paid, owed or credit after a change, the Unpaid list, New Customers), the Hauler's orders table, the shopping list, or resolving a Shortfall, or whenever a PR needs evidence that it works in the running app.
---

# Verify Tuantuan

Proves behaviour in the running app the way a Hauler or Customer would use it: a real Rails dev server, headless Chrome, real forms and links. Tests (`bin/rails test`, `bin/rails test:system`) prove code paths; this proves the app.

Everything goes through one script, run from the repo root:

```sh
V=.claude/skills/verify-tuantuan/scripts/verify
```

The feature map in [features/README.md](features/README.md) lists what to drive and what proves each feature. Read it before driving, and read the matching feature file before changing its journey.

## Launch

```sh
eval "$($V launch)"          # or: eval "$($V launch my-run-name)"
```

This creates `tmp/verify/runs/$VERIFY_RUN/` with its own SQLite database (`db.sqlite3`), upload folder (`storage/`) and pid file. It loads `db/schema.rb`, loads `test/fixtures` as seed data, builds Tailwind once, and starts `bin/rails server` in development on the first free port in 3101-3199. It's ready when it prints `export VERIFY_RUN=...`, which means the sign-in page rendered from the new database. Setup output goes to `setup.log` and the server log to `server.log` in the run folder.

People sign in with a phone number and a texted code. The dev server uses the fake code sender, which texts nothing and accepts only the fixed code `123456` for any number. Seed people are Jenny `+14155550101` (Owner of the seed Hauler “Jenny’s Gilroy Haul”, which has every Haul), her daughter Lily `+14155550120` (Crew on it), Alice `+14155550102` and Bob `+14155550103` (Customers), and Ray `+14155550130` (a Removed Customer). Any other number signs in as a new person, a Visitor until they open the Join Link,, who is asked for a name first. The seeded Hauls and orders are listed in [features/README.md](features/README.md).

Runs are isolated, so several can run side by side and none touches your own `bin/dev` server on port 3000, `storage/development.sqlite3`, or `storage/`. Each command acts on the run named by `$VERIFY_RUN`, so export it in every shell that drives.

## Doctor

```sh
$V doctor
```

Read-only. Checks that the server process is alive, owns the port, has this run's database open (and not `storage/development.sqlite3`), answers `/up`, renders the sign-in page, signs Jenny in with the fixed code (through curl), and has the seed users. It warns if `HEAD` moved since launch. Run it before the first drive, and again after any failed drive. If it fails, `$V stop` and launch again. Never drive a run whose doctor fails, and never point the scripts at a server this skill didn't launch.

## Drive

```sh
$V drive .claude/skills/verify-tuantuan/journeys/ordering.rb     # one feature
$V drive .claude/skills/verify-tuantuan/journeys/*.rb            # the whole map
```

A journey is a Ruby file run with the Capybara DSL (`visit`, `within`, `find`, `all`, `attach_file`, `accept_confirm`, ...) against the run's server, plus these helpers from `scripts/driver.rb`:

| Helper | What it does |
|---|---|
| `sign_in_as(who, name: nil)` | Fresh session, then signs in through the real phone and code pages with the fixed code, and waits for `Signed in as`. `who` is a seed person (`'jenny'`, `'lily'`, `'alice'`, `'bob'`, `'ray'`) or an E.164 number. For a new number, pass `name:` to answer the first-time name page. |
| `nav(locator, heading: \| text:, scope: page)` | Clicks a link or button that changes the page and waits until an `<h1>` contains `heading` (or the page shows `text`) and Turbo has settled. Use it for every navigating click and form submit. To pick one of several same-named links, pass `scope:` an element (don't wrap `nav` in `within`). |
| `fill_in(locator, with:)` | Types into a field and confirms the value landed. |
| `choose(locator)` | Picks a radio button by its label and confirms it took. |
| `snap(label)` | Saves a numbered screenshot, the HTML, and the URL plus visible text. |
| `expect_text`, `expect_no_text`, `check(bool, what)` | Record a PASS or FAIL line. A FAIL fails the journey but the journey keeps going. |
| `FIXED_CODE` | The fake sender's code, `123456`, for journeys that type the code themselves. |
| `db(ruby)` | Runs Ruby against this run's database with `rails runner` and returns the JSON it prints, e.g. `db("print Order.count.to_json")`. |

Each journey gets a fresh browser. `drive` exits 0 only if every journey passes. An exception stops that journey, snaps `error`, and moves on to the next.

For a new or changed feature, copy the closest journey to a scratch file, edit it, drive it, and fold it back into `journeys/` and the feature map when it's worth keeping. To check the database by hand, use `$V db 'print Haul.pluck(:name, :status).to_json'`.

Prefer stable handles: link and button text, field labels, `<h1>` text, and the `.card` blocks that wrap each Product. Don't use coordinates or `nth`.

## Evidence

Every drive writes to `tmp/verify/evidence/$VERIFY_RUN/<journey>/`:

- `steps.log`: every action, PASS/FAIL line, `db` query and result, and the final `RESULT pass` or `RESULT fail (n)`.
- `NN-label.png`, `NN-label.html`, `NN-label.txt`: one set per `snap`, in step order.

Proof standards:
- Drive the real user path: real links, forms and redirects. Don't use test-only routes or set records up through `db`, except to read them back.
- Snap the result of each action, not just the final screen.
- Back every write with a `db` read-back (the order lines, the Haul's status, the uploaded file on disk).
- A `WARN` line means real input didn't reach the page and the step used a DOM event instead (see the first gotcha in [features/README.md](features/README.md)). Quote the WARN lines when you report, so a reviewer knows which steps weren't pointer or keyboard driven.

For a PR, attach or link the relevant PNGs and quote the PASS lines and `RESULT` from `steps.log`.

## Cleanup

```sh
$V stop      # stops $VERIFY_RUN's server and deletes tmp/verify/runs/$VERIFY_RUN
$V list      # shows runs and whether their server is still alive
```

`stop` kills only the pid this run started, never by process name, and deletes only that run's folder. Evidence in `tmp/verify/evidence/` survives `stop`. Delete it yourself when it's no longer needed. Run `stop` after every run, including failed ones, and use `list` to find strays.

## Helpers

- `scripts/verify`: the control script above (`launch`, `doctor`, `drive`, `db`, `stop`, `list`). Run it with no arguments for usage.
- `scripts/driver.rb`: the Capybara and Selenium runner that `verify drive` calls. It uses the `capybara` and `selenium-webdriver` gems already in the Gemfile, and the installed Google Chrome. Selenium Manager fetches a matching chromedriver.
- `journeys/*.rb`: one journey per feature in the map.
- `test/fixtures/files/`: the upload files the journeys use (`persimmons.png`, `persimmons.heic`, `notes.txt`), shared with the Rails tests. The icons in `public/` are empty files, so don't upload those.

The app side is one dev-only switch: when `VERIFY_STORAGE_ROOT` is set, `config/environments/development.rb` stores uploads with the `verify` service from `config/storage.yml` in that folder.
