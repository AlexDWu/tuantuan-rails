# frozen_string_literal: true

# Feature: features/shopping-list.md
sign_in_as 'jenny'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'Farm produce', heading: 'Farm produce'
nav 'Shopping list', heading: 'Shopping list'

rows = all('li.product').to_h { |li| [li.find('span', match: :first).text.strip, li.all('span').last.text.strip] }
log "shopping list #{rows}"
# Seed orders alone give Bok choy 6, Eggs 1, Lychees 1.5 (a full box and a half box); the ordering journey may add more.
check(rows.keys == ['Bok choy', 'Eggs', 'Lychees'], 'lists every Product in Farm produce, by name')
check(Float(rows['Lychees']) >= 1.5 && (Float(rows['Lychees']) * 2 % 1).zero?,
      'Lychees counts a half box as half a box')
snap 'shopping-list'

stored = db(<<~RUBY)
  fmt = ->(q) { ActiveSupport::NumberHelper.number_to_rounded(q, precision: 3, strip_insignificant_zeros: true) }
  print Haul.find_by!(name: 'Farm produce').products.to_h { |p|
    [p.name, fmt.(p.order_lines.includes(:size).sum(&:units))]
  }.to_json
RUBY
check(rows == stored, 'database: each total equals the sum of its order lines in Product units')

haul_id = db("print Haul.find_by!(name: 'Farm produce').id.to_json")
sign_in_as 'alice'
visit "/hauls/#{haul_id}/shopping_list"
expect_no_text 'Shopping list', 'a Customer does not see the shopping list'
check(page.has_text?(/doesn.t exist|not found/i), 'a Customer gets the not-found page')
snap 'customer-not-found'
