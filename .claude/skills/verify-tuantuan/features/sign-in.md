# Sign in

People sign in with their phone number and a one-time code texted to them (ADR 0001). The code is typed into the next page in the same tab, so it works inside WeChat's in-app browser. Every page except sign-in requires it, and a signed-out visitor is sent to the sign-in page and returned to where they were going afterwards. The first time a number signs in, the person is asked for the name their Hauler knows them by. Sessions last a long time (a permanent signed cookie).

The dev server uses the fake code sender: it texts nothing and accepts only the fixed code `123456`, for any number. Production uses Twilio Verify. Code requests are rate-limited per phone number and per IP; development raises the limits to 1000 an hour, so the limit is proven by request tests, not here.

## Sub-features

- `signin-required`: a signed-out visit to any page shows the sign-in page ("Enter your phone number and we’ll text you a code").
- `signin-bad-number`: something that isn't a phone number shows "Enter a valid phone number".
- `signin-code-page`: `Text me a code` goes to "Enter your code", which shows the number in E.164 (`(415) 555-0101` becomes `+14155550101`).
- `signin-wrong-code`: a wrong code shows "That code didn’t work".
- `signin-ok`: the fixed code signs the person in and returns them to the page they asked for, with `Signed in as <name>` at the top.
- `signin-first-time`: a number never seen before is asked `Your name` before carrying on. The database gets a User, a `phone` Identity and a Session.
- `signout`: the footer's `Log Out` asks "Are you sure?" and signs the person out.
- Not driven: rate limits (raised in development; see `test/integration/sign_in_test.rb`).

## How to get to it (user POV)

- Open any page while signed out, e.g. `/haulers` or a shared Haul link. Or go to `/session/new`.
- Use `Log Out` in the footer.

## Driving it with verify-tuantuan

Preconditions:

- A launched run with a passing doctor. Seed people: Jenny `+14155550101`, Alice `+14155550102`, Bob `+14155550103`.

- **Redirect.** `visit '/haulers'` while signed out. The sign-in page shows.
- **Bad number.** Fill `Phone number` with `call me`, then `nav 'Text me a code', text: 'Enter a valid phone number'`.
- **Code page.** Fill `Phone number` with `(415) 555-0101`, then `nav 'Text me a code', heading: 'Enter your code'`. The page says `We texted a code to +14155550101`.
- **Wrong code.** Fill `Code` with `000000`, then `nav 'Sign in', text: 'That code didn’t work'`.
- **Sign in.** Fill `Code` with `FIXED_CODE`, then `nav 'Sign in', heading: 'My Haulers'`. The page shows `Signed in as Jenny` and the path is `/haulers`.
- **Log out.** `accept_confirm { click_on 'Log Out' }`. The sign-in page returns.
- **Helper.** `sign_in_as 'alice'` shows `Signed in as Alice`.
- **First sign-in.** With a new number, go through the code page, then `nav 'Sign in', heading: 'Your name'`, fill `Name`, `nav 'Save', text: 'Signed in as <name>'`. (`sign_in_as '<number>', name: '<name>'` does the same.)
- **Proof.** Snap each state, and confirm the new person with `db`: name, identities `[["phone", number]]`, one session. The journey is `journeys/sign-in.rb`.

## Gotchas

- The `Name` field is `required`, so the browser blocks an empty name; the server's "can't be blank" is proven by request tests.
- Use a fresh number per run for the first-sign-in path. A number that already has a name skips the name page.
- `sign_in_as` starts a fresh session. To prove "return to where I was", sign in by hand after visiting the page, as `journeys/ordering.rb` does.
