# frozen_string_literal: true

# Feature: features/customers.md
stamp = Time.now.to_i % 10_000_000
hauler_name = 'Jenny’s Gilroy Haul'
people = {
  'Dana' => format('+1415%07d', (stamp + 5) % 10_000_000),
  'Evan' => format('+1415%07d', (stamp + 6) % 10_000_000)
}

# The Join Link may have been reset by another journey, so read it off the
# Hauler page the way Jenny would.
sign_in_as 'jenny'
nav hauler_name, heading: hauler_name
join_link = URI(find_field('Join Link').value).path

# Two new people join and each order a dozen eggs in Farm produce.
people.each do |name, phone|
  sign_in_as phone, name: name
  visit join_link
  expect_text "You’re a Customer of #{hauler_name}", "#{name} joins through the Join Link"
  visit '/jenny/farm-produce'
  within('.card', text: 'Eggs') { fill_in 'Dozen', with: 1 }
  nav 'Create Order', text: 'Order successfully created'
end
snap 'evan-ordered'

# Lily, on the Crew, opens the Customer list.
sign_in_as 'lily'
nav hauler_name, heading: hauler_name
nav 'Customers', heading: 'Customers'
expect_text 'Dana', 'the Customer list shows Dana'
check(page.has_css?('li', text: /Evan\s+New.*#{Regexp.escape(people['Evan'])}.*Joined/m),
      'Evan is listed with his phone number, joined date and the New flag')
check(page.has_css?('#removed-customers li', text: 'Ray'), 'Ray is listed under Removed Customers')
snap 'customer-list'

# Each row's Remove link is named for its Customer ("Remove Dana") by its
# aria-label, so match on that instead of scoping into a row that the
# navigation replaces.
Capybara.enable_aria_label = true

# Remove Dana, keeping her Order (the eggs are already bought).
nav 'Remove Dana', heading: 'Remove Dana?'
expect_text 'They have open Orders', 'removing Dana asks about her open Order'
expect_text 'Farm produce', 'the question names the Haul'
snap 'remove-dana-asks'
within('fieldset', text: 'Farm produce') { choose 'Keep it' }
nav 'Remove Dana', text: 'Dana is no longer your Customer.'
check(page.has_css?('#removed-customers li', text: 'Dana'), 'Dana moves to Removed Customers')
snap 'dana-removed'

# Remove Evan, cancelling his Order.
nav 'Remove Evan', heading: 'Remove Evan?'
within('fieldset', text: 'Farm produce') { choose 'Cancel it' }
snap 'remove-evan-cancel'
nav 'Remove Evan', text: 'Evan is no longer your Customer.'
snap 'evan-removed'
Capybara.enable_aria_label = false

state = db(<<~RUBY)
  hauler = Hauler.find_by!(link_name: 'jenny')
  print(#{people.values.inspect}.to_h do |phone|
    user = User.find_by!(phone:)
    [user.name, { status: hauler.customer_memberships.find_by!(user:).status,
                  orders: user.orders.joins(:haul).pluck('hauls.name') }]
  end.to_json)
RUBY
check(state['Dana'] == { 'status' => 'removed', 'orders' => ['Farm produce'] },
      'database: Dana is removed and her Farm produce Order was kept')
check(state['Evan'] == { 'status' => 'removed', 'orders' => [] },
      'database: Evan is removed and his Order was cancelled')

# Dana can't come back through the Join Link, and can't order.
sign_in_as people['Dana']
visit join_link
expect_text "can’t order from #{hauler_name}", 'the Join Link refuses Dana'
snap 'dana-join-refused'
visit '/jenny/farm-produce'
check(page.has_no_button?('Create Order') && page.has_no_button?('Update Order'),
      'Dana gets no order form on the Haul link')
snap 'dana-haul-link'
rejoined = db("print Hauler.find_by!(link_name: 'jenny').customer_memberships.joins(:user)" \
              ".where(users: { phone: #{people['Dana'].dump} }).pick(:status).to_json")
check(rejoined == 'removed', 'database: Dana is still removed after opening the Join Link')
