# frozen_string_literal: true

# Feature: features/ordering.md
# A fresh fictional number per run, so the Customer is new and is asked their name.
customer_phone = format('+1415%07d', (Time.now.to_i + 1) % 10_000_000)

# The Hauler copies each shared link from the haul page, as they would to send it.
links = {}
sign_in_as 'jenny'
["Farm produce", "Next week's market", "Last week's market"].each do |haul|
  nav 'My Haulers', heading: 'My Haulers'
  nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
  nav haul, heading: haul
  links[haul] = URI(find_link('Order Form')[:href]).path
end
log "shared links #{links}"

# A new Customer opens the link signed out, signs in with a code, gives their
# name, and lands back on the order form, all in the same tab.
Capybara.reset_sessions!
visit links['Farm produce']
expect_text 'Enter your phone number', 'the shared link asks a signed-out Customer to sign in'
fill_in 'Phone number', with: customer_phone
nav 'Text me a code', heading: 'Enter your code'
fill_in 'Code', with: FIXED_CODE
nav 'Sign in', heading: 'Your name'
fill_in 'Name', with: 'Dana'
nav 'Save', text: 'You have until'
expect_text 'Farm produce', 'after first sign-in the Customer is back on the Farm produce order form'
snap 'order-form'

within('.card', text: 'Bok choy') { fill_in 'Quantity', with: 2 }
within('.card', text: 'Eggs (dozen)') { fill_in 'Quantity', with: 1 }
nav 'Create Order', text: 'Order successfully created'
expect_text 'Your order has been received', 'Customer sees the order confirmation page'
snap 'order-created'

within('.card', text: 'Bok choy') { fill_in 'Quantity', with: 3 }
nav 'Update Order', text: 'Order successfully updated'
snap 'order-updated'

lines = db(<<~RUBY)
  o = User.find_by!(phone: #{customer_phone.dump}).orders.sole
  print({ haul: o.haul.name, lines: o.item_orders.to_h { |l| [l.item.name, l.quantity] } }.to_json)
RUBY
check(lines == { 'haul' => 'Farm produce', 'lines' => { 'Bok choy' => 3, 'Eggs (dozen)' => 1 } },
      "database: one order on Farm produce with the updated quantities (got #{lines})")

nav 'My Orders', heading: 'Orders'
expect_text 'Farm produce', 'My Orders lists the new order'
snap 'my-orders'

visit links["Next week's market"]
expect_text 'This haul is not open for orders yet', 'a draft haul link refuses orders'
snap 'draft-haul-link'

visit links["Last week's market"]
expect_text 'This haul closed for orders at', 'a haul past its cutoff refuses orders'
check(page.has_no_button?('Create Order'), 'no order button after the cutoff')
snap 'closed-haul-link'
