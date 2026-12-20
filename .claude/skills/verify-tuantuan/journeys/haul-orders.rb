# frozen_string_literal: true

# Feature: features/haul-orders.md
sign_in_as 'jenny'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'Farm produce', heading: 'Farm produce'
nav 'Orders', text: 'Orders for Haul: Farm produce'

# Columns follow item id order, which is not the order items were added in, so read the headers.
headers = all('thead th').map { |th| th.text.strip }
rows = all('tbody tr').to_h do |tr|
  cells = tr.all('td').map { |td| td.text.strip }
  [cells.first, headers.drop(1).zip(cells.drop(1).map(&:to_i)).to_h]
end
log "orders table #{rows}"
check(rows['Alice'] == { 'Bok choy' => 2, 'Eggs (dozen)' => 1 }, "alice's row: Bok choy 2, Eggs 1")
check(rows['Bob'] == { 'Bok choy' => 4, 'Eggs (dozen)' => 0 },
      "bob's row: Bok choy 4, and Eggs 0 because Eggs was added after he ordered")
snap 'hauler-orders-table'

stored = db(<<~RUBY)
  h = Haul.find_by!(name: 'Farm produce')
  print h.orders.to_h { |o|
    [o.user.name, h.items.to_h { |i| [i.name, o.item_orders.find_by(item: i)&.quantity || 0] }]
  }.to_json
RUBY
check(rows == stored, 'database: table matches stored order lines for every Customer')

sign_in_as 'alice'
nav 'My Orders', heading: 'Orders'
expect_text 'Farm produce', "alice's orders list Farm produce"
expect_text "Last week's market", "alice's orders list Last week's market"
snap 'customer-my-orders'
