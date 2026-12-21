# frozen_string_literal: true

# Feature: features/shortfall.md
# Spec journey 3: Jenny resolves a Shortfall and views the shopping list. The
# journey builds its own Haul through the UI (two Products, Alice ordering
# before Bob) so it changes no seeded rows other journeys read.
name = "Short haul #{Time.now.strftime('%H%M%S')}"

sign_in_as 'jenny'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'New Haul', heading: 'New Haul'
fill_in 'Name', with: name
fill_in 'Cutoff', with: Time.now + (3 * 24 * 3600)
nav 'Create Haul', heading: name
{ 'Peaches' => '20', 'Figs' => '8' }.each do |product, price|
  within('form.card') do
    fill_in 'Name', with: product
    fill_in 'product_sizes_attributes_0_name', with: 'Box'
    fill_in 'product_sizes_attributes_0_price', with: price
  end
  nav 'Add Product', text: "#{product} added"
end
nav 'Open for orders', text: 'Haul is open for orders'
haul_link = URI(find_link('Haul link')[:href]).path
haul_id = db("print Haul.find_by!(name: #{name.dump}).id.to_json")

# Alice orders first, then Bob: oldest Order first decides the suggestion.
{ 'alice' => [2, 1], 'bob' => [4, 1] }.each do |who, (peaches, figs)|
  sign_in_as who
  visit haul_link
  within('.card', text: 'Peaches') { fill_in 'Box', with: peaches }
  within('.card', text: 'Figs') { fill_in 'Box', with: figs }
  nav 'Create Order', text: 'Order successfully created'
  sleep 1.1 # distinct placement times
end

sign_in_as 'jenny'
visit "/hauls/#{haul_id}/shopping_list"
expect_text(/Peaches\s+6/, 'shopping list: 6 boxes of Peaches ordered')
snap 'shopping-list-before'

nav 'Peaches', heading: 'Short on Peaches'
expect_text '6 ordered across 2 Orders', 'the Shortfall screen says how much was ordered'
fill_in 'How much Peaches did you get?', with: '3'
nav 'Share it out', text: 'You got 3'
check(find_field('Alice gets').value == '2', 'suggestion: Alice ordered first and gets all 2 boxes')
check(find_field('Bob gets').value == '1', 'suggestion: Bob gets the 1 box left')
check(find('.allocation', text: 'Bob').has_text?('New'), 'Bob shows as a New Customer')
check(find('.allocation', text: 'Alice').has_text?('Ordered'), 'each Order shows when it was placed')
expect_text 'Handed out 3 of 3', 'running count starts at the suggestion'
snap 'allocation-suggested'

fill_in 'Bob gets', with: '2'
expect_text 'Handed out 4 of 3', 'running count follows the change'
expect_text 'more than you got', 'running count flags handing out more than received'
snap 'allocation-over'

nav 'Save amounts', text: 'handed out but only 3 received'
check(page.has_text?('more than you got'), 'after the refusal the running count is still flagged')
expect_text '4 handed out but only 3 received', 'saving more than received is refused'
snap 'allocation-refused'

fill_in 'Alice gets', with: '1'
expect_text 'Handed out 3 of 3', 'back within what was received'
nav 'Save amounts', heading: 'Shopping list'
expect_text 'Peaches shared out', 'saved'
expect_text(/Peaches\s+3/, 'shopping list now shows 3 boxes of Peaches')
snap 'shopping-list-after-shortfall'

# The figs didn't meet Jenny's standards: cancel them from every Order.
nav 'Figs', heading: 'Short on Figs'
fill_in 'How much Figs did you get?', with: '0'
nav 'Share it out', text: 'You got 0'
snap 'cancel-figs'
nav 'Cancel Figs from every Order', heading: 'Shopping list'
expect_text 'Figs cancelled from every Order', 'cancel confirmed'
expect_text(/Figs\s+0/, 'shopping list shows no Figs')
snap 'shopping-list-after-cancel'

state = db(<<~RUBY)
  h = Haul.find(#{haul_id})
  print h.orders.includes(:user, order_lines: :product).order(:created_at).map { |o|
    [o.user.name, o.order_lines.map { |l| [l.product.name, l.quantity.to_s] }, o.changed_by_crew_at.present?]
  }.to_json
RUBY
check(state == [['Alice', [['Peaches', '1.0']], true], ['Bob', [['Peaches', '2.0']], true]],
      "database: Alice 1 and Bob 2 boxes of Peaches, no Figs, both marked changed by Crew (got #{state})")

sign_in_as 'bob'
visit "/orders/#{db("print Haul.find(#{haul_id}).orders.joins(:user).find_by!(users: { name: 'Bob' }).id.to_json")}/edit"
expect_text 'Changed by Crew', 'Bob sees the Crew changed his Order'
snap 'bob-sees-change'
