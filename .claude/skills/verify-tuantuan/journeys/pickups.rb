# frozen_string_literal: true

# Feature: features/pickups.md
# Jenny saves a Pickup spot, makes a Pickup from it, and has the Midweek Haul
# offer it. Alice orders from Midweek and chooses Saturday's Pickup at the
# usual spot, where her Farm produce Order already goes: one Hand-off, one
# total. Jenny works from the per-Pickup list and its packing list.
spot_name = "Church lot #{Time.now.to_i % 10_000}"
t = Time.now + (4 * 86_400)
starts_at = Time.new(t.year, t.month, t.day, 18, 0)

sign_in_as 'jenny'
nav 'My Haulers', heading: 'My Haulers'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'Pickups', heading: 'Pickups'
expect_text 'Usual spot', 'upcoming Pickups list the seeded Saturday Pickup'
expect_no_text 'No upcoming Pickups'
snap 'pickups'

within('#new-pickup-spot') do
  fill_in 'Name', with: spot_name
  fill_in 'Address', with: '1 Church St, San Jose'
  fill_in 'Notes', with: 'By the side door'
end
nav 'Save Pickup spot', text: "#{spot_name} saved."
snap 'pickup-spot-saved'

within('#new-pickup') do
  find('select#pickup_pickup_spot_id').find('option', text: spot_name).select_option
  fill_in 'Starts', with: starts_at
end
nav 'Add Pickup', text: "Pickup at #{spot_name}"
expect_text spot_name, 'the new Pickup is listed'
snap 'pickup-added'
pickup = db("p = Pickup.joins(:pickup_spot).find_by!(pickup_spots: { name: #{spot_name.dump} }); " \
            "print({ spot: p.name, address: p.address, starts_at: p.starts_at.strftime('%F %R') }.to_json)")
check(pickup == { 'spot' => spot_name, 'address' => '1 Church St, San Jose',
                  'starts_at' => starts_at.strftime('%F %R') }, 'the Pickup is saved at the spot and time')

# The Midweek Haul offers the new Pickup too.
nav 'Jenny’s Gilroy Haul', heading: "Jenny’s Gilroy Haul"
nav 'Midweek persimmons', heading: 'Midweek persimmons'
nav 'Edit', heading: 'Edit Haul'
box = find('label', text: spot_name).find('input[type=checkbox]')
box.click unless box.checked?
check(box.checked?, "ticked #{spot_name} on the Haul form")
snap 'haul-pickups'
nav 'Update Haul', heading: 'Midweek persimmons'
expect_text spot_name, 'the Haul page lists the Pickup it offers'
snap 'haul-offers-pickups'
offered = db("print Haul.find_by!(link_name: 'midweek-persimmons').pickups.map(&:name).sort.to_json")
check(offered.include?(spot_name) && offered.include?('Usual spot'), 'the Haul offers its Pickups')

# Alice orders from Midweek and chooses Saturday at the usual spot.
sign_in_as 'alice'
visit '/jenny/midweek-persimmons'
within('fieldset.pickups') do
  expect_text 'Usual spot', 'the order form offers Saturday at the usual spot'
  expect_text 'Jenny’s home', 'and the midweek Pickup at Jenny’s home'
  expect_text spot_name, 'and the new Pickup'
end
snap 'order-form-pickups'
within('.card', text: 'Persimmons') { fill_in 'Bag', with: 1 }
within('fieldset.pickups') { choose 'Usual spot' }
snap 'order-form-chosen'
nav 'Create Order', text: 'Order successfully created'
hand_offs = db(<<~RUBY)
  alice = User.find_by!(phone: '+14155550102')
  print alice.orders.joins(:haul).where(hauls: { link_name: %w[farm-produce midweek-persimmons] })
             .map { [it.haul.name, it.hand_off&.pickup&.name, it.hand_off_id] }.sort.to_json
RUBY
check(hand_offs.map { it[1] }.uniq == ['Usual spot'] && hand_offs.map(&:last).uniq.size == 1,
      'both of Alice’s Orders are in one Hand-off at the usual spot')

nav 'My Orders', heading: 'Orders'
within('.hand-off', text: 'Midweek persimmons') do
  expect_text 'Usual spot', 'the Hand-off is at the usual spot'
  expect_text 'Farm produce', 'the Hand-off holds Farm produce'
  expect_text 'Midweek persimmons', 'and Midweek persimmons'
  expect_text '$15.50', 'one total: $12.50 + $3'
end
snap 'my-orders-hand-off'

# Jenny's per-Pickup list and packing list.
sign_in_as 'jenny'
nav 'My Haulers', heading: 'My Haulers'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'Pickups', heading: 'Pickups'
find('li.pickup', text: 'Usual spot').find('a').click
expect_text 'collecting', 'the per-Pickup list opened'
within('.hand-off', text: 'Alice') do
  expect_text 'Farm produce', 'Alice’s Farm produce Order is listed'
  expect_text 'Persimmons, Bag × 1', 'and her Midweek Order’s lines'
  expect_text '$15.50', 'with her Hand-off total'
end
within('.hand-off', text: 'Bob') { expect_text '$82.00', 'Bob collects here too' }
snap 'per-pickup-list'
nav 'Packing list', heading: 'Packing list'
within('.packing-slip', text: 'Alice') { expect_text 'Persimmons, Bag × 1', 'Alice’s slip lists her persimmons' }
snap 'packing-list'
pickup_path = current_path.delete_suffix('/packing_list')

# Customers can't see it.
sign_in_as 'alice'
visit pickup_path
check(page.has_text?(/doesn.t exist|not found/i), 'a Customer gets the not-found page for the per-Pickup list')
snap 'customer-404'

# Story 61: the Crew move Alice's Midweek Order to Jenny's home, agreed in
# WeChat. It leaves Saturday's Hand-off and gets one of its own.
sign_in_as 'lily'
nav 'My Haulers', heading: 'My Haulers'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'Midweek persimmons', heading: 'Midweek persimmons'
nav 'Orders', text: 'Orders for Haul: Midweek persimmons'
nav 'Alice', heading: 'Alice’s order'
within('fieldset.pickups') do
  check(find('input[type=radio][checked]', visible: :all).find(:xpath, '..').text.include?('Usual spot'),
        'the Crew’s Order page shows Alice’s chosen Pickup')
  choose 'Jenny’s home'
end
snap 'crew-change-pickup'
nav 'Save order', text: 'Alice’s order updated'
moved = db(<<~RUBY)
  order = Order.joins(:haul, :user).find_by!(users: { phone: '+14155550102' }, hauls: { link_name: 'midweek-persimmons' })
  print [order.hand_off.pickup.name, order.changed_by_crew_at.present?].to_json
RUBY
check(moved == ['Jenny’s home', true], 'the Order moved to Jenny’s home and is marked changed by Crew')
snap 'crew-pickup-changed'

sign_in_as 'alice'
nav 'My Orders', heading: 'Orders'
within('.hand-off', text: 'Midweek persimmons') do
  expect_text 'Jenny’s home', 'Alice sees her Midweek Order at Jenny’s home'
  expect_text '$3.00', 'as its own Hand-off'
end
within('.hand-off', text: 'Farm produce') { expect_text '$12.50', 'Saturday’s Hand-off is back to Farm produce alone' }
snap 'my-orders-after-crew-change'
