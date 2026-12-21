# frozen_string_literal: true

# Feature: features/delivery.md
# Jenny sets her flat delivery fee and has Midweek persimmons and a copy of it
# deliver on the same day (launch + 3 days). A new Customer, Wen, joins; Jenny gives her a $4 fee of
# her own. Wen orders from both Hauls for Delivery, giving her address once:
# one Delivery, one fee. Lily plans the drive from that day's Delivery list
# and waives Wen's fee as a one-off.
stamp = Time.now.to_i % 10_000
wen_phone = format('+1415%07d', (Time.now.to_i + 11) % 10_000_000)
extras = "Weekend extras #{stamp}"
delivery_day = Date.today + 3
day_label = delivery_day.strftime('%a %b %-d')

# The Owner sets the flat delivery fee.
sign_in_as 'jenny'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
join_link = URI(find_field('Join Link').value).path
nav 'Edit', heading: 'Edit Jenny’s Gilroy Haul'
fill_in 'Delivery fee', with: '6'
snap 'flat-fee'
nav 'Save', text: 'Hauler saved'
check(db("print Hauler.find_by!(link_name: 'jenny').delivery_fee_cents.to_json") == 600, 'database: flat fee $6.00')

# Midweek persimmons delivers on the delivery day.
nav 'Midweek persimmons', heading: 'Midweek persimmons'
nav 'Edit', heading: 'Edit Haul'
fill_in 'Delivery', with: delivery_day
snap 'haul-delivery-date'
nav 'Update Haul', heading: 'Midweek persimmons'
expect_text day_label, 'the Haul page shows its Delivery date'
check(db("print Haul.find_by!(link_name: 'midweek-persimmons').delivery_on.to_s.to_json") == delivery_day.iso8601,
      'database: Midweek persimmons delivers on the delivery day')

# A copy of it delivers that day too, and opens.
nav 'Copy this Haul', heading: 'New Haul'
fill_in 'Name', with: extras
fill_in 'Cutoff', with: Time.now + (2 * 86_400)
fill_in 'Delivery', with: delivery_day
nav 'Create Haul', heading: extras
nav 'Open for orders', text: 'Haul is open for orders'
snap 'extras-open'
extras_link = db("print Haul.find_by!(name: #{extras.dump}).then { [it.hauler.link_name, it.link_name].join('/') }.to_json")

# Wen joins through the Join Link.
Capybara.reset_sessions!
visit join_link
fill_in 'Phone number', with: wen_phone
nav 'Text me a code', heading: 'Enter your code'
fill_in 'Code', with: FIXED_CODE
nav 'Sign in', heading: 'Your name'
fill_in 'Name', with: 'Wen'
nav 'Save', text: 'You’re a Customer of Jenny’s Gilroy Haul'

# Jenny gives Wen her own fee (story 28).
sign_in_as 'jenny'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Customers', heading: 'Customers'
within('li', text: 'Wen') { expect_text 'Delivery fee $6.00', 'Wen starts on the flat fee' }
# Each row's Edit link is named for its Customer ("Edit Wen") by its aria-label.
Capybara.enable_aria_label = true
nav 'Edit Wen', heading: 'Wen'
fill_in 'Delivery fee', with: '4'
nav 'Save', heading: 'Customers'
within('li', text: 'Wen') { expect_text 'Delivery fee $4.00 (own fee)', 'Wen has her own $4 fee' }
snap 'customer-fee'

# Wen chooses Delivery on Midweek persimmons and gives her address.
sign_in_as wen_phone
visit '/jenny/midweek-persimmons'
within('fieldset.pickups') do
  expect_text "Delivery · #{day_label}", 'the order form offers Delivery on the delivery day'
  expect_text 'Delivery fee $4.00', 'with Wen’s own fee'
end
within('.card', text: 'Persimmons') { fill_in 'Bag', with: 1 }
within('fieldset.pickups') do
  choose 'Delivery'
  fill_in 'Delivery address', with: '88 Plum Ct, Gilroy'
end
snap 'choose-delivery'
nav 'Create Order', text: 'Order successfully created'

# On the second Haul her address is already there.
visit "/#{extras_link}"
address = find_field('Delivery address').value
check(address == '88 Plum Ct, Gilroy', "the delivery address is remembered (#{address.inspect})")
within('.card', text: 'Persimmons') { fill_in 'Bag', with: 2 }
within('fieldset.pickups') { choose 'Delivery' }
snap 'address-remembered'
nav 'Create Order', text: 'Order successfully created'
state = db(<<~RUBY)
  wen = User.find_by!(phone: #{wen_phone.dump})
  print({ hand_offs: wen.orders.map(&:hand_off_id).uniq.size,
          delivered_on: wen.hand_offs.first.delivered_on.to_s, fee: wen.hand_offs.first.delivery_fee_cents,
          address: wen.customer_memberships.first.delivery_address }.to_json)
RUBY
check(state == { 'hand_offs' => 1, 'delivered_on' => delivery_day.iso8601, 'fee' => 400, 'address' => '88 Plum Ct, Gilroy' },
      "database: both Orders in one Delivery with one $4 fee (#{state})")

nav 'My Orders', heading: 'Orders'
within('.hand-off.delivery') do
  expect_text 'Midweek persimmons', 'the Delivery holds Midweek persimmons'
  expect_text extras, 'and the copied Haul'
  expect_text(/Delivery fee\s+\$4\.00/, 'one delivery fee')
  expect_text '$13.00', 'total $3 + $6 + one $4 fee'
end
snap 'my-orders-delivery'

# Lily plans the drive from the day's Delivery list and waives Wen's fee.
sign_in_as 'lily'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Deliveries', heading: 'Deliveries'
snap 'delivery-days'
nav day_label, heading: "Deliveries · #{day_label}"
within('.hand-off', text: 'Wen') do
  expect_text '88 Plum Ct, Gilroy', 'the list shows Wen’s address'
  expect_text 'Midweek persimmons', 'her Midweek Order'
  expect_text extras, 'and her other Order'
  expect_text '$13.00', 'and her total with the fee'
end
snap 'delivery-list'
# She pays on the doorstep: Mark paid covers the fee too.
within('.hand-off', text: 'Wen') { expect_text 'Owes $13.00', 'Wen owes $13.00 with the fee' }
nav 'Mark paid $13.00', text: 'Wen paid $13.00.', scope: find('.hand-off', text: 'Wen')
within('.hand-off', text: 'Wen') { expect_text 'Paid', 'Wen’s Delivery shows Paid' }
snap 'delivery-paid'
paid = db(<<~RUBY)
  print User.find_by!(phone: #{wen_phone.dump}).hand_offs.first.payments.pluck(:amount_cents).to_json
RUBY
check(paid == [1300], "database: one $13.00 Payment including the fee (#{paid})")
within('.hand-off', text: 'Wen') { fill_in 'Delivery fee', with: '0' }
nav 'Change fee', text: 'Wen’s delivery fee is now $0.00', scope: find('.hand-off', text: 'Wen')
within('.hand-off', text: 'Wen') do
  expect_text '$9.00', 'the total drops to $9.00'
  expect_text 'Credit $4.00', 'and the waived fee shows as credit'
end
snap 'fee-waived'
fees = db(<<~RUBY)
  wen = User.find_by!(phone: #{wen_phone.dump})
  print [wen.hand_offs.first.delivery_fee_cents, wen.customer_memberships.first.delivery_fee_cents].to_json
RUBY
check(fees == [0, 400], "database: this Delivery's fee is $0, Wen's own fee is still $4 (#{fees})")
day_path = current_path

# Customers can't see it.
sign_in_as wen_phone
visit day_path
check(page.has_text?(/doesn.t exist|not found/i), 'a Customer gets the not-found page for the Delivery list')
