# frozen_string_literal: true

# Feature: features/joining.md
newcomer_phone = format('+1415%07d', (Time.now.to_i + 5) % 10_000_000)
reset_phone = format('+1415%07d', (Time.now.to_i + 6) % 10_000_000)

# The Crew finds the Join Link on the Hauler's page.
sign_in_as 'jenny'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
join_link = URI(find_field('Join Link').value).path
check(join_link.start_with?('/jenny/join/'), "the Crew sees the Join Link (#{join_link})")
snap 'crew-join-link'

# Jenny shows Visitors nothing: a signed-out Visitor sees no Hauls or Products.
Capybara.reset_sessions!
visit '/jenny'
expect_text 'Only Customers of Jenny’s Gilroy Haul can see what’s on offer', 'hidden: the Hauler page tells a Visitor to become a Customer'
expect_no_text 'Farm produce', 'hidden: no Hauls listed'
snap 'visitor-hidden-hauler'
visit '/jenny/farm-produce'
expect_no_text 'Lychees', 'hidden: a Haul link shows no Products'
check(page.has_no_button?('Create Order'), 'hidden: no order form')
snap 'visitor-hidden-haul'

# A new person opens the Join Link signed out, signs in with a code, and is a Customer.
visit join_link
expect_text 'Enter your phone number', 'the Join Link asks a signed-out person to sign in'
fill_in 'Phone number', with: newcomer_phone
nav 'Text me a code', heading: 'Enter your code'
fill_in 'Code', with: FIXED_CODE
nav 'Sign in', heading: 'Your name'
fill_in 'Name', with: 'Mei'
nav 'Save', text: 'You’re a Customer of Jenny’s Gilroy Haul'
expect_text 'Farm produce', 'the new Customer sees the open Hauls'
expect_no_text 'need to be a Customer', 'no Visitor notice for a Customer'
snap 'joined'

nav 'Farm produce', heading: 'Farm produce'
# Just a half box, so the seeded limits stay as other journeys expect.
within('.card', text: 'Lychees') { fill_in 'Half box', with: 1 }
expect_text 'Total $25.00', 'live total: a half box of Lychees'
nav 'Create Order', text: 'Order successfully created'
snap 'new-customer-ordered'

state = db(<<~RUBY)
  u = User.find_by!(phone: #{newcomer_phone.dump})
  m = CustomerMembership.find_by!(user: u, hauler: Hauler.find_by!(link_name: 'jenny'))
  print({ status: m.status, joined_recently: m.joined_at > 10.minutes.ago, order_cents: u.orders.sole.total_cents }.to_json)
RUBY
check(state == { 'status' => 'active', 'joined_recently' => true, 'order_cents' => 2500 },
      "database: an active Customer who joined just now, with a $25.00 Order (#{state})")

# A Removed Customer can't come back through the Join Link.
sign_in_as 'ray'
visit join_link
expect_text 'You can’t order from Jenny’s Gilroy Haul', 'a Removed Customer gets a plain message'
snap 'removed-customer-join'
visit '/jenny/farm-produce'
check(page.has_no_button?('Create Order'), 'a Removed Customer gets no order form')
expect_text 'You can’t order from Jenny’s Gilroy Haul', 'and the same message on a Haul link'
snap 'removed-customer-haul'
status = db("print CustomerMembership.joins(:user).find_by!(users: { phone: '+14155550130' }).status.to_json")
check(status == 'removed', "database: Ray is still removed (#{status})")

# The Owner chooses what Visitors see.
sign_in_as 'jenny'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Edit', heading: 'Edit Jenny’s Gilroy Haul'
choose 'Products without prices'
nav 'Save', text: 'Hauler saved'
Capybara.reset_sessions!
visit '/jenny/farm-produce'
expect_text 'Lychees', 'without prices: a Visitor sees the Products'
expect_text 'You need to be a Customer of Jenny’s Gilroy Haul to order', 'and is told they need to be a Customer'
expect_no_text '$', 'without prices: no prices'
check(page.has_no_button?('Create Order'), 'without prices: no order form')
snap 'visitor-products-no-prices'

sign_in_as 'jenny'
visit '/jenny'
nav 'Manage Hauls', heading: 'Jenny’s Gilroy Haul'
nav 'Edit', heading: 'Edit Jenny’s Gilroy Haul'
choose 'Products with prices'
nav 'Save', text: 'Hauler saved'
Capybara.reset_sessions!
visit '/jenny/farm-produce'
expect_text '$25.00', 'with prices: a Visitor sees prices'
check(page.has_no_button?('Create Order'), 'with prices: still no order form')
snap 'visitor-products-with-prices'

# A Customer signed out taps a Haul link, signs in from it, and lands back on it.
nav 'Sign in', heading: 'Sign in'
fill_in 'Phone number', with: '+14155550102'
nav 'Text me a code', heading: 'Enter your code'
fill_in 'Code', with: FIXED_CODE
nav 'Sign in', text: 'Order by'
check(URI(page.current_url).path == '/jenny/farm-produce', "signing in from a Haul link returns to it (#{page.current_url})")
check(page.has_button?('Update Order'), 'Alice, a Customer, gets her order form')
snap 'customer-signed-in-from-haul-link'

# Lily (Crew) resets the Join Link: the old one stops working, Customers stay.
sign_in_as 'lily'
visit '/jenny'
nav 'Manage Hauls', heading: 'Jenny’s Gilroy Haul'
accept_confirm { click_on 'Reset Join Link' }
expect_text 'Join Link reset', 'the Crew resets the Join Link'
new_join_link = URI(find_field('Join Link').value).path
check(new_join_link != join_link, "the Join Link changed (#{new_join_link})")
snap 'join-link-reset'

sign_in_as reset_phone, name: 'Stranger'
visit join_link
expect_text 'This Join Link no longer works', 'the old Join Link stops working'
snap 'old-join-link'
visit new_join_link
expect_text 'You’re a Customer of Jenny’s Gilroy Haul', 'the new Join Link works'
snap 'new-join-link'

after = db(<<~RUBY)
  h = Hauler.find_by!(link_name: 'jenny')
  print({ visitor_view: h.visitor_view,
          active: h.customer_memberships.active.joins(:user).pluck('users.phone').sort }.to_json)
RUBY
check(after['active'].include?('+14155550102') && after['active'].include?(newcomer_phone),
      "database: existing Customers stay active after the reset (#{after['active']})")
check(after['visitor_view'] == 'products_and_prices', "database: Visitor setting saved (#{after['visitor_view']})")

# Jenny goes back to showing Visitors nothing, as seeded, for other journeys.
sign_in_as 'jenny'
visit '/jenny'
nav 'Manage Hauls', heading: 'Jenny’s Gilroy Haul'
nav 'Edit', heading: 'Edit Jenny’s Gilroy Haul'
choose 'Nothing'
nav 'Save', text: 'Hauler saved'
