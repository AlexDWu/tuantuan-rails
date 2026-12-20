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
nav 'Save', text: 'You can order and change your order until then'
expect_text 'Farm produce', 'after first sign-in the Customer is back on the Farm produce order form'
snap 'order-form'

expect_text 'Total $0.00', 'an empty order totals $0.00'

# A full box and a half box of Lychees ($45 + $25), plus 2 bunches of Bok choy ($3 each).
within('.card', text: 'Lychees') do
  fill_in 'Full box', with: 1
  fill_in 'Half box', with: 1
end
expect_text 'Total $70.00', 'live total after a full box and a half box: $45 + $25'
within('.card', text: 'Bok choy') { fill_in 'Bunch', with: 2 }
expect_text 'Total $76.00', 'live total adds 2 bunches of Bok choy at $3'
snap 'order-form-live-total'

nav 'Create Order', text: 'Order successfully created'
expect_text 'Your order has been received', 'Customer sees the order confirmation page'
expect_text 'Total $76.00', 'the saved order shows the same total'
snap 'order-created'

within('.card', text: 'Bok choy') { fill_in 'Bunch', with: 3 }
expect_text 'Total $79.00', 'live total follows the change before saving'
nav 'Update Order', text: 'Order successfully updated'
snap 'order-updated'

lines = db(<<~RUBY)
  o = User.find_by!(phone: #{customer_phone.dump}).orders.sole
  print({ haul: o.haul.name, total_cents: o.total_cents,
          lines: o.order_lines.map { |l| [l.product.name, l.size.name, l.quantity.to_s, l.unit_price_cents] }.sort }.to_json)
RUBY
expected = { 'haul' => 'Farm produce', 'total_cents' => 7900,
             'lines' => [['Bok choy', 'Bunch', '3.0', 300], ['Lychees', 'Full box', '1.0', 4500],
                         ['Lychees', 'Half box', '1.0', 2500]] }
check(lines == expected, "database: Farm produce order with a full box, a half box and 3 bunches at the Sizes' prices (got #{lines})")

nav 'My Orders', heading: 'Orders'
expect_text 'Farm produce', 'My Orders lists the new order'
expect_text '$79.00', 'My Orders shows the order total'
snap 'my-orders'

visit links["Next week's market"]
expect_text 'This haul is not open for orders yet', 'a draft haul link refuses orders'
snap 'draft-haul-link'

visit links["Last week's market"]
expect_text 'This haul closed for orders at', 'a haul past its cutoff refuses orders'
check(page.has_no_button?('Create Order'), 'no order button after the cutoff')
snap 'closed-haul-link'
