# frozen_string_literal: true

# Feature: features/sign-in.md
# A fresh fictional number per run, so the first-sign-in name step always shows.
new_phone = format('+1415%07d', Time.now.to_i % 10_000_000)

visit '/haulers'
expect_text 'Enter your phone number and we’ll text you a code', 'signed-out visitor is sent to the sign-in page'
snap 'signed-out-redirect'

fill_in 'Phone number', with: 'call me'
nav 'Text me a code', text: 'Enter a valid phone number'
snap 'invalid-phone'

fill_in 'Phone number', with: '(415) 555-0101'
nav 'Text me a code', heading: 'Enter your code'
expect_text 'We texted a code to +14155550101', 'the code page shows the number normalised to E.164'
snap 'code-page'

fill_in 'Code', with: '000000'
nav 'Sign in', text: 'That code didn’t work'
snap 'wrong-code'

fill_in 'Code', with: FIXED_CODE
nav 'Sign in', heading: 'My Haulers'
expect_text 'Signed in as Jenny', 'the fixed code signs Jenny in and returns her to /haulers'
check(URI(page.current_url).path == '/haulers', 'back on the page she first asked for')
snap 'signed-in'

accept_confirm { click_on 'Log Out' }
expect_text 'Enter your phone number', 'Log Out signs the person out'
visit '/haulers'
expect_text 'Enter your phone number', 'after Log Out, pages ask for sign-in again'
snap 'logged-out'

sign_in_as 'alice'
expect_text 'Signed in as Alice', 'sign_in_as works for a seed person'
snap 'helper-signed-in'

# First sign-in with a new number asks for a name, then lands on My Haulers.
Capybara.reset_sessions!
visit '/session/new'
fill_in 'Phone number', with: new_phone
nav 'Text me a code', heading: 'Enter your code'
fill_in 'Code', with: FIXED_CODE
nav 'Sign in', heading: 'Your name'
snap 'first-sign-in-name'
fill_in 'Name', with: 'Carol'
nav 'Save', text: 'Signed in as Carol'
snap 'first-sign-in-done'

person = db("u = User.find_by!(phone: #{new_phone.dump}); print({ name: u.name, identities: u.identities.pluck(:provider, :uid), sessions: u.sessions.count }.to_json)")
check(person == { 'name' => 'Carol', 'identities' => [['phone', new_phone]], 'sessions' => 1 },
      'database: new person stored with their name, a phone identity and one session')
