# frozen_string_literal: true

# Feature: features/haul-orders.md
sign_in_as 'jenny'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'Farm produce', heading: 'Farm produce'
nav 'Orders', text: 'Orders for Haul: Farm produce'

# Columns follow Product and Size ids, which are not the order they were added in, so read the headers.
headers = all('thead th').map { |th| th.text.strip }
new_flags = {}
rows = all('tbody tr').to_h do |tr|
  cells = tr.all('td').map { |td| td.text.strip }
  name = tr.find('td:first-child a').text.strip
  new_flags[name] = tr.first('td').has_css?('.new-customer', text: 'New', wait: 0)
  [name, headers.drop(1).zip(cells.drop(1)).to_h]
end
log "orders table #{rows}"
log "New flags #{new_flags}"
check(new_flags['Bob'] == true && new_flags['Alice'] == false,
      'Bob (never handed over) is marked New; Alice (collected last Saturday) is not')
check(rows['Alice']&.values_at('Bok choy (Bunch)', 'Eggs (Dozen)', 'Total') == ['2', '1', '$12.50'],
      "alice's row: 2 bunches of Bok choy, 1 dozen Eggs, $12.50")
check(rows['Bob']&.values_at('Bok choy (Bunch)', 'Eggs (Dozen)', 'Lychees (Full box)', 'Lychees (Half box)', 'Total') ==
        ['4', '0', '1', '1', '$82.00'],
      "bob's row: Bok choy 4, Eggs 0 (added after he ordered), a full and a half box of Lychees, $82.00")
snap 'hauler-orders-table'

new_ids = db("print Haul.find_by!(name: 'Farm produce').hauler.new_customer_ids.map { User.find(it).name }.sort.to_json")
check(new_flags.select { |_, flagged| flagged }.keys.sort == new_ids & new_flags.keys,
      'database: the New flags match Hauler#new_customer_ids')

stored = db(<<~RUBY)
  h = Haul.find_by!(name: 'Farm produce')
  sizes = h.products.flat_map(&:sizes)
  fmt = ->(q) { ActiveSupport::NumberHelper.number_to_rounded(q, precision: 3, strip_insignificant_zeros: true) }
  print h.orders.to_h { |o|
    cells = sizes.to_h { |s| ["\#{s.product.name} (\#{s.name})", fmt.(o.order_lines.find_by(size: s)&.quantity || 0)] }
    [o.user.name, cells.merge('Total' => ActiveSupport::NumberHelper.number_to_currency(o.total_cents / 100.0))]
  }.to_json
RUBY
# Custom lines and the Crew's note have their own columns; features/cutoff.md drives those.
sized = rows.transform_values { |cells| cells.except('Custom lines', 'Note') }
check(sized == stored, 'database: table matches stored order lines and totals for every Customer')

sign_in_as 'alice'
nav 'My Orders', heading: 'Orders'
expect_text 'Farm produce', "alice's orders list Farm produce"
expect_text "Last week's market", "alice's orders list Last week's market"
snap 'customer-my-orders'
