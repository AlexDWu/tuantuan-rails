# frozen_string_literal: true

# Feature: features/cutoff.md
# Last week's market is past its Cutoff. alice has 1 Whole Melon at $8 on it.
haul = "Last week's market"

# The Customer can't change her Order after the Cutoff.
sign_in_as 'alice'
nav 'My Orders', heading: 'Orders'
nav 'Edit', heading: 'Your order has been received', scope: find('li.order', text: haul)
expect_text 'Ordering closed', 'after the Cutoff the Customer sees that ordering has closed'
check(has_no_button?('Update Order'), 'after the Cutoff the Customer has no Update Order button')
expect_text '1 × $8.00', 'the Customer sees her line read-only: 1 × $8.00'
snap 'customer-after-cutoff'

# Lily (Crew) applies a special request agreed in WeChat: half a melon more at a discount,
# a bruised half melon as a custom line, and a note for the Crew.
sign_in_as 'lily'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav haul, heading: haul
expect_text 'Ordering closed. Only the Crew can change orders now.', 'the Haul page tells the Crew ordering has closed'
snap 'crew-haul-closed'
nav 'Orders', text: "Orders for Haul: #{haul}"
nav 'Alice', heading: 'Alice’s order'
snap 'crew-order-form'
within('.card', text: 'Melon') do
  fill_in 'Whole amount', with: '1.5'
  fill_in 'Whole price ($)', with: '6'
end
expect_text 'Total $9.00', 'live total with a part Size at a custom price: 1.5 × $6'
within('fieldset', text: 'Add a custom line') do
  select 'Melon', from: 'Product'
  fill_in 'Custom amount', with: '0.5'
  fill_in 'Custom price ($)', with: '4'
  fill_in 'Line note', with: 'bruised half'
end
expect_text 'Total $11.00', 'live total with the custom line: $9 + 0.5 × $4'
fill_in 'Note for the Crew', with: 'Alex is picking up for this one'
snap 'crew-order-filled'
nav 'Save order', text: 'Alice’s order updated'
expect_text 'Total $11.00', 'saved order totals $11.00'
snap 'crew-order-saved'

stored = db(<<~RUBY)
  o = Order.joins(:haul, :user).find_by!(hauls: { name: "#{haul}" }, users: { name: 'Alice' })
  print({ note: o.note, changed: o.changed_by_crew_at.present?, total: o.total_cents,
          lines: o.order_lines.map { |l| [l.size&.name || 'custom', l.quantity.to_f, l.unit_price_cents, l.note] }.sort }.to_json)
RUBY
check(stored == { 'note' => 'Alex is picking up for this one', 'changed' => true, 'total' => 1100,
                  'lines' => [['Whole', 1.5, 600, nil], ['custom', 0.5, 400, 'bruised half']] },
      'database: 1.5 Whole at $6, a custom 0.5 at $4 (bruised half), the note, changed by Crew, $11.00')

nav 'Orders', text: "Orders for Haul: #{haul}"
within('tr', text: 'Alice') do
  check(has_text?('Changed'), 'the orders table marks Alice’s order as changed')
  check(has_text?('0.5 Melon × $4.00 (bruised half)'), 'the orders table shows the custom line')
  check(has_text?('Alex is picking up for this one'), 'the orders table shows the note')
end
snap 'crew-orders-table'

# The Customer sees the change, but not the Crew's note.
sign_in_as 'alice'
nav 'My Orders', heading: 'Orders'
within('li.order', text: haul) do
  check(has_text?('Changed by Crew'), 'My Orders marks the order as changed by Crew')
  check(has_text?('$11.00'), 'My Orders shows the new total $11.00')
end
snap 'customer-my-orders-changed'
nav 'Edit', heading: 'Your order has been received', scope: find('li.order', text: haul)
expect_text 'Changed by Crew', 'the Customer sees her order was changed by Crew'
expect_text '1.5 × $6.00', 'the Customer sees the part Size at the custom price'
expect_text 'bruised half', 'the Customer sees the custom line'
expect_text 'Total $11.00', 'the Customer sees the new total'
expect_no_text 'Alex is picking up', 'the Crew note is not shown to the Customer'
snap 'customer-sees-change'

# Lily moves the passed Cutoff later, to a Friday at 8:00 pm, which reopens
# ordering, then puts it back. The Crew type Pacific times (the app's zone),
# whatever zone the server or browser is in.
friday = Date.parse(db('d = Time.zone.today + 2; d += 1 until d.friday?; print d.iso8601.to_json'))
sign_in_as 'lily'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav haul, heading: haul
nav 'Edit', heading: 'Edit Haul'
fill_in 'Cutoff', with: Time.new(friday.year, friday.month, friday.day, 20, 0, 0)
nav 'Update Haul', heading: haul
check(has_no_text?('Ordering closed'), 'after moving the Cutoff later the Haul is no longer closed')
expect_text "Cutoff: #{friday.strftime('%a, %b %-d')}, 8:00 PM", 'the Haul shows the Cutoff as typed: Friday 8:00 PM'
snap 'crew-cutoff-moved'
cutoff = db("c = Haul.find_by!(name: \"#{haul}\").cutoff; " \
            "print [c.in_time_zone('Pacific Time (US & Canada)').strftime('%a %H:%M %Z'), c.utc.strftime('%a %H:%M %Z')].to_json")
check(cutoff == ['Fri 20:00 PST', 'Sat 04:00 UTC'], 'database: the Cutoff is Friday 8 pm Pacific (Saturday 04:00 UTC)')
nav 'Edit', heading: 'Edit Haul'
check(find_field('Cutoff').value == "#{friday.iso8601}T20:00", 'the edit form shows the Cutoff back as Friday 20:00')
nav 'Update Haul', heading: haul

sign_in_as 'alice'
nav 'My Orders', heading: 'Orders'
nav 'Edit', heading: 'Your order has been received', scope: find('li.order', text: haul)
expect_text 'You can change your order until the Cutoff', 'a moved Cutoff reopens ordering for the Customer'
check(has_button?('Update Order'), 'the Customer can update her order again')
snap 'customer-reopened'

# Put the Cutoff back in the past so other journeys see a closed Haul.
sign_in_as 'lily'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav haul, heading: haul
nav 'Edit', heading: 'Edit Haul'
fill_in 'Cutoff', with: Time.now.getlocal('-08:00') - (24 * 3600) # a day ago, Pacific
nav 'Update Haul', heading: haul
expect_text 'Ordering closed', 'moving the Cutoff back closes ordering again'
