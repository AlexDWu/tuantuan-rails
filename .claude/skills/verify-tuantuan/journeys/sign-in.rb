# frozen_string_literal: true

# Feature: features/sign-in.md
stamp = Time.now.strftime('%H%M%S')

visit '/hauls'
expect_text 'You need to sign in or sign up before continuing', 'signed-out visitor is sent to the sign-in page'
snap 'signed-out-redirect'

fill_in 'Email', with: 'jenny@example.com'
fill_in 'Password', with: 'wrong-password'
nav 'Log in', text: 'Invalid Email or password'
snap 'wrong-password'

sign_in_as 'jenny@example.com'
snap 'signed-in'

accept_confirm { click_on 'Log Out' }
expect_text 'You need to sign in or sign up before continuing', 'Log Out signs the user out'
snap 'logged-out'

email = "verify-signup-#{stamp}@example.com"
visit '/users/sign_in'
nav 'Sign up', text: 'Password confirmation'
fill_in 'Email', with: email
fill_in 'Password', with: 'password'
fill_in 'Password confirmation', with: 'password'
nav 'Sign up', text: "hello #{email}"
snap 'signed-up'
check(db("print User.exists?(email: #{email.dump}).to_json") == true, 'database: sign-up stored the user')
