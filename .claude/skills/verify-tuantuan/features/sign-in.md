# Sign in and sign up

Users sign in with email and password through Devise. Every page except sign-in and sign-up requires it, and a signed-out visitor is sent to the sign-in page. New users can sign up from there.

## Sub-features

- `signin-required`: a signed-out visit to any page redirects to sign-in with "You need to sign in or sign up before continuing."
- `signin-wrong-password`: a wrong password shows "Invalid Email or password."
- `signin-ok`: a correct password lands on the Hauls page, which greets `hello <email>`.
- `signout`: the footer's `Log Out` asks "Are you sure?" and signs the user out.
- `signup`: `Sign up` creates a user and signs them in.

## How to get to it (user POV)

- Open any page while signed out, e.g. `/hauls` or a shared Haul link.
- Use the `Sign up` link under the sign-in form.
- Use `Log Out` in the footer.

## Driving it with verify-tuantuan

Preconditions:

- A launched run with a passing doctor. The seed user `jenny@example.com` has password `password`.

- **Redirect.** `visit '/hauls'` while signed out. The page shows "You need to sign in or sign up before continuing."
- **Wrong password.** Fill `Email` with jenny's address and `Password` with anything else, then `nav 'Log in', text: 'Invalid Email or password'`.
- **Sign in.** `sign_in_as 'jenny@example.com'`. The page shows `hello jenny@example.com`.
- **Log out.** `accept_confirm { click_on 'Log Out' }`. The sign-in page returns with the "You need to sign in" message.
- **Sign up.** From `/users/sign_in`, `nav 'Sign up', text: 'Password confirmation'`, fill `Email`, `Password` and `Password confirmation`, then `nav 'Sign up', text: "hello #{email}"`.
- **Proof.** Snap each state, and confirm with `db("print User.exists?(email: ...).to_json")`. The journey is `journeys/sign-in.rb`.

## Gotchas

- Seeing "Hauls" doesn't prove sign-in, because the footer's `My Hauls` link is there even when signed out.
- Sign-up is open to anyone and has no email confirmation. ADR 0001 plans SMS one-time codes instead; when that lands, this feature and `sign_in_as` need rewriting.
- Use a fresh email per run. A taken email fails with "Email has already been taken".
