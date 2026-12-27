# frozen_string_literal: true

# Feature: features/hand-offs.md
# Spec journey 4: Saturday-night Hand-offs and Payments. A new Customer, Mei,
# joins and orders Midweek persimmons (no limit, so repeated runs don't use up
# what other journeys order) for Saturday at the usual spot, so she is New.
# On Saturday night Lily marks her paid, then the Crew add a bag after
# payment and Mei owes the difference, which shows on the Unpaid list and on
# Mei's Orders. Lily takes the rest, hands the bags over, and Mei stops being
# New. A fresh Customer keeps the seeded Hand-offs other journeys read as they were.
customer_phone = format('+1415%07d', (Time.now.to_i + 7) % 10_000_000)
mei = "Mei #{Time.now.to_i % 10_000}"
mei_db = "User.find_by!(phone: '#{customer_phone}')"

# The Join Link as the Crew share it (the joining journey resets it).
sign_in_as 'lily'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
join_link = URI(find_field('Join Link').value).path

# Mei joins through the Join Link and orders 2 bags of persimmons ($6).
Capybara.reset_sessions!
visit join_link
fill_in 'Phone number', with: customer_phone
nav 'Text me a code', heading: 'Enter your code'
fill_in 'Code', with: FIXED_CODE
nav 'Sign in', heading: 'Your name'
fill_in 'Name', with: mei
nav 'Save', text: 'You’re a Customer of Jenny’s Gilroy Haul'
visit '/jenny/midweek-persimmons'
within('.card', text: 'Persimmons') { fill_in 'Bag', with: 2 }
within('fieldset.pickups') { choose 'Usual spot' }
nav 'Create Order', text: 'Order successfully created'
snap 'mei-ordered'

# Saturday night: Lily opens the usual spot's list.
sign_in_as 'lily'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Pickups', heading: 'Pickups'
nav 'Usual spot', heading: 'Usual spot', scope: find('li.pickup', text: 'Usual spot')
within('.hand-off', text: mei) do
  expect_text 'New', "#{mei} is marked New on the Pickup list"
  expect_text 'Owes $6.00', "#{mei} owes her $6.00 total"
end
snap 'pickup-list'

# Mei pays $6 by WeChat Pay.
within('.hand-off', text: mei) { fill_in "How #{mei} paid", with: 'WeChat Pay' }
nav 'Mark paid $6.00', text: "#{mei} paid $6.00.", scope: find('.hand-off', text: mei)
within('.hand-off', text: mei) do
  expect_text 'Paid', 'the Hand-off shows Paid'
  expect_text 'WeChat Pay', 'and the Payment’s method'
end
snap 'mei-paid'
paid = db("h = #{mei_db}.hand_offs.sole; print h.payments.map { [it.amount_cents, it.method_note] }.to_json")
check(paid == [[600, 'WeChat Pay']], 'database: one $6.00 Payment by WeChat Pay')

# She asks for one more bag; the Crew add it after she paid.
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Midweek persimmons', heading: 'Midweek persimmons'
nav 'Orders', text: 'Orders for Haul: Midweek persimmons'
nav mei, heading: "#{mei}’s order"
within('.card', text: 'Persimmons') { fill_in 'Bag amount', with: '3' }
nav 'Save order', text: "#{mei}’s order updated"
snap 'crew-added-bag'

# The Unpaid list shows what she still owes.
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Unpaid', heading: 'Unpaid'
within('#owing .hand-off', text: mei) do
  expect_text '$9.00', 'the Hand-off total is now $9.00'
  expect_text 'Owes $3.00', 'and Mei owes the $3.00 difference'
end
snap 'unpaid-list'

# Mei sees it too.
sign_in_as customer_phone
nav 'My Orders', heading: 'Orders'
within('.hand-off', text: 'Midweek persimmons') do
  expect_text 'Owes $3.00', 'Mei’s Orders show she owes $3.00'
end
snap 'mei-my-orders'

# Lily takes the $3 in cash and hands the bags over.
sign_in_as 'lily'
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Unpaid', heading: 'Unpaid'
within('#owing .hand-off', text: mei) { fill_in "How #{mei} paid", with: 'Cash' }
nav 'Mark paid $3.00', text: "#{mei} paid $3.00.", scope: find('#owing .hand-off', text: mei)
check(has_no_css?('#owing .hand-off', text: mei), "#{mei} is off the Unpaid list")
snap 'unpaid-settled'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Pickups', heading: 'Pickups'
nav 'Usual spot', heading: 'Usual spot', scope: find('li.pickup', text: 'Usual spot')
nav 'Handed over', text: "#{mei} handed over.", scope: find('.hand-off', text: mei)
within('.hand-off', text: mei) do
  expect_text 'Paid', 'the Hand-off is paid in full'
  expect_text 'Handed over', 'and shows when it was handed over'
  expect_no_text 'New'
end
snap 'handed-over'
done = db("h = #{mei_db}.hand_offs.sole; print({ handed_over: h.handed_over_at.present?, " \
          "payments: h.payments.map(&:amount_cents), balance: h.balance_cents }.to_json)")
check(done == { 'handed_over' => true, 'payments' => [600, 300], 'balance' => 0 },
      'database: handed over, $6.00 + $3.00 paid, nothing owed')

# She's no longer New on the Customer list.
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Customers', heading: 'Customers'
within('#customers li', text: mei) { expect_no_text 'New' }
within('#customers li', text: 'Bob') { expect_text 'New', 'Bob, who hasn’t collected, is still New' }
snap 'customers-not-new'
new_flag = db("print Hauler.find_by!(link_name: 'jenny').customer_memberships.find_by!(user: #{mei_db}).new_customer?.to_json")
check(new_flag == false, 'database: Mei is no longer a New Customer')

# A mis-tap: Lily undoes Handed over, and Mei is New again; then hands over for real.
nav 'My Haulers', heading: 'My Haulers'
nav 'Jenny’s Gilroy Haul', heading: 'Jenny’s Gilroy Haul'
nav 'Pickups', heading: 'Pickups'
nav 'Usual spot', heading: 'Usual spot', scope: find('li.pickup', text: 'Usual spot')
nav 'Undo', text: "#{mei} not handed over yet.", scope: find('.hand-off', text: mei)
within('.hand-off', text: mei) do
  expect_text 'New', 'after Undo Mei is New again on the Pickup list'
  check(has_button?('Handed over'), 'and the Handed over button is back')
end
snap 'handed-over-undone'
undone = db("print [#{mei_db}.hand_offs.sole.handed_over_at, " \
            "Hauler.find_by!(link_name: 'jenny').customer_memberships.find_by!(user: #{mei_db}).new_customer?].to_json")
check(undone == [nil, true], 'database: handed_over_at cleared and Mei is a New Customer again')
nav 'Handed over', text: "#{mei} handed over.", scope: find('.hand-off', text: mei)
within('.hand-off', text: mei) { expect_no_text 'New' }

