# Tuantuan

Software for Haulers: people who bring produce from farms and wholesale markets into the city and sell it to a circle of regular Customers. A Hauler sets up a Haul (one trip's worth of products, open until a cutoff time) and shares a link; Customers order through it.

Built with Rails 8.1, SQLite, Hotwire, Tailwind CSS v4 and Active Storage. People sign in with their phone number and a texted one-time code (ADR 0001).

## Requirements

- Ruby 3.4.13 (see `.ruby-version`; `mise install` works)
- [libvips](https://www.libvips.org/) for image variants: `brew install vips` on macOS, `apt-get install libvips` on Debian/Ubuntu
- Google Chrome, for system tests

No Node.js, Redis or separate database server is needed. Tailwind runs as a standalone binary through the `tailwindcss-ruby` gem.

## Setup

```sh
bin/setup              # installs gems, prepares the database, then starts bin/dev
bin/setup --skip-server
```

## Running the app

```sh
bin/dev
```

This starts the Rails server on http://localhost:3000 and the Tailwind watcher (see `Procfile.dev`).

In development and test no texts are sent: sign in with any phone number and the fixed code `123456` (`config.x.sign_in_codes` in `config/environments/`). `bin/rails db:fixtures:load` adds Jenny (`415 555 0101`), Alice (`415 555 0102`) and Bob (`415 555 0103`). If pages look unstyled, the CSS build in `app/assets/builds/` is missing: run `bin/dev` or `bin/rails tailwindcss:build`.

## Tests and linting

```sh
bin/rails test          # model and request tests
bin/rails test:system   # browser tests (headless Chrome)
bin/rubocop
```

CI runs all three on every pull request (`.github/workflows/ci.yml`).

## Configuration

| Variable        | Purpose                                         | Default                           |
| --------------- | ----------------------------------------------- | --------------------------------- |
| `MAILER_SENDER` | From address for application emails            | `Tuantuan <no-reply@example.com>` |

Production keeps four SQLite databases in `storage/`: the app's data, plus Solid Cache, Solid Queue and Solid Cable. Credentials need `config/master.key` or `RAILS_MASTER_KEY`. Production sends sign-in codes through Twilio Verify and needs `twilio.account_sid`, `twilio.auth_token` and `twilio.verify_service_sid` in the credentials.

## Project docs

- `GLOSSARY.md`: domain language (Hauler, Haul, Customer)
- `docs/adr/`: architecture decisions
